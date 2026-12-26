'use strict';
// Fork doctoralvarez/Nyxian - version 1.4.0
// Changelog:
//  - 1.4.0 (2026-12-26 12:49 America/Mazatlan): the "Support for loading ES Module in require()" warning
//    (launcher 1.2.0 turns that on) is dropped like the type-stripping one.
//  - 1.3.0 (2026-12-25 20:50 America/Mazatlan): WebAssembly without JIT: when lib/nyxian/nyxian_wasm.node is
//    there, the WebAssembly object comes from nyxian_wasm.js (the wasm3 interpreter; slower than V8's JIT).
//    fetch keeps using node:http here.
//  - 1.2.0 (2026-12-24 16:52 America/Mazatlan): the type-stripping warning still showed (2.28.4): Node 22.9
//    emits it at startup, before this file loads, and prints it a moment later from its 'warning'
//    listener. That listener is now wrapped, so this one warning is dropped there too.
//  - 1.1.0 (2026-12-24 15:45 America/Mazatlan): the "Type Stripping is an
//    experimental feature" warning is no longer printed: here .ts files go
//    through TypeScript, not Node's stripper. Other warnings are untouched.
//  - 1.0.0 (2026-12-24 11:52 America/Mazatlan): Node 22 without JIT has no
//    WebAssembly, and three built-in parts need it: undici (fetch, WebSocket:
//    its HTTP parser llhttp is WebAssembly; just touching fetch or Response
//    loaded it and its failed compile ended the process) and amaro (the
//    TypeScript stripper behind --experimental-strip-types). Loaded by the
//    node launcher with --require only when WebAssembly is missing:
//      1. that one failed compile of llhttp no longer ends the process
//         (Request, Response, Headers, FormData, Blob keep working);
//      2. fetch() goes over node:http / node:https (redirects, gzip/br/deflate,
//         AbortSignal), answering with the real Response class;
//      3. .ts/.cts files run with TypeScript's transpileModule (types removed,
//         as --experimental-strip-types does), with or without that flag.
//    With JIT (WebAssembly present) nothing here is loaded. Needs proper testing.

