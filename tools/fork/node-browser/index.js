// nyxian-browser 1.1.0 (fork doctoralvarez/Nyxian, 2026-12-27 16:37 America/Mazatlan)
// A puppeteer-like browser for Node scripts on iOS: pages are WKWebViews inside Nyxian (no Chromium).
//   const puppeteer = require('nyxian-browser');
//   const browser = await puppeteer.launch();
//   const page = await browser.newPage();
//   page.on('console', (m) => console.log('page:', m.text()));
//   await page.goto('https://example.com');
//   await page.screenshot({ path: 'pagina.png', fullPage: true });
//   await page.pdf({ path: 'pagina.pdf', format: 'A4', printBackground: true });
//   await browser.close();
// 1.1.0: cookies, events (console, pageerror, dialog, load, framenavigated, popup, requestfailed), dialogs,
//   exposeFunction, evaluateOnNewDocument, goBack/goForward/reload, waitForNavigation, element handles
//   ($, $$, $x, click, type, boundingBox, screenshot), keyboard and mouse, hover, focus, select, emulate
//   (devices), setExtraHTTPHeaders, authenticate, setJavaScriptEnabled, blockRequests (and
//   setRequestInterception with a list of blocked types), networkLog, metrics, PDF header/footer and ranges.
// Needs proper testing.
'use strict';
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const EventEmitter = require('events');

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

const KEYS = {
  Enter: { key: 'Enter', code: 'Enter', keyCode: 13 }, Tab: { key: 'Tab', code: 'Tab', keyCode: 9 },
  Escape: { key: 'Escape', code: 'Escape', keyCode: 27 }, Backspace: { key: 'Backspace', code: 'Backspace', keyCode: 8 },
  Delete: { key: 'Delete', code: 'Delete', keyCode: 46 }, Space: { key: ' ', code: 'Space', keyCode: 32 },
  ArrowUp: { key: 'ArrowUp', code: 'ArrowUp', keyCode: 38 }, ArrowDown: { key: 'ArrowDown', code: 'ArrowDown', keyCode: 40 },
  ArrowLeft: { key: 'ArrowLeft', code: 'ArrowLeft', keyCode: 37 }, ArrowRight: { key: 'ArrowRight', code: 'ArrowRight', keyCode: 39 },
  Home: { key: 'Home', code: 'Home', keyCode: 36 }, End: { key: 'End', code: 'End', keyCode: 35 },
  PageUp: { key: 'PageUp', code: 'PageUp', keyCode: 33 }, PageDown: { key: 'PageDown', code: 'PageDown', keyCode: 34 },
};

