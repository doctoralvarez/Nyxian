# Fork doctoralvarez/Nyxian - nyxian_gyp 1.5.0
# 1.5.0 (2026-12-27 00:00 America/Mazatlan): the Node headers' config.gypi was made on an Intel Mac (target_arch and host_arch
#   'x64') and won over our arm64, so argon2 compiled its x86 SSE code (opt.c: emmintrin.h errors). A copy of
#   config.gypi with both set to 'arm64' is used instead. Needs proper testing.
# 1.4.0 (2026-12-26 17:33 America/Mazatlan): node -p "/regex/.test(process.env.A || '' + ...)" (argon2's
#   _FORTIFY_SOURCE check) is answered here: the node started for it hung on the iPad. That node
#   now waits 20 s, not 60.
# 1.3.1 (2026-12-26 12:35 America/Mazatlan): that node runs in the shell's own process group (in a group of its
#   own it could be stopped by the terminal and npm i argon2 hung), is stopped after 60 s, and says so.
# 1.3.0 (2026-12-26 11:50 America/Mazatlan): a <!(node -p ...) not answered here runs real node through Nyxian's
#   posix_spawn (the shell's spawner), its output read from a pipe (argon2: _FORTIFY_SOURCE test).
#   -Werror is dropped (a warning of this compiler must not stop a module that builds on a Mac).
# 1.2.1 (2026-12-25 21:52 America/Mazatlan): libraries/ldflags written as one string with spaces
#   (node-gyp's addon.gypi: '-undefined dynamic_lookup') are split like a shell would; the linker
#   saw ' dynamic_lookup' and left napi_* undefined (bcrypt).
# 1.2.0 (2026-12-25 20:37 America/Mazatlan): links with -Wl,-undefined,dynamic_lookup in one argument: the
#   shell took dynamic_lookup for a file and the linker saw no treatment (napi_* undefined).
# 1.1.0 (2026-12-25 16:12 America/Mazatlan): gyp's options built with type() (a class body could not
#   see the folder: "name 'depth' is not defined"); <!(node -p process.versions.node...) answered.
# node-gyp for Nyxian: builds a Node.js native module (binding.gyp) with Nyxian's compiler (clang through
# the shell's cc_run), in this process: no make, no sh, no node child processes (iOS starts none).
# gyp itself is npm's own copy (node-gyp's gyp, in the Node runtime); its <!(...) commands are answered
# here for the usual cases (node-addon-api, nan). Output: build/Release/<target>.node, signed by Nyxian.
# Needs proper testing.
import glob
import json
import os
import re
import shlex
import sys

_SOURCES = (".c", ".cc", ".cpp", ".cxx", ".c++", ".m", ".mm", ".s", ".S")
_CXX = (".cc", ".cpp", ".cxx", ".c++", ".mm")
_DROP = re.compile(r"^(-arch|-mmacosx-version-min|-mmacos-version-min|-isysroot|-target)")


def _home():
    return os.environ.get("NYXIAN_NODE_HOME", "")


def _node_version():
    try:
        with open(os.path.join(_home(), "VERSION")) as f:
            return f.read().strip().lstrip("v") or "22.9.0"
    except OSError:
        return "22.9.0"


def _gyp_module():
    pylib = os.path.join(_home(), "lib/node_modules/npm/node_modules/node-gyp/gyp/pylib")
    if not os.path.isdir(pylib):
        raise RuntimeError("npm's gyp was not found (%s)" % pylib)
    if pylib not in sys.path:
        sys.path.insert(0, pylib)
    import gyp
    import gyp.input
    return gyp


def _package_dir(name, start):
    folder = os.path.abspath(start)
    while True:
        candidate = os.path.join(folder, "node_modules", name)
        if os.path.isfile(os.path.join(candidate, "package.json")):
            return candidate
        parent = os.path.dirname(folder)
        if parent == folder:
            return None
        folder = parent