if (typeof WebAssembly === 'undefined') {
  // .ts here goes through TypeScript (below), so Node's type-stripping warning says nothing useful
  const emitWarning = process.emitWarning;
  process.emitWarning = function (warning, ...rest) {
    const text = typeof warning === 'string' ? warning : (warning && warning.message) || '';
    if (/Type Stripping is an experimental feature|Support for loading ES Module in require/.test(text)) return;
    return emitWarning.call(this, warning, ...rest);
  };
  // emitted before this file ran: Node prints it later from its 'warning' listeners, filtered here
  const isStripping = (w) => /Type Stripping is an experimental feature|Support for loading ES Module in require/.test((w && w.message) || String(w));
  const wrapListeners = () => {
    const listeners = process.listeners('warning');
    if (listeners.some((l) => l.__nyxian)) return;
    process.removeAllListeners('warning');
    const filtered = function (w) { if (isStripping(w)) return; for (const l of listeners) l.call(process, w); };
    filtered.__nyxian = true;
    process.on('warning', filtered);
  };
  wrapListeners();
  process.nextTick(wrapListeners);

    // 1. undici compiles llhttp when it is first loaded; without WebAssembly that
    //    promise rejects and, unhandled, ends the process. Only that one is ignored.
    const isLlhttp = (e) => e && e.name === 'ReferenceError' && /WebAssembly/.test(String(e.message)) &&
        /llhttp/.test(String(e.stack));
    process.on('unhandledRejection', function nyxianNoJitRejection(e) {
        if (isLlhttp(e)) return;
        // someone else listens: let them decide, as Node does
        if (process.listenerCount('unhandledRejection') > 1) return;
        throw e;
    });

    // 2. fetch over node:http / node:https
    const nodeFetch = async function fetch(input, init) {
        const http = require('node:http');
        const https = require('node:https');
        const zlib = require('node:zlib');
        const { Readable } = require('node:stream');
        let request = new Request(input, init);
        const signal = request.signal;
        const redirectMode = request.redirect;
        let url = new URL(request.url);
        let method = request.method;
        let body = method === 'GET' || method === 'HEAD' ? null : Buffer.from(await request.arrayBuffer());
        let headers = Object.fromEntries(request.headers);
        let redirected = false;
        for (let hops = 0; ; hops++) {
            if (signal && signal.aborted) throw signal.reason || new DOMException('This operation was aborted', 'AbortError');
            if (url.protocol === 'data:') return new Response(await (await new Response(decodeURIComponent(url.pathname)).blob()));
            if (url.protocol !== 'http:' && url.protocol !== 'https:') throw new TypeError('fetch failed: unsupported protocol ' + url.protocol);
            const lib = url.protocol === 'https:' ? https : http;
            if (!Object.keys(headers).some((k) => k.toLowerCase() === 'accept-encoding')) headers['accept-encoding'] = 'gzip, deflate, br';
            if (!Object.keys(headers).some((k) => k.toLowerCase() === 'user-agent')) headers['user-agent'] = 'node';
            if (!Object.keys(headers).some((k) => k.toLowerCase() === 'accept')) headers['accept'] = '*/*';
            const res = await new Promise((resolve, reject) => {
                const req = lib.request(url, { method, headers, signal }, resolve);
                req.on('error', (err) => {
                    const e = new TypeError('fetch failed');
                    e.cause = err;
                    reject(err && err.name === 'AbortError' ? err : e);
                });
                if (body && body.length) req.write(body);
                req.end();
            });
            const status = res.statusCode;
            if ([301, 302, 303, 307, 308].includes(status) && res.headers.location && redirectMode !== 'manual') {
                res.resume();
                if (redirectMode === 'error') throw new TypeError('fetch failed: redirect');
                if (hops >= 20) throw new TypeError('fetch failed: too many redirects');
                url = new URL(res.headers.location, url);
                redirected = true;
                if (status === 303 || ((status === 301 || status === 302) && method === 'POST')) {
                    method = 'GET';
                    body = null;
                    for (const k of Object.keys(headers)) if (/^content-/i.test(k)) delete headers[k];
                }
                continue;
            }
            const outHeaders = new Headers();
            for (let i = 0; i < res.rawHeaders.length; i += 2) outHeaders.append(res.rawHeaders[i], res.rawHeaders[i + 1]);
            let stream = res;
            const enc = String(res.headers['content-encoding'] || '').trim().toLowerCase();
            if (enc === 'gzip' || enc === 'x-gzip') stream = res.pipe(zlib.createGunzip());
            else if (enc === 'deflate') stream = res.pipe(zlib.createInflate());
            else if (enc === 'br') stream = res.pipe(zlib.createBrotliDecompress());
            const nullBody = method === 'HEAD' || [101, 204, 205, 304].includes(status);
            if (nullBody) res.resume();
            const response = new Response(nullBody ? null : Readable.toWeb(stream), {
                status, statusText: res.statusMessage || '', headers: outHeaders
            });
            Object.defineProperty(response, 'url', { value: url.href, enumerable: true });
            Object.defineProperty(response, 'redirected', { value: redirected, enumerable: true });
            return response;
        }
    };
    Object.defineProperty(globalThis, 'fetch', { value: nodeFetch, writable: true, configurable: true, enumerable: true });

    // 3. TypeScript without amaro: TypeScript's own transpileModule (pure JavaScript)
    const path = require('node:path');
    const fs = require('node:fs');
    const tsPath = path.join(__dirname, 'typescript.js');
    if (fs.existsSync(tsPath)) {
        const Module = require('node:module');
        let ts = null;
        const compileTs = function (module, filename) {
            ts = ts || require(tsPath);
            const source = fs.readFileSync(filename, 'utf8');
            const out = ts.transpileModule(source, {
                fileName: filename,
                compilerOptions: {
                    module: ts.ModuleKind.CommonJS,
                    target: ts.ScriptTarget.ES2022,
                    esModuleInterop: true,
                    inlineSourceMap: true,
                    verbatimModuleSyntax: false
                }
            });
            module._compile(out.outputText, filename);
        };
        Module._extensions['.ts'] = compileTs;
        Module._extensions['.cts'] = compileTs;
    }
    // WebAssembly through wasm3 (installed last: everything above decided on "no WebAssembly")
    const wasmNative = path.join(__dirname, 'nyxian_wasm.node');
    const wasmJs = path.join(__dirname, 'nyxian_wasm.js');
    if (fs.existsSync(wasmNative) && fs.existsSync(wasmJs) && process.env.NYXIAN_NO_WASM !== '1') {
        try { require(wasmJs)(wasmNative); } catch (e) { /* stays without WebAssembly */ }
    }
}
