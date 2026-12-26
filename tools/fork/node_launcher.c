/*
 Fork doctoralvarez/Nyxian — version 1.2.0
 Changelog:
  - 1.2.0 (2026-12-26 12:49 America/Mazatlan): --experimental-require-module too: require() loads packages
    that are ES modules only (vega 6, arquero 8, pdfjs-dist...), as Node 22.12+ does by default.
  - 1.1.0 (2026-12-24 11:52 America/Mazatlan): Node 22 without JIT: when
    lib/nyxian/node_nojit_preload.js is there (Node 22's runtime), node gets
    --no-expose-wasm (no more "disabling flag --expose_wasm" warning on every
    command) and --require of that file (fetch and TypeScript without
    WebAssembly). NYXIAN_NODE_JIT=1 leaves both out, for a JIT build later.
    Needs proper testing.
  - 1.0.0 (2026-11-10): `node` for Nyxian. A tiny executable that loads
    Node.js for iOS (nodejs-mobile's NodeMobile, by absolute path from
    NYXIAN_NODE_HOME) and runs node_start with the command line, so Nyxian
    runs it as a utility like python3. Node.js on iOS runs without JIT
    (V8 --jitless, nodejs-mobile's standard build).
*/

#include <dlfcn.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

int main(int argc, char *argv[])
{
    const char *home = getenv("NYXIAN_NODE_HOME");
    if(home == NULL || home[0] == 0)
    {
        fprintf(stderr, "node: NYXIAN_NODE_HOME is not set (start Node.js from Nyxian)\n");
        return 1;
    }
    char path[PATH_MAX];
    snprintf(path, sizeof(path), "%s/lib/NodeMobile", home);

    void *node = dlopen(path, RTLD_NOW | RTLD_GLOBAL);
    if(node == NULL)
    {
        fprintf(stderr, "node: cannot load %s: %s\n", path, dlerror());
        return 1;
    }
    int (*nodeStart)(int, char **) = (int (*)(int, char **))dlsym(node, "node_start");
    if(nodeStart == NULL)
    {
        fprintf(stderr, "node: node_start not found: %s\n", dlerror());
        return 1;
    }

    /* Node 22 without JIT: two arguments of our own right after argv[0] */
    char preload[PATH_MAX];
    snprintf(preload, sizeof(preload), "%s/lib/nyxian/node_nojit_preload.js", home);
    const char *jit = getenv("NYXIAN_NODE_JIT");
    int noJit = (jit == NULL || strcmp(jit, "1") != 0) && access(preload, R_OK) == 0;
    char requireArg[PATH_MAX + 16];
    snprintf(requireArg, sizeof(requireArg), "--require=%s", preload);
    const char *extra[3];
    int extraCount = 0;
    if(noJit)
    {
        extra[extraCount++] = "--no-expose-wasm";
        extra[extraCount++] = requireArg;
    }
    extra[extraCount++] = "--experimental-require-module";
    int count = argc + extraCount;

    /* node (libuv) expects the arguments in one block of memory, as the kernel lays them out */
    size_t total = 0;
    for(int i = 0; i < argc; i++) total += strlen(argv[i]) + 1;
    for(int i = 0; i < extraCount; i++) total += strlen(extra[i]) + 1;
    char *block = malloc(total);
    char **args = malloc(sizeof(char *) * (size_t)(count + 1));
    if(block == NULL || args == NULL) return 1;
    char *cursor = block;
    int n = 0;
    for(int i = 0; i < argc; i++)
    {
        size_t length = strlen(argv[i]) + 1;
        memcpy(cursor, argv[i], length);
        args[n++] = cursor;
        cursor += length;
        if(i == 0)
        {
            for(int j = 0; j < extraCount; j++)
            {
                size_t extraLength = strlen(extra[j]) + 1;
                memcpy(cursor, extra[j], extraLength);
                args[n++] = cursor;
                cursor += extraLength;
            }
        }
    }
    args[n] = NULL;
    /* argv[0] as node knows itself: process.execPath is this launcher */
    return nodeStart(count, args);
}
