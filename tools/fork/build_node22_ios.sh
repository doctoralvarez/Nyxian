#!/bin/bash
# Fork doctoralvarez/Nyxian — version 0.9.0
# Changelog:
#  - 0.9.0 (2026-12-26 23:43 America/Mazatlan): NODE22_WORK (set by node22-ios.yml on your Mac): sources, ICU
#    download, build folder and the Node download are kept in one folder shared by all your Mac's runners,
#    so make redoes only what changed (and ccache covers the rest). A lock stops two runners from using it
#    at once: the second one builds in its temp folder (ccache still helps). The build log stays in
#    RUNNER_TEMP/node22-ios. Needs proper testing.
#  - 0.8.1 (2026-12-26 17:43 America/Mazatlan): full ICU (every language: --with-intl=full-icu; configure downloads
#    ICU's full source) instead of English and Spanish only. About 25-30 MB more.
#  - 0.8.0 (2026-12-26 17:42 America/Mazatlan): ICU with English and Spanish (small-icu, --with-icu-locales=en,es):
#    Unicode regular expressions (\p{Lu}: prettier), Intl in Spanish (dates, numbers, collation with
#    the ñ and accents), toLocaleUpperCase/normalize. Before: --with-intl=none. Needs proper testing.
#  - 0.7.0 (2026-12-24 05:16 America/Mazatlan): Node 22 compiled (96 min) and
#    NodeMobile linked, but the node_start check failed: grep -q stopped
#    reading nm's output and, with pipefail, the broken pipe counted as
#    "not found". nm now writes to a file first. Needs proper testing.
#  - 0.6.0 (2026-12-24 01:43 America/Mazatlan): on GitHub's Intel Mac the
#    host tools came out arm64 ("Bad CPU type" running node_js2c; gyp merges
#    ARCHS of host and target). Intel Macs now stop at once with a clear
#    message: Apple silicon Macs only. Needs proper testing.
#  - 0.5.0 (2026-12-24 00:59 America/Mazatlan): built without debug info
#    (GCC_GENERATE_DEBUGGING_SYMBOLS NO in Release): V8's libraries reached
#    8 GB and filled the Xcode 27 Mac's disk. Smaller objects also fit ccache.
#  - 0.4.0 (2026-12-23 23:08 America/Mazatlan): Node 22 compiled whole (144
#    min) and the NodeMobile link failed: 3 duplicate symbols of
#    SetupIsolateDelegate (libv8_init vs libv8_snapshot). libv8_init and
#    libv8_initializers (mksnapshot only) left out; libnode force-loaded and
#    the rest linked normally instead of -all_load. Needs proper testing.
#  - 0.3.0 (2026-12-23 19:46 America/Mazatlan): Node 22 compiled whole on
#    GitHub's Mac (98 min) and only nodejs-mobile's last step failed: its Xcode
#    project and copy list name Node 18's libraries (libbase64.a is gone in
#    Node 22). Now configure + make run here (no "make clean": with ccache and
#    a kept tree only what changed is rebuilt) and NodeMobile is linked here
#    from every library Node 22 makes, with node_start (NodeMobile.cpp).
#  - 0.2.0 (2026-12-23 16:07 America/Mazatlan): host tools (node_js2c and its
#    libraries) built for macOS, not iOS: common.gypi gets a _toolset=="host"
#    override like V8's toolchain.gypi (an iOS node_js2c was killed on the Mac,
#    Error 137 making node_javascript.cc).
#  - 0.1.0 (2026-12-23 15:20 America/Mazatlan): option B, step 1. Builds
#    Node.js 22 for iOS (arm64 devices) from nodejs-mobile's update22-9-0
#    branch (its port of Node 22.9.0, never released) WITHOUT JIT for now,
#    and packs it like Node 18 (build_node_runtime.sh): lib/NodeMobile, npm
#    and corepack of the same version for macOS, and the `node` launcher.
#    Output: node22-ios.zip in OUT_DIR. Needs proper testing on the device.
# usage: build_node22_ios.sh [BRANCH] [NODE_VERSION]
set -euo pipefail

BRANCH="${1:-update22-9-0}"
NODE_VER="${2:-22.9.0}"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
TEMP_WORK="${RUNNER_TEMP:-/tmp}/node22-ios"
WORK="$TEMP_WORK"
# 0.9.0: kept folder on your Mac (one runner at a time; a lock with the owner's pid)
if [ -n "${NODE22_WORK:-}" ]; then
  mkdir -p "$(dirname "$NODE22_WORK")"
  LOCK="$NODE22_WORK.lock"
  if mkdir "$LOCK" 2>/dev/null || { ! kill -0 "$(cat "$LOCK/pid" 2>/dev/null || echo 0)" 2>/dev/null && rm -rf "$LOCK" && mkdir "$LOCK" 2>/dev/null; }; then
    echo $$ > "$LOCK/pid"
    trap 'rm -rf "$LOCK"' EXIT
    WORK="$NODE22_WORK"
    echo ">>> kept build folder (shared by your Mac's runners): $WORK"
  else
    echo ">>> the kept build folder is in use by another runner: building in $TEMP_WORK (ccache still helps)"
  fi