def _js_expression(command):
    """The JavaScript after node's -p/-e/--print, or None."""
    try:
        argv = shlex.split(command) if isinstance(command, str) else [str(a) for a in command]
    except ValueError:
        return None
    for i, arg in enumerate(argv[:-1]):
        if arg in ("-p", "-e", "--print", "--eval"):
            return argv[i + 1]
    return None


def _env_regex_test(command):
    """/regex/flags.test(process.env.A || '' + ...): 'true' or 'false' from this environment."""
    expr = _js_expression(command)
    if not expr:
        return None
    expr = expr.strip()
    if expr.startswith("console.log(") and expr.endswith(")"):
        expr = expr[len("console.log("):-1].strip()
    m = re.fullmatch(r"/(.+)/([a-z]*)\.test\((.*)\)", expr, re.S)
    if not m:
        return None
    pattern, flags, arg = m.groups()
    names = re.findall(r"process\.env\.([A-Za-z_][A-Za-z0-9_]*)", arg)
    rest = re.sub(r"process\.env\.[A-Za-z_][A-Za-z0-9_]*|\|\||''|\"\"|[+()\s]", "", arg)
    if not names or rest:
        return None
    value = "".join(os.environ.get(n, "") for n in names)
    py = (re.I if "i" in flags else 0) | (re.M if "m" in flags else 0) | (re.S if "s" in flags else 0)
    try:
        return "true" if re.search(pattern, value, py) else "false"
    except re.error:
        return None


def _answer(command, cwd):
    """What `node -p/-e "require('x')..."` would print, for the packages binding.gyp files ask."""
    text = command if isinstance(command, str) else " ".join(command)
    if "process.version" in text:  # process.versions.node(.split(".")[0]) / process.version
        version = _node_version()
        if "split" in text and "[0]" in text:
            return version.split(".")[0]
        return ("v" + version) if "process.version)" in text or text.rstrip('"\' ').endswith("process.version") else version
    tested = _env_regex_test(command)
    if tested is not None:
        return tested
    m = re.search(r"""require\(\s*['"]([^'"]+)['"]\s*\)((?:\.[A-Za-z_]+)*)""", text)
    if not m or "node" not in text.split()[0]:
        raise RuntimeError("cannot run '%s' on iOS (no child processes)" % text)
    name, attrs = m.group(1), m.group(2)
    folder = _package_dir(name, cwd)
    if not folder:
        raise RuntimeError("'%s': package %s is not installed" % (text, name))
    rel = os.path.relpath(folder, cwd)
    if name == "node-addon-api":
        values = {".include": '"%s"' % folder, ".include_dir": folder,
                  ".gyp": os.path.join(rel, "node_api.gyp") + ":nothing",
                  ".targets": os.path.join(rel, "node_addon_api.gyp"),
                  "": folder}
        if attrs in values:
            return values[attrs]
    if name == "nan" and attrs in ("", ".include"):
        return rel
    if attrs in ("", ".include", ".include_dir"):
        return folder
    raise RuntimeError("cannot answer '%s' without running node" % text)


