/*
 Fork doctoralvarez/Nyxian - nyxian_wasm 1.0.0
 Changelog:
  - 1.0.0 (2026-12-25 21:05 America/Mazatlan): WebAssembly for Node.js without JIT. Node 22 built jitless has
    no WebAssembly; this Node-API module runs .wasm with the wasm3 interpreter (no JIT, slower than V8's),
    and lib/nyxian/node_nojit_preload.js builds the WebAssembly object on top of it (Module, Instance,
    Memory, Table, Global, instantiate...). Needs proper testing.

 What JavaScript sees (wasm.js in the preload):
   instantiate(bytes, imports[]) -> handle        imports: [{module, name, kind:"function"|"global", value}]
   call(handle, exportName, args[]) -> result     number / BigInt / undefined / array (several results)
   callTable(handle, index, args[]) -> result     a function of the module's table (emscripten's dynCall)
   memory(handle) -> ArrayBuffer | undefined      the linear memory, as a buffer over wasm3's own bytes
   grow(handle, pages) -> previous pages | -1
   global(handle, name) / setGlobal(handle, name, value)
   free(handle)
 A buffer the memory moved away from (it grew) is detached, as WebAssembly.Memory does.
*/
#include <node_api.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stdio.h>

#include "wasm3.h"
#include "m3_env.h"

#define CHECK(call) do { if ((call) != napi_ok) { return NULL; } } while (0)

typedef struct Import {
    struct Instance* instance;
    napi_ref function;
} Import;

typedef struct Instance {
    IM3Environment env;
    IM3Runtime runtime;
    IM3Module module;
    uint8_t* bytes;          /* wasm3 keeps pointers into the module's bytes */
    Import* imports;
    uint32_t importCount;
    napi_env napi;
    napi_ref buffer;         /* the ArrayBuffer last handed out over the memory */
    uint8_t* bufferData;
    size_t bufferSize;
    napi_value pendingError; /* a JavaScript import threw while wasm ran */
    int hasPendingError;
    char error[256];
} Instance;

static const char* kImportThrew = "[trap] a JavaScript import threw";

static napi_value throw_error(napi_env env, const char* kind, const char* message) {
    /* kind: CompileError / LinkError / RuntimeError, built in JavaScript from the prefix */
    char text[512];
    snprintf(text, sizeof(text), "%s: %s", kind, message ? message : "unknown error");
    napi_throw_error(env, kind, text);
    return NULL;
}

static Instance* get_instance(napi_env env, napi_value value) {
    void* data = NULL;
    if (napi_get_value_external(env, value, &data) != napi_ok || !data) {
        napi_throw_type_error(env, NULL, "not a WebAssembly instance handle");
        return NULL;
    }
    return (Instance*)data;
}

/* the memory moved or changed size: the old buffer is detached so no view reads freed bytes */
static void refresh_memory(Instance* in) {
    if (!in->buffer) return;
    size_t size = 0;
    uint8_t* data = m3_GetMemory(in->module, &size, 0);
    if (data == in->bufferData && size == in->bufferSize) return;
    napi_value old;
    if (napi_get_reference_value(in->napi, in->buffer, &old) == napi_ok && old) {
        bool detachable = false;
        napi_is_detached_arraybuffer(in->napi, old, &detachable);
        if (!detachable) napi_detach_arraybuffer(in->napi, old);
    }
    napi_delete_reference(in->napi, in->buffer);
    in->buffer = NULL;
    in->bufferData = NULL;
    in->bufferSize = 0;
}

static napi_value to_js(napi_env env, M3ValueType type, const void* slot) {
    napi_value v;
    switch (type) {
        case c_m3Type_i32: napi_create_int32(env, *(const int32_t*)slot, &v); break;
        case c_m3Type_i64: napi_create_bigint_int64(env, *(const int64_t*)slot, &v); break;
        case c_m3Type_f32: napi_create_double(env, *(const float*)slot, &v); break;
        case c_m3Type_f64: napi_create_double(env, *(const double*)slot, &v); break;
        default: napi_get_null(env, &v); break;
    }
    return v;
}