fi
OUT_DIR="${OUT_DIR:-$WORK/out}"
SRC="$WORK/src"
LOG="$TEMP_WORK/build.log"
mkdir -p "$WORK" "$OUT_DIR" "$TEMP_WORK"

if [ "$(uname -m)" != "arm64" ]; then
  echo "!! this Mac is $(uname -m): Node 22 for iOS builds only on Apple silicon Macs (arm64)"
  exit 3
fi
echo ">>> free disk: $(df -h "$WORK" | tail -1)"
echo ">>> Xcode: $(xcodebuild -version | head -1) · iOS SDK $(xcrun --sdk iphoneos --show-sdk-version)"

echo ">>> nodejs-mobile, branch $BRANCH"
if [ -d "$SRC/.git" ] && [ "$(git -C "$SRC" rev-parse --abbrev-ref HEAD 2>/dev/null)" = "$BRANCH" ]; then
  git -C "$SRC" fetch -q --depth 1 origin "$BRANCH" && git -C "$SRC" reset -q --hard FETCH_HEAD
else
  rm -rf "$SRC"
  git clone -q --depth 1 --branch "$BRANCH" https://github.com/nodejs-mobile/nodejs-mobile "$SRC"
fi
grep -E "define NODE_(MAJOR|MINOR|PATCH)_VERSION" "$SRC/src/node_version.h"

echo ">>> Python for gyp (3.11 to 3.13, with setuptools)"
PY=""
for p in python3.12 python3.13 python3.11; do
  if command -v "$p" >/dev/null; then PY="$(command -v "$p")"; break; fi
done
if [ -z "$PY" ]; then
  brew install python@3.12
  PY="$(brew --prefix python@3.12)/bin/python3.12"
fi
"$PY" -m venv "$WORK/venv"
# shellcheck disable=SC1091
source "$WORK/venv/bin/activate"
python -m pip install --quiet setuptools
python --version

echo ">>> patch: Mac host tools built for macOS"
python - "$SRC/common.gypi" <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
if "fork doctoralvarez/Nyxian: tools built to run on the Mac" not in s:
    i = s.index("'IPHONEOS_DEPLOYMENT_TARGET': '14.0',     # -miphoneos-version-min=14.0")
    tc = "        'target_conditions': [\n"
    j = s.index(tc, i)
    s = s[:j] + tc + """          # fork doctoralvarez/Nyxian: tools built to run on the Mac (node_js2c and its
          # libraries) are Mac programs, not iOS ones (an iOS node_js2c was killed: Error 137)
          ['_toolset=="host"', {
            'xcode_settings': {
              'SDKROOT': 'macosx',
              'IPHONEOS_DEPLOYMENT_TARGET': '',
              'MACOSX_DEPLOYMENT_TARGET': '11.0',
            },
          }],
""" + s[j + len(tc):]
    open(p, "w").write(s)
if "fork doctoralvarez/Nyxian: no debug info" not in s:
    k = s.index("'GCC_OPTIMIZATION_LEVEL': '3', # stop gyp from defaulting to -Os")
    s = s[:k] + "'GCC_GENERATE_DEBUGGING_SYMBOLS': 'NO',  # fork doctoralvarez/Nyxian: no debug info (V8 libraries of 8 GB filled the disk)\n          " + s[k:]
    open(p, "w").write(s)
PY

echo ">>> building Node.js for iOS arm64 (this is the long part)"
cd "$SRC"
start=$(date +%s)
set +e
( GYP_DEFINES="target_arch=arm64 host_os=mac target_os=ios" ./configure \
    --dest-os=ios --dest-cpu=arm64 --with-intl=full-icu --download=icu --cross-compiling --enable-static \
    --openssl-no-asm --v8-options=--jitless --without-node-code-cache --without-node-snapshot \
  && GYP_DEFINES="target_arch=arm64 host_os=mac target_os=ios" make -j"$(getconf _NPROCESSORS_ONLN)" ) > "$LOG" 2>&1 &
pid=$!
# a line every 2 minutes so the log shows it is alive
while kill -0 "$pid" 2>/dev/null; do
  sleep 120
  echo "  ... $(( ($(date +%s) - start) / 60 )) min · $(wc -l < "$LOG") log lines · $(tail -1 "$LOG" | cut -c1-160)"
done
wait "$pid"
status=$?
set -e
grep -E "error:" "$LOG" | head -40 || true
echo ">>> build finished with status $status after $(( ($(date +%s) - start) / 60 )) min"
if [ "$status" -ne 0 ]; then
  echo ">>> last lines of the build log:"
  tail -80 "$LOG"
  exit "$status"