const MOBILE_UA = 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1';
const devices = {
  'iPhone 15': { viewport: { width: 393, height: 852, deviceScaleFactor: 3, isMobile: true, hasTouch: true }, userAgent: MOBILE_UA },
  'iPhone 15 Pro Max': { viewport: { width: 430, height: 932, deviceScaleFactor: 3, isMobile: true, hasTouch: true }, userAgent: MOBILE_UA },
  'iPad Pro 13': { viewport: { width: 1032, height: 1376, deviceScaleFactor: 2, isMobile: true, hasTouch: true },
    userAgent: 'Mozilla/5.0 (iPad; CPU OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1' },
  'Desktop': { viewport: { width: 1440, height: 900, deviceScaleFactor: 2, isMobile: false, hasTouch: false },
    userAgent: 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Safari/605.1.15' },
};
devices['iPhone 13'] = devices['iPhone 15'];
devices['iPad Pro'] = devices['iPad Pro 13'];

class ConsoleMessage {
  constructor(e) { this._e = e; }
  type() { return this._e.level === 'warn' ? 'warning' : this._e.level; }
  text() { return this._e.text; }
  args() { return [this._e.text]; }
}

class Dialog {
  constructor(page, e) { this._page = page; this._e = e; this._done = false; }
  type() { return this._e.kind; }
  message() { return this._e.message; }
  defaultValue() { return this._e.defaultValue || ''; }
  async accept(text) { if (this._done) return; this._done = true; await this._page._call('dialog', { id: this._e.id, accept: true, text: text === undefined ? null : String(text) }); }
  async dismiss() { if (this._done) return; this._done = true; await this._page._call('dialog', { id: this._e.id, accept: false }); }
}

class ElementHandle {
  constructor(page, mark) { this._page = page; this._mark = mark; this._selector = '[data-wr-handle="' + mark + '"]'; }
  _run(fn, ...args) {
    return this._page.evaluate((sel, src, rest) => {
      const el = document.querySelector(sel);
      if (!el) throw new Error('The element is no longer in the page');
      return (0, eval)('(' + src + ')')(el, ...rest);
    }, this._selector, fn.toString(), args);
  }
  evaluate(fn, ...args) { return this._run(fn, ...args); }
  async $(selector) { return this._page._markOne(selector, this._selector); }
  async $$(selector) { return this._page._markAll(selector, this._selector); }
  async $eval(selector, fn, ...args) {
    return this._page.evaluate((root, sel, src, rest) => {
      const base = document.querySelector(root); const el = base && base.querySelector(sel);
      if (!el) throw new Error('No element matches ' + sel);
      return (0, eval)('(' + src + ')')(el, ...rest);
    }, this._selector, selector, fn.toString(), args);
  }
  click(options) { return this._page.click(this._selector, options); }
  hover() { return this._page.hover(this._selector); }
  focus() { return this._page.focus(this._selector); }
  type(text, options) { return this._page.type(this._selector, text, options); }
  press(key) { return this.focus().then(() => this._page.keyboard.press(key)); }
  select(...values) { return this._page.select(this._selector, ...values); }
  async getProperty(name) { const value = await this._run((el, n) => el[n], name); return { jsonValue: async () => value }; }
  async jsonValue() { return this._run((el) => el.outerHTML); }
  async boundingBox() {
    return this._run((el) => {
      const r = el.getBoundingClientRect();
      if (!r.width && !r.height) return null;
      return { x: r.left + window.scrollX, y: r.top + window.scrollY, width: r.width, height: r.height };
    });
  }
  async isVisible() { return this._run((el) => { const r = el.getBoundingClientRect(); const s = getComputedStyle(el); return r.width > 0 && r.height > 0 && s.visibility !== 'hidden' && s.display !== 'none'; }); }
  async scrollIntoView() { await this._run((el) => el.scrollIntoView({ block: 'center' })); }
  async screenshot(options) {
    const box = await this.boundingBox();
    if (!box) throw new Error('The element has no size, so it cannot be captured');
    return this._page.screenshot(Object.assign({}, options, { clip: box }));
  }
  async dispose() { await this._run((el) => el.removeAttribute('data-wr-handle')).catch(() => {}); }
}

class Page extends EventEmitter {
  constructor(browser, id, viewport) {
    super();
    this._browser = browser;
    this._id = id;
    this._viewport = viewport;
    this._url = 'about:blank';
    this._timeout = 30000;
    this._exposed = new Map();
    this._polling = false;
    this._closed = false;
    this._marks = 0;
    const page = this;
    this.keyboard = {
      async type(text, options) {
        for (const ch of String(text)) {
          await page.evaluate((c) => {
            const el = document.activeElement || document.body;
            const opts = { key: c, bubbles: true, cancelable: true };
            el.dispatchEvent(new KeyboardEvent('keydown', opts));
            el.dispatchEvent(new KeyboardEvent('keypress', opts));
            if ('value' in el) { el.value += c; el.dispatchEvent(new InputEvent('input', { data: c, bubbles: true })); }
            else if (el.isContentEditable) { document.execCommand('insertText', false, c); }
            el.dispatchEvent(new KeyboardEvent('keyup', opts));
          }, ch);
          if (options && options.delay) await sleep(options.delay);
        }
      },
      async press(name) {
        const info = KEYS[name] || { key: name, code: name, keyCode: name.length === 1 ? name.toUpperCase().charCodeAt(0) : 0 };
        await page.evaluate((k) => {
          const el = document.activeElement || document.body;
          const opts = { key: k.key, code: k.code, keyCode: k.keyCode, which: k.keyCode, bubbles: true, cancelable: true };
          const go = el.dispatchEvent(new KeyboardEvent('keydown', opts));
          el.dispatchEvent(new KeyboardEvent('keypress', opts));
          if (go && k.key === 'Enter' && el.form) { if (el.form.requestSubmit) el.form.requestSubmit(); else el.form.submit(); }
          if (go && k.key === 'Backspace' && 'value' in el) { el.value = el.value.slice(0, -1); el.dispatchEvent(new Event('input', { bubbles: true })); }
          if (go && k.key.length === 1 && 'value' in el) { el.value += k.key; el.dispatchEvent(new Event('input', { bubbles: true })); }
          el.dispatchEvent(new KeyboardEvent('keyup', opts));
        }, info);
      },
      async down(name) { await page.evaluate((k) => (document.activeElement || document.body).dispatchEvent(new KeyboardEvent('keydown', { key: k, bubbles: true })), name); },
      async up(name) { await page.evaluate((k) => (document.activeElement || document.body).dispatchEvent(new KeyboardEvent('keyup', { key: k, bubbles: true })), name); },
      async sendCharacter(c) { await page.keyboard.type(c); },
    };
    this.mouse = {
      x: 0, y: 0,
      async move(x, y) {
        this.x = x; this.y = y;
        await page.evaluate((px, py) => { const el = document.elementFromPoint(px, py); if (el) el.dispatchEvent(new MouseEvent('mousemove', { clientX: px, clientY: py, bubbles: true })); }, x, y);
      },
      async click(x, y, options) {
        this.x = x; this.y = y;
        await page.evaluate((px, py, count) => {
          const el = document.elementFromPoint(px, py);
          if (!el) throw new Error('Nothing at ' + px + ',' + py);
          const opts = { clientX: px, clientY: py, bubbles: true, cancelable: true, view: window };
          for (let i = 0; i < count; i++) {
            el.dispatchEvent(new PointerEvent('pointerdown', opts)); el.dispatchEvent(new MouseEvent('mousedown', opts));
            el.dispatchEvent(new PointerEvent('pointerup', opts)); el.dispatchEvent(new MouseEvent('mouseup', opts));
            el.dispatchEvent(new MouseEvent('click', Object.assign({ detail: i + 1 }, opts)));
          }
          if (count === 2) el.dispatchEvent(new MouseEvent('dblclick', opts));
        }, x, y, (options && options.clickCount) || 1);
      },
      async down() { await page.evaluate((px, py) => { const el = document.elementFromPoint(px, py); if (el) el.dispatchEvent(new MouseEvent('mousedown', { clientX: px, clientY: py, bubbles: true })); }, this.x, this.y); },
      async up() { await page.evaluate((px, py) => { const el = document.elementFromPoint(px, py); if (el) el.dispatchEvent(new MouseEvent('mouseup', { clientX: px, clientY: py, bubbles: true })); }, this.x, this.y); },
      async wheel(options) { await page.evaluate((dx, dy) => window.scrollBy(dx, dy), (options && options.deltaX) || 0, (options && options.deltaY) || 0); },
    };
    this.touchscreen = { async tap(x, y) { await page.mouse.click(x, y); } };
  }

  _call(op, fields) { return call(op, Object.assign({ page: this._id }, fields || {})); }
  setDefaultTimeout(ms) { this._timeout = ms; }
  setDefaultNavigationTimeout(ms) { this._timeout = ms; }
  browser() { return this._browser; }
  mainFrame() { return this; }
  frames() { return [this]; }
  async bringToFront() {}

  // events: start listening when the script asks for page events
  on(name, listener) {
    super.on(name, listener);
    if (name === 'dialog') this._call('dialogMode', { handled: true }).catch(() => {});
    if (name === 'request' && !this._warnedRequest) {
      this._warnedRequest = true;
      process.emitWarning('nyxian-browser: page.on("request") is not available (WebKit has no request interception); use page.blockRequests({ resourceTypes, urlPatterns }) or page.networkLog().');
    }
    this._startPolling();
    return this;
  }
  once(name, listener) {
    const wrapper = (...a) => { this.off(name, wrapper); listener(...a); };
    return this.on(name, wrapper);
  }
  _startPolling() {
    if (this._polling || this._closed) return;
    this._polling = true;
    (async () => {
      while (this._polling && !this._closed) {
        let batch;
        try { batch = await this._call('events', { wait: 15 }); } catch (e) { if (this._closed) break; await sleep(500); continue; }
        for (const e of batch.events || []) await this._dispatch(e);
        if (batch.closed) break;
      }
      this._polling = false;
    })();
  }
  async _dispatch(e) {
    switch (e.type) {
      case 'console': this.emit('console', new ConsoleMessage(e)); break;
      case 'pageerror': { const err = new Error(e.message); err.stack = e.stack || e.message; this.emit('pageerror', err); break; }
      case 'dialog': {
        const d = new Dialog(this, e);
        if (this.listenerCount('dialog')) this.emit('dialog', d); else await d.dismiss();
        break;
      }
      case 'load': this._url = e.url; this.emit('domcontentloaded'); this.emit('load'); break;
      case 'framenavigated': this._url = e.url; this.emit('framenavigated', this); break;
      case 'popup': this.emit('popup', { url: () => e.url }); break;
      case 'requestfailed': this.emit('requestfailed', { url: () => e.url, failure: () => ({ errorText: e.error }) }); break;
      case 'call': {
        const fn = this._exposed.get(e.name);
        let ok = true;
        let value = null;
        try {
          if (!fn) { ok = false; value = 'no function ' + e.name; } else { value = await fn(...(e.args || [])); }
        } catch (err) { ok = false; value = err && err.message ? err.message : String(err); }
        await this._call('resolveCall', { callId: e.callId, ok, value: value === undefined ? null : value }).catch(() => {});
        break;
      }
      default: break;
    }
  }

  async goto(target, options) {
    const timeout = ((options && options.timeout) || this._timeout) / 1000;
    const info = await this._call('goto', { url: toURL(target), timeout });
    this._url = info.url;
    await this._afterNavigation(options);
    return { ok: () => true, status: () => 200, url: () => info.url };
  }
  async _afterNavigation(options) {
    const until = options && options.waitUntil;
    const list = Array.isArray(until) ? until : [until];
    if (list.includes('networkidle0') || list.includes('networkidle2')) await this.waitForNetworkIdle({ idleTime: 500 }).catch(() => {});
  }
  async setContent(html, options) {
    const timeout = ((options && options.timeout) || this._timeout) / 1000;
    const info = await this._call('setContent', { html: String(html), cwd: (options && options.baseDir) || process.cwd(), timeout });
    this._url = info.url;
    await this._afterNavigation(options);
  }
  async goBack(options) { return this._call('goBack', { timeout: ((options && options.timeout) || this._timeout) / 1000 }); }
  async goForward(options) { return this._call('goForward', { timeout: ((options && options.timeout) || this._timeout) / 1000 }); }
  async reload(options) { return this._call('reload', { timeout: ((options && options.timeout) || this._timeout) / 1000 }); }
  async waitForNavigation(options) {
    const info = await this._call('waitForNavigation', { timeout: ((options && options.timeout) || this._timeout) / 1000 });
    this._url = info.url;
    await this._afterNavigation(options);
    return { ok: () => true, status: () => 200, url: () => info.url };
  }
  async waitForNetworkIdle(options) {
    const idle = (options && options.idleTime) || 500;
    const end = Date.now() + ((options && options.timeout) || this._timeout);
    let last = -1;
    let since = Date.now();
    while (Date.now() < end) {
      const count = await this.evaluate(() => performance.getEntriesByType('resource').length);
      if (count !== last) { last = count; since = Date.now(); } else if (Date.now() - since >= idle) return;
      await sleep(100);
    }
    throw new Error('waitForNetworkIdle timed out');
  }
  url() { return this._url; }
  async title() { return this.evaluate(() => document.title); }
  async content() { return this.evaluate(() => '<!DOCTYPE html>' + document.documentElement.outerHTML); }

  async evaluate(fn, ...args) {
    const script = functionBody(fn, args);
    return this._call('evaluate', { body: script.body, args: script.args });
  }
  async evaluateHandle(fn, ...args) { return this.evaluate(fn, ...args); }
  async evaluateOnNewDocument(fn, ...args) {
    const source = typeof fn === 'function' ? '(' + fn.toString() + ')(...' + JSON.stringify(args) + ');' : String(fn);
    await this._call('evaluateOnNewDocument', { source });
  }
  async exposeFunction(name, fn) {
    this._exposed.set(name, fn);
    await this._call('expose', { name });
    this._startPolling();
  }
  async addScriptTag(options) {
    const code = options.content || (options.path ? fs.readFileSync(options.path, 'utf8') : null);
    await this.evaluate((src, url) => new Promise((resolve, reject) => {
      const s = document.createElement('script');
      if (src) { s.textContent = src; document.head.appendChild(s); resolve(); } else {
        s.src = url; s.onload = () => resolve(); s.onerror = () => reject(new Error('could not load ' + url)); document.head.appendChild(s);
      }
    }), code, options.url || null);
  }
  async addStyleTag(options) {
    const css = options.content || (options.path ? fs.readFileSync(options.path, 'utf8') : null);
    await this.evaluate((text, url) => new Promise((resolve) => {
      if (text) { const s = document.createElement('style'); s.textContent = text; document.head.appendChild(s); resolve(); } else {
        const l = document.createElement('link'); l.rel = 'stylesheet'; l.href = url; l.onload = () => resolve(); l.onerror = () => resolve(); document.head.appendChild(l);
      }
    }), css, options.url || null);
  }

  // element handles: the element gets a mark attribute the handle finds it by
  async _markOne(selector, root) {
    const mark = 'h' + (++this._marks) + '_' + crypto.randomBytes(3).toString('hex');
    const found = await this.evaluate((sel, m, r) => {
      const base = r ? document.querySelector(r) : document;
      const el = base && base.querySelector(sel);
      if (!el) return false;
      el.setAttribute('data-wr-handle', m);
      return true;
    }, selector, mark, root || null);
    return found ? new ElementHandle(this, mark) : null;
  }
  async _markAll(selector, root) {
    const prefix = 'h' + (++this._marks) + '_' + crypto.randomBytes(3).toString('hex') + '_';
    const count = await this.evaluate((sel, p, r) => {
      const base = r ? document.querySelector(r) : document;
      if (!base) return 0;
      const list = base.querySelectorAll(sel);
      list.forEach((el, i) => el.setAttribute('data-wr-handle', p + i));
      return list.length;
    }, selector, prefix, root || null);
    return Array.from({ length: count }, (_, i) => new ElementHandle(this, prefix + i));
  }
  $(selector) { return this._markOne(selector, null); }
  $$(selector) { return this._markAll(selector, null); }
  async $x(expression) {
    const prefix = 'x' + (++this._marks) + '_' + crypto.randomBytes(3).toString('hex') + '_';
    const count = await this.evaluate((xp, p) => {
      const r = document.evaluate(xp, document, null, XPathResult.ORDERED_NODE_SNAPSHOT_TYPE, null);
      let n = 0;
      for (let i = 0; i < r.snapshotLength; i++) { const el = r.snapshotItem(i); if (el.setAttribute) { el.setAttribute('data-wr-handle', p + n); n++; } }
      return n;
    }, expression, prefix);
    return Array.from({ length: count }, (_, i) => new ElementHandle(this, prefix + i));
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
    const visible = options && options.visible;
    const hidden = options && options.hidden;
    const end = Date.now() + timeout;
    while (Date.now() < end) {
      const state = await this.evaluate((sel) => {
        const el = document.querySelector(sel);
        if (!el) return 'none';
        const r = el.getBoundingClientRect(); const s = getComputedStyle(el);
        return (r.width > 0 && r.height > 0 && s.visibility !== 'hidden' && s.display !== 'none') ? 'visible' : 'hidden';
      }, selector);
      if (hidden && state !== 'visible') return null;
      if (!hidden && state !== 'none' && (!visible || state === 'visible')) return this.$(selector);
      await sleep(100);
    }
    throw new Error('waitForSelector: ' + selector + ' did not appear in ' + timeout + ' ms');
  }
  async waitForXPath(expression, options) {
    const end = Date.now() + ((options && options.timeout) || this._timeout);
    while (Date.now() < end) {
      const list = await this.$x(expression);
      if (list.length) return list[0];
      await sleep(100);
    }
    throw new Error('waitForXPath: ' + expression + ' did not appear');
  }
  async waitForFunction(fn, options, ...args) {
    const timeout = (options && options.timeout) || this._timeout;
    const end = Date.now() + timeout;
    while (Date.now() < end) {
      const value = await this.evaluate(fn, ...args);
      if (value) return value;
      await sleep((options && typeof options.polling === 'number') ? options.polling : 100);
    }
    throw new Error('waitForFunction timed out after ' + timeout + ' ms');
  }
  waitForTimeout(ms) { return sleep(ms); }
  async click(selector, options) {
    await this.evaluate((sel, count) => {
      const el = document.querySelector(sel);
      if (!el) throw new Error('No element matches ' + sel);
      el.scrollIntoView({ block: 'center' });
      const r = el.getBoundingClientRect();
      const opts = { clientX: r.left + r.width / 2, clientY: r.top + r.height / 2, bubbles: true, cancelable: true, view: window };
      for (let i = 0; i < count; i++) {
        el.dispatchEvent(new PointerEvent('pointerdown', opts)); el.dispatchEvent(new MouseEvent('mousedown', opts));
        if (el.focus) el.focus();
        el.dispatchEvent(new PointerEvent('pointerup', opts)); el.dispatchEvent(new MouseEvent('mouseup', opts));
        el.click();
      }
    }, selector, (options && options.clickCount) || 1);
  }
  async tap(selector) { return this.click(selector); }
  async hover(selector) {
    await this.evaluate((sel) => {
      const el = document.querySelector(sel);
      if (!el) throw new Error('No element matches ' + sel);
      const r = el.getBoundingClientRect();
      const opts = { clientX: r.left + r.width / 2, clientY: r.top + r.height / 2, bubbles: true };
      ['pointerover', 'pointerenter', 'mouseover', 'mouseenter', 'mousemove'].forEach((t) => el.dispatchEvent(t.startsWith('pointer') ? new PointerEvent(t, opts) : new MouseEvent(t, opts)));
    }, selector);
  }
  async focus(selector) {
    await this.evaluate((sel) => { const el = document.querySelector(sel); if (!el) throw new Error('No element matches ' + sel); el.focus(); }, selector);
  }
  async type(selector, text, options) {
    await this.focus(selector);
    await this.keyboard.type(text, options);
    await this.evaluate((sel) => { const el = document.querySelector(sel); if (el) el.dispatchEvent(new Event('change', { bubbles: true })); }, selector);
  }
  async select(selector, ...values) {
    return this.evaluate((sel, list) => {
      const el = document.querySelector(sel);
      if (!el || el.tagName !== 'SELECT') throw new Error('No <select> matches ' + sel);
      const chosen = [];
      for (const o of el.options) { o.selected = list.includes(o.value); if (o.selected) chosen.push(o.value); }
      el.dispatchEvent(new Event('input', { bubbles: true })); el.dispatchEvent(new Event('change', { bubbles: true }));
      return chosen;
    }, selector, values);
  }
  async setViewport(viewport) {
    this._viewport = Object.assign({}, this._viewport, viewport);
    await this._call('setViewport', { width: this._viewport.width, height: this._viewport.height });
  }
  viewport() { return this._viewport; }
  async setUserAgent(userAgent) { await this._call('setUserAgent', { userAgent }); }
  async emulate(device) {
    await this.setViewport(device.viewport);
    if (device.userAgent) await this.setUserAgent(device.userAgent);
  }
  async setExtraHTTPHeaders(headers) { await this._call('setExtraHTTPHeaders', { headers }); }
  async authenticate(credentials) { await this._call('authenticate', credentials || {}); }
  async setJavaScriptEnabled(enabled) { await this._call('setJavaScriptEnabled', { enabled: !!enabled }); }
  async setCacheEnabled() {}
  async blockRequests(options) {
    return this._call('blockRequests', { resourceTypes: (options && options.resourceTypes) || [], urlPatterns: (options && options.urlPatterns) || [] });
  }
  // puppeteer's interception can not be done in WebKit; this blocks the types named in options.block
  async setRequestInterception(on, options) {
    if (!on) return this.blockRequests({});
    const types = (options && options.block) || ['image', 'font', 'media'];
    return this.blockRequests({ resourceTypes: types });
  }
  async cookies(...urls) { return call('cookies', { browser: this._browser._id, urls: urls.length ? urls : [this._url] }); }
  async setCookie(...cookies) {
    const list = cookies.map((c) => ((c.url || c.domain) ? c : Object.assign({ url: this._url }, c)));
    await call('setCookie', { browser: this._browser._id, cookies: list });
  }
  async deleteCookie(...cookies) { await call('deleteCookie', { browser: this._browser._id, cookies }); }
  async networkLog() {
    return this.evaluate(() => performance.getEntriesByType('resource').map((r) => ({
      url: r.name, type: r.initiatorType, duration: Math.round(r.duration), size: r.transferSize || r.encodedBodySize || 0,
    })));
  }
  async metrics() {
    return this.evaluate(() => {
      const n = performance.getEntriesByType('navigation')[0] || {};
      return { Timestamp: performance.now() / 1000, Nodes: document.getElementsByTagName('*').length,
        DomContentLoaded: n.domContentLoadedEventEnd || 0, LoadEventEnd: n.loadEventEnd || 0 };
    });
  }
  async emulateMediaType(type) {
    // print styles: rules inside @media print are copied out so screenshots can use them too
    if (type !== 'print') return;
    await this.evaluate(() => {
      for (const sheet of Array.from(document.styleSheets)) {
        let rules;
        try { rules = sheet.cssRules; } catch (e) { continue; }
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
    const fields = { fullPage: !!options.fullPage, type, quality: options.quality || 80, scale, omitBackground: !!options.omitBackground };
    if (options.clip) fields.clip = options.clip;
    const result = await this._call('screenshot', fields);
    return save(result, options);
  }
  async pdf(options) {
    options = options || {};
    const fields = {
      format: options.format || 'A4',
      landscape: !!options.landscape,
      margin: options.margin || {},
      singlePage: !!options.singlePage,
      printBackground: !!options.printBackground,
      displayHeaderFooter: !!options.displayHeaderFooter,
      headerTemplate: options.headerTemplate || '',
      footerTemplate: options.footerTemplate || '',
      pageRanges: options.pageRanges || '',
    };
    if (options.width) fields.width = options.width;
    if (options.height) fields.height = options.height;
    if (fields.displayHeaderFooter && !options.margin) fields.margin = { top: '1.5cm', bottom: '1.5cm', left: '1cm', right: '1cm' };
    const result = await this._call('pdf', fields);
    return save(result, options);
  }
  async close() {
    this._closed = true;
    this._polling = false;
    await this._call('close').catch(() => {});
    this._browser._pages.delete(this);
    this.emit('close');
  }
  isClosed() { return this._closed; }
}

class Browser extends EventEmitter {
  constructor(options) {
    super();
    this._id = crypto.randomUUID();
    this._pages = new Set();
    this._connected = true;
    const fallback = { width: 800, height: 600, deviceScaleFactor: 2 };
    const given = options && options.defaultViewport;
    this._defaultViewport = given === null ? fallback : Object.assign(fallback, given || {});
  }
  async newPage() {
    const v = this._defaultViewport;
    const result = await call('newPage', { browser: this._id, width: v.width, height: v.height });
    const page = new Page(this, result.page, Object.assign({}, v));
    this._pages.add(page);
    this.emit('targetcreated', page);
    return page;
  }
  async pages() { return Array.from(this._pages); }
  async version() { return 'nyxian-browser/1.1.0 (WebKit on iOS)'; }
  async userAgent() {
    const page = await this.newPage();
    try { return await page.evaluate(() => navigator.userAgent); } finally { await page.close(); }
  }
  isConnected() { return this._connected; }
  async createBrowserContext() { return new Browser({ defaultViewport: this._defaultViewport }); }
  async createIncognitoBrowserContext() { return this.createBrowserContext(); }
  async close() {
    for (const page of this._pages) { page._closed = true; page._polling = false; }
    this._pages.clear();
    this._connected = false;
    await call('closeBrowser', { browser: this._id });
    this.emit('disconnected');
  }
  async disconnect() { return this.close(); }
}

async function launch(options) {
  await call('ping');
  return new Browser(options);
}

module.exports = { launch, devices, KnownDevices: devices, Browser, Page, ElementHandle, default: { launch, devices } };