static void from_js(napi_env env, M3ValueType type, napi_value value, void* slot) {
    napi_valuetype t = napi_undefined;
    napi_typeof(env, value, &t);
    double d = 0;
    if (type == c_m3Type_i64) {
        int64_t big = 0;
        bool lossless;
        if (t == napi_bigint) napi_get_value_bigint_int64(env, value, &big, &lossless);
        else { napi_value n; if (napi_coerce_to_number(env, value, &n) == napi_ok) napi_get_value_double(env, n, &d); big = (int64_t)d; }
        *(int64_t*)slot = big;
        return;
    }
    if (t == napi_bigint) {
        int64_t big = 0; bool lossless;
        napi_get_value_bigint_int64(env, value, &big, &lossless);
        d = (double)big;
    } else if (t != napi_undefined && t != napi_null) {
        napi_value n;
        if (napi_coerce_to_number(env, value, &n) == napi_ok) napi_get_value_double(env, n, &d);
    }
    switch (type) {
        case c_m3Type_i32: *(int32_t*)slot = (int32_t)(uint32_t)(int64_t)d; break;
        case c_m3Type_f32: *(float*)slot = (float)d; break;
        case c_m3Type_f64: *(double*)slot = d; break;
        default: break;
    }
}

/* wasm calls a JavaScript import: returns first, then the arguments, one 64-bit slot each */
static m3ApiRawFunction(call_import) {
    Import* imp = (Import*)_ctx->userdata;
    Instance* in = imp->instance;
    napi_env env = in->napi;
    IM3Function f = _ctx->function;
    uint32_t argc = m3_GetArgCount(f), retc = m3_GetRetCount(f);
    uint64_t* rets = _sp;
    uint64_t* args = _sp + retc;
    refresh_memory(in);   /* wasm may have grown its memory before calling out */
    napi_value argv[32];
    if (argc > 32) return "[trap] too many arguments for a JavaScript import";
    for (uint32_t i = 0; i < argc; i++) argv[i] = to_js(env, m3_GetArgType(f, i), &args[i]);
    napi_value fn, global, result;
    napi_get_reference_value(env, imp->function, &fn);
    napi_get_global(env, &global);
    napi_status status = napi_call_function(env, global, fn, argc, argv, &result);
    if (status != napi_ok) {
        bool pending = false;
        napi_is_exception_pending(env, &pending);
        if (pending) {
            napi_value e;
            napi_get_and_clear_last_exception(env, &e);
            in->pendingError = e;
            in->hasPendingError = 1;
        }
        return kImportThrew;
    }
    if (retc == 1) {
        from_js(env, m3_GetRetType(f, 0), result, &rets[0]);
    } else if (retc > 1) {
        for (uint32_t i = 0; i < retc; i++) {
            napi_value item;
            napi_get_element(env, result, i, &item);
            from_js(env, m3_GetRetType(f, i), item, &rets[i]);
        }
    }
    return m3Err_none;
}

static void free_instance(Instance* in) {
    if (!in) return;
    for (uint32_t i = 0; i < in->importCount; i++) if (in->imports[i].function) napi_delete_reference(in->napi, in->imports[i].function);
    free(in->imports);
    if (in->buffer) napi_delete_reference(in->napi, in->buffer);
    if (in->runtime) m3_FreeRuntime(in->runtime);   /* frees the loaded module too */
    else if (in->module) m3_FreeModule(in->module);
    if (in->env) m3_FreeEnvironment(in->env);
    free(in->bytes);
    free(in);
}

static void finalize_instance(napi_env env, void* data, void* hint) {
    (void)env; (void)hint;
    free_instance((Instance*)data);
}

static napi_value get_string(napi_env env, napi_value obj, const char* key, char* out, size_t cap) {
    napi_value v;
    size_t len = 0;
    out[0] = 0;
    if (napi_get_named_property(env, obj, key, &v) != napi_ok) return NULL;
    if (napi_get_value_string_utf8(env, v, out, cap, &len) != napi_ok) return NULL;
    return v;
}

