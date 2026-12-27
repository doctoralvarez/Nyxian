// nyxian-browser 1.0.0 (fork doctoralvarez/Nyxian, 2026-12-27 16:17 America/Mazatlan)
// A puppeteer-like browser for Node scripts on iOS: pages are WKWebViews inside Nyxian (no Chromium).
//   const browser = await require('nyxian-browser').launch();
//   const page = await browser.newPage();
//   await page.goto('https://example.com');            // or a local file: page.goto('reporte.html')
//   await page.screenshot({ path: 'pagina.png', fullPage: true });
//   await page.pdf({ path: 'pagina.pdf', format: 'A4', margin: { top: '1cm', bottom: '1cm' } });
//   console.log(await page.evaluate(() => document.title));
//   await browser.close();
// Needs proper testing.
'use strict';
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

const ADDRESS = process.env.NYXIAN_WEBRENDER;
const TOKEN = process.env.NYXIAN_WEBRENDER_TOKEN;

async function call(op, fields) {
  if (!ADDRESS || !TOKEN) {
    throw new Error('nyxian-browser only works inside Nyxian (open the Shell or run the script from Nyxian)');
  }
  let response;
  try {
    response = await fetch(ADDRESS + '/cmd', {
      method: 'POST',
      headers: { 'content-type': 'application/json' },
      body: JSON.stringify(Object.assign({ token: TOKEN, op }, fields || {})),
    });
  } catch (e) {
    throw new Error('Nyxian did not answer (is it open and in the foreground?): ' + (e.cause ? e.cause.message : e.message));
  }
  const reply = await response.json().catch(() => ({ ok: false, error: 'bad reply from Nyxian' }));
  if (!reply.ok) throw new Error(reply.error || ('Nyxian error ' + response.status));
  return reply.result;
}

function sleep(ms) { return new Promise((r) => setTimeout(r, ms)); }

function toURL(target) {
  if (/^[a-z][a-z0-9+.-]*:/i.test(target)) return target;
  return 'file://' + path.resolve(target).split(path.sep).map(encodeURIComponent).join('/');
}

function functionBody(fn, args) {
  if (typeof fn === 'function') {
    return { body: 'return await (' + fn.toString() + ')(...__args);', args };
  }
  return { body: 'return await (0, eval)(' + JSON.stringify(String(fn)) + ');', args: [] };
}

function save(result, options) {
  const buffer = Buffer.from(result.data, 'base64');
  if (options && options.path) fs.writeFileSync(options.path, buffer);
  if (options && options.encoding === 'base64') return result.data;
  return buffer;
}

class Page {
  constructor(browser, id, viewport) {
    this._browser = browser;
    this._id = id;
    this._viewport = viewport;
    this._url = 'about:blank';
    this._timeout = 30000;
  }
  _call(op, fields) { return call(op, Object.assign({ page: this._id }, fields || {})); }
  setDefaultTimeout(ms) { this._timeout = ms; }
  setDefaultNavigationTimeout(ms) { this._timeout = ms; }

  async goto(target, options) {
    const timeout = ((options && options.timeout) || this._timeout) / 1000;
    const info = await this._call('goto', { url: toURL(target), timeout });
    this._url = info.url;
    return { ok: () => true, status: () => 200, url: () => info.url };
  }
  async setContent(html, options) {
    const timeout = ((options && options.timeout) || this._timeout) / 1000;
    const info = await this._call('setContent', { html: String(html), cwd: (options && options.baseDir) || process.cwd(), timeout });
    this._url = info.url;
  }
  url() { return this._url; }
  async title() { return this.evaluate(() => document.title); }
  async content() { return this.evaluate(() => document.documentElement.outerHTML); }