def _run_node(command, cwd):
    """Real node for a <!(node ...) answered nowhere else: started with Nyxian's posix_spawn (the
    shell's spawner, the same way the shell starts node), output read from a pipe."""
    node = os.environ.get("NYXIAN_NODE")
    argv = shlex.split(command) if isinstance(command, str) else [str(a) for a in command]
    if not node or not argv or os.path.basename(argv[0]) not in ("node", "nodejs"):
        raise RuntimeError("cannot run '%s' on iOS (no child processes)" % command)
    try:
        from nyxian_shell import spawner
    except Exception:
        raise RuntimeError("cannot run '%s' outside Nyxian's shell" % command)
    argv[0] = node
    read_end, write_end = os.pipe()
    null_in = os.open(os.devnull, os.O_RDONLY)
    null_err = os.open(os.devnull, os.O_WRONLY)
    here = os.getcwd()
    sys.stdout.write("  node: %s\n" % (command if isinstance(command, str) else " ".join(command))[:120])
    sys.stdout.flush()
    try:
        os.chdir(cwd)
        # the shell's own process group: one of its own is not the terminal's and can be stopped
        pid = spawner().spawn(node, argv, dict(os.environ), {0: null_in, 1: write_end, 2: null_err}, os.getpgrp())
    finally:
        os.chdir(here)
        for fd in (write_end, null_in, null_err):
            os.close(fd)
    import select
    import signal
    import time
    chunks, deadline = [], time.time() + 20
    while True:
        left = deadline - time.time()
        ready = select.select([read_end], [], [], max(left, 0))[0] if left > 0 else []
        if not ready:
            try:
                os.kill(pid, signal.SIGKILL)
            except OSError:
                pass
            os.close(read_end)
            try:
                os.waitpid(pid, 0)
            except OSError:
                pass
            raise RuntimeError("'%s' did not answer in 20 s" % command)
        chunk = os.read(read_end, 65536)
        if not chunk:
            break
        chunks.append(chunk)
    os.close(read_end)
    _, status = os.waitpid(pid, 0)
    code = os.waitstatus_to_exitcode(status) if hasattr(os, "waitstatus_to_exitcode") else (status >> 8)
    text = b"".join(chunks).decode("utf-8", "replace").strip()
    if code:
        raise RuntimeError("'%s' ended with status %d" % (command, code))
    return text


class _FakePopen:
    """gyp's <!(...) runs commands with subprocess.Popen: answered here, else by real node."""
    def __init__(self, args, **kwargs):
        self._cwd = kwargs.get("cwd") or os.getcwd()
        try:
            try:
                answer = _answer(args, self._cwd)
            except RuntimeError:
                answer = _run_node(args, self._cwd)
            self._out, self._err, self.returncode = answer.encode() + b"\n", b"", 0
        except (RuntimeError, OSError) as error:
            self._out, self._err, self.returncode = b"", str(error).encode(), 1

    def communicate(self, *a, **k):
        return self._out, self._err

    def wait(self, *a, **k):
        return self.returncode

    def poll(self):
        return self.returncode


class _FakeSubprocess:
    PIPE = -1
    STDOUT = -2
    DEVNULL = -3
    Popen = _FakePopen
    CalledProcessError = Exception

    @staticmethod
    def check_output(args, **kwargs):
        p = _FakePopen(args, **kwargs)
        if p.returncode:
            raise RuntimeError(p._err.decode())
        return p._out

    @staticmethod
    def call(*a, **k):
        return 1

    @staticmethod
    def run(args, **kwargs):
        p = _FakePopen(args, **kwargs)
        if p.returncode:
            sys.stderr.write("node-gyp: %s\n" % p._err.decode())
        return type("Completed", (), {"returncode": p.returncode, "stdout": p._out, "stderr": p._err})()


def _load(build_file):
    gyp = _gyp_module()
    import gyp.input as gin
    gin.subprocess = _FakeSubprocess
    home = _home()
    include = os.path.join(home, "include", "node")
    node_gyp = os.path.join(home, "lib/node_modules/npm/node_modules/node-gyp")
    depth = os.path.dirname(os.path.abspath(build_file))
    config = os.path.join(include, "config.gypi")
    if os.path.isfile(config):
        # 1.5.0: this device is arm64 whatever Mac made the headers
        try:
            with open(config) as f:
                text = f.read()
            text = re.sub(r"""(['"](?:target_arch|host_arch)['"]\s*:\s*)['"][^'"]*['"]""", r"\1'arm64'", text)
            os.makedirs(os.path.join(depth, "build"), exist_ok=True)
            config = os.path.join(depth, "build", "nyxian_config.gypi")
            with open(config, "w") as f:
                f.write(text)
        except OSError:
            pass
    includes = [p for p in (config, os.path.join(node_gyp, "addon.gypi"),
                            os.path.join(include, "common.gypi")) if os.path.isfile(p)]
    variables = {
        "OS": "mac", "host_arch": "arm64", "target_arch": "arm64", "nodedir": home, "node_root_dir": home,
        "node_gyp_dir": node_gyp, "node_lib_file": "", "node_module_version": "", "module_root_dir": depth,
        "node_engine": "v8", "standalone_static_library": 0, "configuration": "Release",
        "PRODUCT_DIR": os.path.join(depth, "build", "Release"),
        "SHARED_INTERMEDIATE_DIR": os.path.join(depth, "build", "Release", "gen"),
        "INTERMEDIATE_DIR": os.path.join(depth, "build", "Release", "obj"),
        "visibility": "default", "clang": 1, "python": "python3", "napi_build_version": "9",
    }
    Options = type("Options", (), {"generator_output": None, "suffix": "", "toplevel_dir": depth, "depth": depth,
                                   "defines": [], "includes": [], "generator_flags": []})
    params = {"options": Options, "generator_flags": {}, "cwd": depth, "build_files_arg": [build_file],
              "gyp_binary": "gyp", "home_dot_gyp": None, "target_arch": "arm64", "flavor": "linux", "parallel": False, "root_targets": None}
    loaded = gyp.Load([build_file], "make", default_variables=variables, includes=includes,
                      depth=depth, params=params, check=False, circular_check=False)
    flat, targets = loaded[-3], loaded[-2]   # [generator,] flat_list, targets, data
    return flat, targets