/* instantiate(bytes, imports) */
static napi_value Instantiate(napi_env env, napi_callback_info info) {
    size_t argc = 2;
    napi_value argv[2];
    CHECK(napi_get_cb_info(env, info, &argc, argv, NULL, NULL));
    void* data = NULL;
    size_t length = 0;
    bool typed = false;
    napi_is_typedarray(env, argv[0], &typed);
    if (typed) {
        napi_typedarray_type tt; napi_value ab; size_t offset;
        CHECK(napi_get_typedarray_info(env, argv[0], &tt, &length, &data, &ab, &offset));
    } else {
        CHECK(napi_get_arraybuffer_info(env, argv[0], &data, &length));
    }
    Instance* in = calloc(1, sizeof(Instance));
    in->napi = env;
    in->bytes = malloc(length ? length : 1);
    memcpy(in->bytes, data, length);
    in->env = m3_NewEnvironment();
    in->runtime = m3_NewRuntime(in->env, 1024 * 1024, NULL);
    if (!in->env || !in->runtime) { free_instance(in); return throw_error(env, "RuntimeError", "wasm3 could not start"); }
    M3Result r = m3_ParseModule(in->env, &in->module, in->bytes, (uint32_t)length);
    if (r) { snprintf(in->error, sizeof(in->error), "%s", r); free_instance(in); return throw_error(env, "CompileError", r); }
    r = m3_LoadModule(in->runtime, in->module);
    if (r) {
        char text[256]; snprintf(text, sizeof(text), "%s", r);
        m3_FreeModule(in->module); in->module = NULL;
        free_instance(in);
        return throw_error(env, "CompileError", text);
    }
    uint32_t count = 0;
    if (argc > 1) napi_get_array_length(env, argv[1], &count);
    in->imports = calloc(count ? count : 1, sizeof(Import));
    in->importCount = count;
    for (uint32_t i = 0; i < count; i++) {
        napi_value item, value;
        char mod[256], name[256], kind[32];
        napi_get_element(env, argv[1], i, &item);
        get_string(env, item, "module", mod, sizeof(mod));
        get_string(env, item, "name", name, sizeof(name));
        get_string(env, item, "kind", kind, sizeof(kind));
        napi_get_named_property(env, item, "value", &value);
        if (strcmp(kind, "function") == 0) {
            in->imports[i].instance = in;
            napi_create_reference(env, value, 1, &in->imports[i].function);
            r = m3_LinkRawFunctionEx(in->module, mod, name, NULL, call_import, &in->imports[i]);
            if (r && r != m3Err_functionLookupFailed) {
                char text[512]; snprintf(text, sizeof(text), "%s.%s: %s", mod, name, r);
                free_instance(in);
                return throw_error(env, "LinkError", text);
            }
        } else if (strcmp(kind, "global") == 0) {
            M3TaggedValue tv; memset(&tv, 0, sizeof(tv));
            napi_valuetype t; napi_typeof(env, value, &t);
            if (t == napi_bigint) { bool lossless; int64_t b; napi_get_value_bigint_int64(env, value, &b, &lossless); tv.type = c_m3Type_i64; tv.value.i64 = (uint64_t)b; }
            else { double d = 0; napi_get_value_double(env, value, &d); tv.type = c_m3Type_f64; tv.value.f64 = d; }
            m3_LinkGlobal(in->module, mod, name, &tv);   /* best effort: types are matched by wasm3 */
        }
    }
    r = m3_RunStart(in->module);
    if (r) {
        if (in->hasPendingError) { napi_value e = in->pendingError; free_instance(in); napi_throw(env, e); return NULL; }
        char text[256]; snprintf(text, sizeof(text), "%s", r);
        free_instance(in);
        return throw_error(env, "RuntimeError", text);
    }
    napi_value handle;
    CHECK(napi_create_external(env, in, finalize_instance, NULL, &handle));
    return handle;
}

static napi_value results_to_js(napi_env env, IM3Function f) {
    uint32_t retc = m3_GetRetCount(f);
    napi_value out;
    if (retc == 0) { napi_get_undefined(env, &out); return out; }
    uint64_t slots[16];
    const void* ptrs[16];
    if (retc > 16) retc = 16;
    for (uint32_t i = 0; i < retc; i++) ptrs[i] = &slots[i];
    M3Result r = m3_GetResults(f, retc, ptrs);
    if (r) return throw_error(env, "RuntimeError", r);
    if (retc == 1) return to_js(env, m3_GetRetType(f, 0), &slots[0]);
    napi_create_array_with_length(env, retc, &out);
    for (uint32_t i = 0; i < retc; i++) napi_set_element(env, out, i, to_js(env, m3_GetRetType(f, i), &slots[i]));
    return out;
}