  async evaluate(fn, ...args) {
    const script = functionBody(fn, args);
    return this._call('evaluate', { body: script.body, args: script.args });
  }
  async $eval(selector, fn, ...args) {
    return this.evaluate((sel, src, rest) => {
      const el = document.querySelector(sel);
      if (!el) throw new Error('No element matches ' + sel);
      return (0, eval)('(' + src + ')')(el, ...rest);
    }, selector, fn.toString(), args);
  }
  async $$eval(selector, fn, ...args) {
    return this.evaluate((sel, src, rest) => (0, eval)('(' + src + ')')(Array.from(document.querySelectorAll(sel)), ...rest),
      selector, fn.toString(), args);
  }
  async waitForSelector(selector, options) {
    const timeout = (options && options.timeout) || this._timeout;
    const end = Date.now() + timeout;
    while (Date.now() < end) {
      if (await this.evaluate((sel) => !!document.querySelector(sel), selector)) return true;
      await sleep(100);
    }
    throw new Error('waitForSelector: ' + selector + ' did not appear in ' + timeout + ' ms');
  }
  async waitForFunction(fn, options, ...args) {
    const timeout = (options && options.timeout) || this._timeout;
    const end = Date.now() + timeout;
    while (Date.now() < end) {
      const value = await this.evaluate(fn, ...args);
      if (value) return value;
      await sleep((options && options.polling) || 100);
    }
    throw new Error('waitForFunction timed out after ' + timeout + ' ms');
  }
  waitForTimeout(ms) { return sleep(ms); }
  async click(selector) {
    await this.evaluate((sel) => {
      const el = document.querySelector(sel);
      if (!el) throw new Error('No element matches ' + sel);
      el.click();
    }, selector);
  }
  async type(selector, text) {
    await this.evaluate((sel, value) => {
      const el = document.querySelector(sel);
      if (!el) throw new Error('No element matches ' + sel);
      el.focus();
      el.value = (el.value || '') + value;
      el.dispatchEvent(new Event('input', { bubbles: true }));
      el.dispatchEvent(new Event('change', { bubbles: true }));
    }, selector, String(text));
  }
  async setViewport(viewport) {
    this._viewport = Object.assign({}, this._viewport, viewport);
    await this._call('setViewport', { width: this._viewport.width, height: this._viewport.height });
  }
  viewport() { return this._viewport; }
  async setUserAgent(userAgent) { await this._call('setUserAgent', { userAgent }); }
  async addStyleTag(options) {
    const css = options.content || fs.readFileSync(options.path, 'utf8');
    await this.evaluate((text) => { const s = document.createElement('style'); s.textContent = text; document.head.appendChild(s); }, css);
  }
  async emulateMediaType(type) {
    // print styles: rules inside @media print are copied out so screenshots can use them too
    if (type !== 'print') return;
    await this.evaluate(() => {
      for (const sheet of Array.from(document.styleSheets)) {
        let rules; try { rules = sheet.cssRules; } catch (e) { continue; }
        for (const rule of Array.from(rules)) {
          if (rule.media && Array.from(rule.media).includes('print')) {
            const s = document.createElement('style'); s.textContent = Array.from(rule.cssRules).map((r) => r.cssText).join('\n'); document.head.appendChild(s);
          }
        }
      }
    });
  }

  async screenshot(options) {
    options = options || {};
    const type = options.type || (options.path && /\.jpe?g$/i.test(options.path) ? 'jpeg' : 'png');
    const scale = this._viewport.deviceScaleFactor || 2;
    const result = await this._call('screenshot', { fullPage: !!options.fullPage, type, quality: options.quality || 80, scale });
    return save(result, options);
  }
  async pdf(options) {
    options = options || {};
    const fields = {
      format: options.format || 'A4',
      landscape: !!options.landscape,
      margin: options.margin || {},
      singlePage: !!options.singlePage,
    };
    if (options.width) fields.width = options.width;
    if (options.height) fields.height = options.height;
    const result = await this._call('pdf', fields);
    return save(result, options);
  }
  async close() {
    await this._call('close');
    this._browser._pages.delete(this);
  }
  isClosed() { return !this._browser._pages.has(this); }
}

class Browser {
  constructor(options) {
    this._id = crypto.randomUUID();
    this._pages = new Set();
    this._defaultViewport = Object.assign({ width: 800, height: 600, deviceScaleFactor: 2 }, (options && options.defaultViewport) || {});
  }
  async newPage() {
    const v = this._defaultViewport;
    const result = await call('newPage', { browser: this._id, width: v.width, height: v.height });
    const page = new Page(this, result.page, Object.assign({}, v));
    this._pages.add(page);
    return page;
  }
  async pages() { return Array.from(this._pages); }
  async version() { return 'nyxian-browser/1.0.0 (WebKit on iOS)'; }
  async close() {
    this._pages.clear();
    await call('closeBrowser', { browser: this._id });
  }
}

async function launch(options) {
  await call('ping');
  return new Browser(options);
}

module.exports = { launch, Browser, Page, default: { launch } };
