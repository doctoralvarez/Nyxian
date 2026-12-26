// Fork doctoralvarez/Nyxian - nyxian_wasm.js 1.0.0
// Changelog:
//  - 1.0.0 (2026-12-25 21:10 America/Mazatlan): the WebAssembly object for Node.js without JIT (jitless Node
//    has none), over nyxian_wasm.node (the wasm3 interpreter: no JIT, slower than V8). Module, Instance,
//    Memory, Table, Global, CompileError/LinkError/RuntimeError, validate, compile, instantiate,
//    compileStreaming, instantiateStreaming. Loaded by node_nojit_preload.js. Needs proper testing.
'use strict';

module.exports = function install(nativePath) {
  let native = null;
  const load = () => native || (native = require(nativePath));

  class CompileError extends Error { constructor(m) { super(m); this.name = 'CompileError'; } }
  class LinkError extends Error { constructor(m) { super(m); this.name = 'LinkError'; } }
  class RuntimeError extends Error { constructor(m) { super(m); this.name = 'RuntimeError'; } }
  const kinds = { CompileError, LinkError, RuntimeError };
  // the native side names the kind in front of the message ("LinkError: ...")
  const wrap = (fn) => {
    try { return fn(); } catch (e) {
      const m = e && typeof e.message === 'string' && /^(CompileError|LinkError|RuntimeError): ([\s\S]*)$/.exec(e.message);
      if (m) throw new kinds[m[1]](m[2]);
      throw e;
    }
  };

  const bytesOf = (src) => {
    if (src instanceof ArrayBuffer) return new Uint8Array(src.slice(0));
    if (ArrayBuffer.isView(src)) return new Uint8Array(src.buffer.slice(src.byteOffset, src.byteOffset + src.byteLength));
    throw new TypeError('WebAssembly: an ArrayBuffer or typed array is needed');
  };

  // ---- the parts of the binary JavaScript asks about: imports, exports, custom sections ----
  const kindName = ['function', 'table', 'memory', 'global', 'tag'];
  function parse(b) {
    if (b.length < 8 || b[0] !== 0 || b[1] !== 0x61 || b[2] !== 0x73 || b[3] !== 0x6d) throw new CompileError('not a WebAssembly module (bad magic)');
    let p = 8;
    const u32 = () => { let r = 0, s = 0, x; do { x = b[p++]; r |= (x & 0x7f) << s; s += 7; } while (x & 0x80); return r >>> 0; };
    const str = () => { const n = u32(); const t = Buffer.from(b.subarray(p, p + n)).toString('utf8'); p += n; return t; };
    const limits = () => { const f = b[p++]; const min = u32(); const max = (f & 1) ? u32() : undefined; return { min, max, shared: !!(f & 2) }; };
    const info = { imports: [], exports: [], custom: [] };
    while (p < b.length) {
      const id = b[p++]; const size = u32(); const end = p + size;
      if (id === 0) { const name = str(); info.custom.push({ name, data: b.slice(p, end) }); }
      else if (id === 2) {
        for (let n = u32(); n > 0; n--) {
          const module = str(), name = str(), k = b[p++];
          const imp = { module, name, kind: kindName[k] || 'function' };
          if (k === 0) u32();
          else if (k === 1) { p++; imp.limits = limits(); }
          else if (k === 2) imp.limits = limits();
          else if (k === 3) { imp.type = b[p++]; p++; }
          else if (k === 4) { p++; u32(); }
          info.imports.push(imp);
        }
      } else if (id === 7) {
        for (let n = u32(); n > 0; n--) { const name = str(), k = b[p++]; u32(); info.exports.push({ name, kind: kindName[k] || 'function' }); }
      }
      p = end;
    }
    return info;
  }

  class Module {
    constructor(src) {
      this._bytes = bytesOf(src);
      this._info = parse(this._bytes);
    }
    static imports(m) { return m._info.imports.map(({ module, name, kind }) => ({ module, name, kind })); }
    static exports(m) { return m._info.exports.map(({ name, kind }) => ({ name, kind })); }
    static customSections(m, name) { return m._info.custom.filter((c) => c.name === name).map((c) => c.data.buffer.slice(c.data.byteOffset, c.data.byteOffset + c.data.byteLength)); }
  }

  const PAGE = 65536;
  class Memory {
    constructor(desc = {}) {
      this._instance = null;
      this._initial = desc.initial >>> 0;
      this._maximum = desc.maximum;
      this._own = new ArrayBuffer(this._initial * PAGE);
    }
    get buffer() {
      if (this._instance) { const b = load().memory(this._instance); if (b) return b; }
      return this._own;
    }
    grow(delta) {
      if (this._instance) {
        const before = load().grow(this._instance, delta >>> 0);
        if (before < 0) throw new RangeError('WebAssembly.Memory.grow(): could not grow');
        return before;
      }
      const before = this._own.byteLength / PAGE;
      const next = new ArrayBuffer((before + (delta >>> 0)) * PAGE);
      new Uint8Array(next).set(new Uint8Array(this._own));
      this._own = next;
      return before;
    }
  }

  class Global {
    constructor(desc = {}, value) { this._desc = desc; this._value = value === undefined ? 0 : value; this._instance = null; this._name = null; }
    get value() { return this._instance ? load().global(this._instance, this._name) : this._value; }
    set value(v) { if (this._instance) load().setGlobal(this._instance, this._name, v); else this._value = v; }
    valueOf() { return this.value; }
  }

  class Table {
    constructor(desc = {}) { this._instance = null; this._length = desc.initial >>> 0; this._extra = []; }
    get length() { return this._length; }
    get(i) {
      i >>>= 0;
      if (this._extra[i]) return this._extra[i];
      if (!this._instance || !load().tableHas(this._instance, i)) return null;
      const h = this._instance;
      return (...args) => wrap(() => load().callTable(h, i, args));
    }
    set(i, fn) { this._extra[i >>> 0] = fn; }   // functions set from JavaScript stay on the JavaScript side
    grow(n) { const before = this._length; this._length += n >>> 0; return before; }
  }

  class Instance {
    constructor(module, importObject = {}) {
      if (!(module instanceof Module)) throw new TypeError('WebAssembly.Instance: a WebAssembly.Module is needed');
      const list = [];
      const memories = [];
      for (const imp of module._info.imports) {
        const ns = importObject[imp.module];
        const value = ns ? ns[imp.name] : undefined;
        if (imp.kind === 'function') {
          if (typeof value !== 'function') throw new LinkError(`import ${imp.module}.${imp.name} must be a function`);
          list.push({ module: imp.module, name: imp.name, kind: 'function', value });
        } else if (imp.kind === 'global') {
          list.push({ module: imp.module, name: imp.name, kind: 'global', value: value instanceof Global ? value.value : value });
        } else if (imp.kind === 'memory' && value instanceof Memory) {
          memories.push(value);
        }
      }
      const h = wrap(() => load().instantiate(module._bytes, list));
      this._handle = h;
      // an imported memory is this instance's memory from now on (wasm3 gives every module its own)
      for (const m of memories) m._instance = h;
      const exports = {};
      for (const e of module._info.exports) {
        if (e.kind === 'function') {
          const name = e.name;
          const fn = function (...args) { return wrap(() => load().call(h, name, args)); };
          Object.defineProperty(fn, 'name', { value: name });
          exports[name] = fn;
        } else if (e.kind === 'memory') {
          const m = memories[0] || new Memory({ initial: 0 });
          m._instance = h;
          exports[e.name] = m;
        } else if (e.kind === 'global') {
          const g = new Global({ mutable: true }); g._instance = h; g._name = e.name;
          exports[e.name] = g;
        } else if (e.kind === 'table') {
          const t = new Table({ initial: 0 }); t._instance = h; t._length = 1 << 16;
          exports[e.name] = t;
        }
      }
      this.exports = Object.freeze(exports);
    }
  }

  const toBytes = async (src) => {
    src = await src;
    if (src && typeof src.arrayBuffer === 'function') return new Uint8Array(await src.arrayBuffer());
    return src;
  };

  const WebAssembly = {
    Module, Instance, Memory, Table, Global, CompileError, LinkError, RuntimeError,
    validate(src) { try { parse(bytesOf(src)); return true; } catch { return false; } },
    compile: async (src) => new Module(src),
    instantiate: async (src, imports) => {
      if (src instanceof Module) return new Instance(src, imports);
      const module = new Module(src);
      return { module, instance: new Instance(module, imports) };
    },
    compileStreaming: async (src) => new Module(await toBytes(src)),
    instantiateStreaming: async (src, imports) => WebAssembly.instantiate(await toBytes(src), imports),
  };
  Object.defineProperty(WebAssembly, Symbol.toStringTag, { value: 'WebAssembly' });
  Object.defineProperty(globalThis, 'WebAssembly', { value: WebAssembly, writable: true, configurable: true, enumerable: false });
  return WebAssembly;
};