fi

echo ">>> NodeMobile (our own link)"
WORK_NM="$WORK/nodemobile"
# --- NodeMobile: our own link (nodejs-mobile's Xcode project lists Node 18's libraries; Node 22 has others) ---
SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
# libv8_init / libv8_initializers are only for mksnapshot (they duplicate
# SetupIsolateDelegate of libv8_snapshot); libnode is force-loaded whole and the
# rest only for what it uses, so pieces left over never clash
LIBS=$(ls out/Release/*.a | grep -vE '/lib(gtest|gtest_main|benchmark|v8_init|v8_initializers|node)\.a$|/libgtest[^/]*\.a$')
echo "   libraries: $(echo $LIBS | wc -w | tr -d ' ')"
mkdir -p "$WORK_NM/NodeMobile.framework"
xcrun -sdk iphoneos clang++ -c -x objective-c++ tools/ios-framework/NodeMobile/NodeMobile.cpp \
  -arch arm64 -isysroot "$SDK" -miphoneos-version-min=14.0 -std=gnu++20 -O2 -o "$WORK_NM/NodeMobile.o"
set +e
xcrun -sdk iphoneos clang++ -dynamiclib -arch arm64 -isysroot "$SDK" -miphoneos-version-min=14.0 \
  -install_name @rpath/NodeMobile.framework/NodeMobile \
  -o "$WORK_NM/NodeMobile.framework/NodeMobile" "$WORK_NM/NodeMobile.o" \
  -Wl,-force_load,out/Release/libnode.a $LIBS -framework Foundation -framework CoreFoundation -lc++ > "$WORK_NM/link.log" 2>&1
link_status=$?
set -e
grep -vE "warning: -no_pie|ld: warning: object file .* was built for newer" "$WORK_NM/link.log" | tail -40
[ "$link_status" -eq 0 ] || { echo "!! link of NodeMobile failed ($link_status)"; exit "$link_status"; }
LIB="$WORK_NM/NodeMobile.framework/NodeMobile"
nm -gU "$LIB" > "$WORK_NM/symbols.txt"   # to a file: grep -q stopping early broke nm's pipe (pipefail)
grep -q " _node_start$" "$WORK_NM/symbols.txt" || { echo "!! node_start is not in NodeMobile"; exit 1; }
echo "   NodeMobile: $(wc -l < "$WORK_NM/symbols.txt" | tr -d ' ') exported symbols, node_start OK"
file "$LIB"

echo ">>> npm and corepack (Node v$NODE_VER for macOS)"
# 0.9.0: reuse the kept download
[ -s "$WORK/node.tar.gz" ] && tar -tzf "$WORK/node.tar.gz" >/dev/null 2>&1 || \
curl -fsSL --retry 8 --retry-delay 15 --retry-all-errors -o "$WORK/node.tar.gz" \
  "https://nodejs.org/dist/v${NODE_VER}/node-v${NODE_VER}-darwin-arm64.tar.gz"
rm -rf "$WORK/node-v${NODE_VER}-darwin-arm64"
tar -xzf "$WORK/node.tar.gz" -C "$WORK"
DIST="$WORK/node-v${NODE_VER}-darwin-arm64"

HOME_DIR="$WORK/pack/node"
rm -rf "$WORK/pack"
mkdir -p "$HOME_DIR/bin" "$HOME_DIR/lib"
cp "$LIB" "$HOME_DIR/lib/NodeMobile"
install_name_tool -id "@loader_path/NodeMobile" "$HOME_DIR/lib/NodeMobile" 2>/dev/null || true
codesign --remove-signature "$HOME_DIR/lib/NodeMobile" 2>/dev/null || true
cp -R "$DIST/lib/node_modules" "$HOME_DIR/lib/node_modules"
rm -rf "$HOME_DIR"/lib/node_modules/npm/{docs,man,changelogs} 2>/dev/null || true
cp "$DIST/LICENSE" "$HOME_DIR/LICENSE"

echo ">>> node launcher"
xcrun -sdk iphoneos clang -arch arm64 -miphoneos-version-min=16.0 -O2 \
  -o "$HOME_DIR/bin/node" "$ROOT/tools/fork/node_launcher.c"

echo "$NODE_VER" > "$HOME_DIR/VERSION"
"$DIST/bin/node" "$DIST/lib/node_modules/npm/bin/npm-cli.js" --version > "$HOME_DIR/NPM_VERSION" 2>/dev/null || true
echo "  node $NODE_VER · npm $(cat "$HOME_DIR/NPM_VERSION" 2>/dev/null)"

rm -f "$OUT_DIR/node22-ios.zip"
(cd "$WORK/pack" && zip -qry "$OUT_DIR/node22-ios.zip" node)
ls -la "$OUT_DIR/node22-ios.zip"