static napi_value call_function(napi_env env, Instance* in, IM3Function f, napi_value args) {
    uint32_t argc = m3_GetArgCount(f), given = 0;
    if (args) napi_get_array_length(env, args, &given);
    uint64_t slots[64];
    const void* ptrs[64];
    if (argc > 64) return throw_error(env, "RuntimeError", "too many arguments");
    for (uint32_t i = 0; i < argc; i++) {
        napi_value v;
        slots[i] = 0;
        if (i < given) napi_get_element(env, args, i, &v); else napi_get_undefined(env, &v);
        from_js(env, m3_GetArgType(f, i), v, &slots[i]);
        ptrs[i] = &slots[i];
    }
    napi_env saved = in->napi;
    in->napi = env;
    in->hasPendingError = 0;
    M3Result r = m3_Call(f, argc, ptrs);
    in->napi = saved;
    refresh_memory(in);
    if (r) {
        if (in->hasPendingError) { in->hasPendingError = 0; napi_throw(env, in->pendingError); return NULL; }
        M3ErrorInfo ei; memset(&ei, 0, sizeof(ei));
        m3_GetErrorInfo(in->runtime, &ei);
        char text[400];
        snprintf(text, sizeof(text), "%s%s%s", r, ei.message ? " " : "", ei.message ? ei.message : "");
        m3_ResetErrorInfo(in->runtime);
        return throw_error(env, "RuntimeError", text);
    }
    return results_to_js(env, f);
}

/* call(handle, name, args) */
static napi_value Call(napi_env env, napi_callback_info info) {
    size_t argc = 3;
    napi_value argv[3];
    CHECK(napi_get_cb_info(env, info, &argc, argv, NULL, NULL));
    Instance* in = get_instance(env, argv[0]);
    if (!in) return NULL;
    char name[512]; size_t len;
    CHECK(napi_get_value_string_utf8(env, argv[1], name, sizeof(name), &len));
    IM3Function f = NULL;
    M3Result r = m3_FindFunctionIn(&f, in->module, name);
    if (r || !f) return throw_error(env, "LinkError", r ? r : "export not found");
    return call_function(env, in, f, argc > 2 ? argv[2] : NULL);
}

/* callTable(handle, index, args) */
static napi_value CallTable(napi_env env, napi_callback_info info) {
    size_t argc = 3;
    napi_value argv[3];
    CHECK(napi_get_cb_info(env, info, &argc, argv, NULL, NULL));
    Instance* in = get_instance(env, argv[0]);
    if (!in) return NULL;
    uint32_t index = 0;
    CHECK(napi_get_value_uint32(env, argv[1], &index));
    IM3Function f = NULL;
    M3Result r = m3_GetTableFunction(&f, in->module, index);
    if (r || !f) return throw_error(env, "RuntimeError", r ? r : "no function at that table index");
    return call_function(env, in, f, argc > 2 ? argv[2] : NULL);
}

/* tableHas(handle, index) -> bool */
static napi_value TableHas(napi_env env, napi_callback_info info) {
    size_t argc = 2;
    napi_value argv[2], out;
    CHECK(napi_get_cb_info(env, info, &argc, argv, NULL, NULL));
    Instance* in = get_instance(env, argv[0]);
    if (!in) return NULL;
    uint32_t index = 0;
    CHECK(napi_get_value_uint32(env, argv[1], &index));
    IM3Function f = NULL;
    M3Result r = m3_GetTableFunction(&f, in->module, index);
    napi_get_boolean(env, !r && f, &out);
    return out;
}

/* memory(handle) -> ArrayBuffer over the linear memory (same one while it does not move) */
static napi_value Memory(napi_env env, napi_callback_info info) {
    size_t argc = 1;
    napi_value argv[1], out;
    CHECK(napi_get_cb_info(env, info, &argc, argv, NULL, NULL));
    Instance* in = get_instance(env, argv[0]);
    if (!in) return NULL;
    in->napi = env;
    refresh_memory(in);
    if (in->buffer && napi_get_reference_value(env, in->buffer, &out) == napi_ok && out) return out;
    size_t size = 0;
    uint8_t* data = m3_GetMemory(in->module, &size, 0);
    if (!data) { napi_get_undefined(env, &out); return out; }
    CHECK(napi_create_external_arraybuffer(env, data, size, NULL, NULL, &out));
    napi_create_reference(env, out, 1, &in->buffer);
    in->bufferData = data;
    in->bufferSize = size;
    return out;
}