def _flags(target, base, cxx):
    out = []
    for d in target.get("defines", []):
        out.append("-D" + str(d))
    for i in target.get("include_dirs", []):
        out += ["-I", i if os.path.isabs(i) else os.path.join(base, i)]
    xs = target.get("xcode_settings", {})
    out += [f for f in target.get("cflags", []) if not _DROP.match(str(f))]
    out += [f for f in xs.get("OTHER_CFLAGS", []) if not _DROP.match(str(f))]
    if cxx:
        out += [f for f in target.get("cflags_cc", []) if not _DROP.match(str(f))]
        out += [f for f in xs.get("OTHER_CPLUSPLUSFLAGS", []) if not _DROP.match(str(f)) and f != "$(inherited)"]
        std = xs.get("CLANG_CXX_LANGUAGE_STANDARD")
        out.append("-std=" + std if std else "-std=gnu++17")
        if xs.get("GCC_ENABLE_CPP_EXCEPTIONS") == "YES" or "-fexceptions" in out:
            out.append("-fexceptions")
        else:
            out.append("-fno-exceptions")
        if xs.get("GCC_ENABLE_CPP_RTTI") == "NO":
            out.append("-fno-rtti")
        if xs.get("CLANG_CXX_LIBRARY"):
            out.append("-stdlib=" + xs["CLANG_CXX_LIBRARY"])
    else:
        out += [f for f in target.get("cflags_c", [])]
    opt = xs.get("GCC_OPTIMIZATION_LEVEL")
    out.append("-O" + opt if opt else "-O3")
    if xs.get("GCC_SYMBOLS_PRIVATE_EXTERN") == "YES":
        out.append("-fvisibility=hidden")
    return [str(f) for f in out if not str(f).startswith("-Werror")]


def build(folder, out, err):
    """node-gyp rebuild in FOLDER: every target of binding.gyp; .node files in build/Release."""
    from nyxian_shell import cc_run
    folder = os.path.abspath(folder)
    build_file = os.path.join(folder, "binding.gyp")
    if not os.path.isfile(os.path.join(_home(), "include", "node", "node_api.h")):
        err.write("node-gyp: Node's headers are not in this build of Nyxian\n")
        return 1
    try:
        flat, targets = _load(build_file)
    except Exception as error:
        err.write("node-gyp: %s: %s\n" % (os.path.basename(folder), error))
        return 1
    release = os.path.join(folder, "build", "Release")
    objects_of = {}
    status = 0
    for qualified in flat:  # dependencies first
        target = dict(targets[qualified])
        # gyp keeps defines, include_dirs, cflags, xcode_settings... in each configuration: Release's
        config = target.get("configurations", {}).get(target.get("default_configuration", "Release"), {})
        target.update(config)
        gyp_file = qualified.split(":")[0]
        base = os.path.dirname(gyp_file) if os.path.isabs(gyp_file) else os.path.join(folder, os.path.dirname(gyp_file))
        name = target.get("target_name", "target")
        kind = target.get("type", "none")
        if target.get("actions") or target.get("rules"):
            err.write("node-gyp: %s: its actions/rules are skipped (they run programs)\n" % name)
        objdir = os.path.join(release, "obj", name)
        objects = []
        for source in target.get("sources", []):
            src = source if os.path.isabs(source) else os.path.join(base, source)
            if not src.endswith(_SOURCES):
                continue
            obj = os.path.join(objdir, os.path.relpath(src, base).replace("..", "__") + ".o")
            os.makedirs(os.path.dirname(obj), exist_ok=True)
            cxx = src.endswith(_CXX)
            out.write("  CC %s\n" % os.path.relpath(src, folder))
            if cc_run(_flags(target, base, cxx) + ["-c", src, "-o", obj], out, err, cxx=cxx) != 0:
                return 1
            objects.append(obj)
        deps = []
        for dep in target.get("dependencies", []):
            deps += objects_of.get(dep, [])
        objects_of[qualified] = objects + deps
        if kind in ("loadable_module", "shared_library", "executable"):
            os.makedirs(release, exist_ok=True)
            ext = target.get("product_extension", "node" if kind == "loadable_module" else "dylib")
            product = os.path.join(release, (target.get("product_name") or name) + ("." + ext if ext and kind != "executable" else ""))
            link = ["-Wl,-undefined,dynamic_lookup"]
            link += ["-bundle"] if kind == "loadable_module" else (["-dynamiclib"] if kind == "shared_library" else [])
            libs = [w for l in target.get("libraries", []) + target.get("link_settings", {}).get("libraries", []) for w in shlex.split(str(l))]
            libs = [l for l in libs if not l.endswith(".lib")]
            ldflags = [w for f in target.get("ldflags", []) + target.get("xcode_settings", {}).get("OTHER_LDFLAGS", []) for w in shlex.split(str(f)) if not _DROP.match(w)]
            out.write("  LINK %s\n" % os.path.relpath(product, folder))
            anycxx = any(o.endswith(tuple(e + ".o" for e in _CXX)) for o in objects_of[qualified])
            if cc_run(link + objects_of[qualified] + libs + ldflags + ["-o", product], out, err, cxx=anycxx) != 0:
                return 1
            out.write("  %s\n" % os.path.relpath(product, folder))
    return status


def build_tree(folder, out, err):
    """After npm install: every package with a binding.gyp and no built .node gets compiled."""
    found = []
    for gypfile in glob.glob(os.path.join(folder, "node_modules", "**", "binding.gyp"), recursive=True):
        package = os.path.dirname(gypfile)
        if os.path.basename(os.path.dirname(package)) == "node_modules" or os.path.basename(os.path.dirname(os.path.dirname(package))) == "node_modules":
            if not glob.glob(os.path.join(package, "build", "Release", "*.node")):
                found.append(package)
    status = 0
    for package in sorted(set(found)):
        out.write("Native module: %s (compiled on this device)\n" % os.path.relpath(package, folder))
        out.flush()
        if build(package, out, err) != 0:
            status = 1
    if found and status == 0:
        out.write("Open a new window (Nyxian signs new modules there if needed) and require() them.\n")
    return status


def main(argv=None):
    argv = list(sys.argv[1:] if argv is None else argv)
    command = argv[0] if argv else "rebuild"
    if command in ("rebuild", "build", "configure", "install"):
        if command == "configure":
            return 0
        return build(os.getcwd(), sys.stdout, sys.stderr)
    if command == "clean":
        import shutil
        shutil.rmtree(os.path.join(os.getcwd(), "build"), ignore_errors=True)
        return 0
    if command == "all":
        return build_tree(os.getcwd(), sys.stdout, sys.stderr)
    sys.stdout.write("usage: node-gyp rebuild|build|clean|all   (all: every package in node_modules)\n")
    return 0 if command in ("-h", "--help", "help") else 2


if __name__ == "__main__":
    sys.exit(main())