/* grow(handle, deltaPages) -> previous pages, or -1 */
static napi_value Grow(napi_env env, napi_callback_info info) {
    size_t argc = 2;
    napi_value argv[2], out;
    CHECK(napi_get_cb_info(env, info, &argc, argv, NULL, NULL));
    Instance* in = get_instance(env, argv[0]);
    if (!in) return NULL;
    uint32_t delta = 0;
    CHECK(napi_get_value_uint32(env, argv[1], &delta));
    IM3Memory mem = Module_Memory0(in->module);
    if (!mem || !mem->mallocated && mem->numPages == 0 && mem->maxPages == 0) { napi_create_int32(env, -1, &out); return out; }
    u64 before = mem->numPages;
    M3Result r = delta ? ResizeMemory(in->runtime, mem, before + delta) : m3Err_none;
    in->napi = env;
    refresh_memory(in);
    napi_create_int64(env, r ? -1 : (int64_t)before, &out);
    return out;
}

/* global(handle, name) */
static napi_value Global(napi_env env, napi_callback_info info) {
    size_t argc = 2;
    napi_value argv[2], out;
    CHECK(napi_get_cb_info(env, info, &argc, argv, NULL, NULL));
    Instance* in = get_instance(env, argv[0]);
    if (!in) return NULL;
    char name[512]; size_t len;
    CHECK(napi_get_value_string_utf8(env, argv[1], name, sizeof(name), &len));
    IM3Global g = m3_FindGlobal(in->module, name);
    if (!g) { napi_get_undefined(env, &out); return out; }
    M3TaggedValue tv; memset(&tv, 0, sizeof(tv));
    if (m3_GetGlobal(g, &tv)) { napi_get_undefined(env, &out); return out; }
    return to_js(env, tv.type, &tv.value);
}

/* setGlobal(handle, name, value) */
static napi_value SetGlobal(napi_env env, napi_callback_info info) {
    size_t argc = 3;
    napi_value argv[3], out;
    CHECK(napi_get_cb_info(env, info, &argc, argv, NULL, NULL));
    Instance* in = get_instance(env, argv[0]);
    if (!in) return NULL;
    char name[512]; size_t len;
    CHECK(napi_get_value_string_utf8(env, argv[1], name, sizeof(name), &len));
    IM3Global g = m3_FindGlobal(in->module, name);
    napi_get_undefined(env, &out);
    if (!g) return out;
    M3TaggedValue tv; memset(&tv, 0, sizeof(tv));
    tv.type = m3_GetGlobalType(g);
    from_js(env, tv.type, argv[2], &tv.value);
    M3Result r = m3_SetGlobal(g, &tv);
    if (r) return throw_error(env, "RuntimeError", r);
    return out;
}

static napi_value Init(napi_env env, napi_value exports) {
    napi_property_descriptor props[] = {
        { "instantiate", NULL, Instantiate, NULL, NULL, NULL, napi_default, NULL },
        { "call", NULL, Call, NULL, NULL, NULL, napi_default, NULL },
        { "callTable", NULL, CallTable, NULL, NULL, NULL, napi_default, NULL },
        { "tableHas", NULL, TableHas, NULL, NULL, NULL, napi_default, NULL },
        { "memory", NULL, Memory, NULL, NULL, NULL, napi_default, NULL },
        { "grow", NULL, Grow, NULL, NULL, NULL, napi_default, NULL },
        { "global", NULL, Global, NULL, NULL, NULL, napi_default, NULL },
        { "setGlobal", NULL, SetGlobal, NULL, NULL, NULL, napi_default, NULL },
    };
    napi_define_properties(env, exports, sizeof(props) / sizeof(props[0]), props);
    return exports;
}

NAPI_MODULE(NODE_GYP_MODULE_NAME, Init)
