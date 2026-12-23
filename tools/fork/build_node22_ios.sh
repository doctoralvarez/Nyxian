#!/bin/bash
# Fork doctoralvarez/Nyxian — version 0.2.0
# Changelog:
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
WORK="${RUNNER_TEMP:-/tmp}/node22-ios"
OUT_DIR="${OUT_DIR:-$WORK/out}"
SRC="$WORK/src"
mkdir -p "$WORK" "$OUT_DIR"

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
PY

echo ">>> building Node.js for iOS arm64 (this is the long part)"
cd "$SRC"
start=$(date +%s)
set +e
./tools/ios_framework_prepare.sh arm64 > "$WORK/build.log" 2>&1 &
pid=$!
# a line every 2 minutes so the log shows it is alive
while kill -0 "$pid" 2>/dev/null; do
  sleep 120
  echo "  ... $(( ($(date +%s) - start) / 60 )) min · $(wc -l < "$WORK/build.log") log lines · $(tail -1 "$WORK/build.log" | cut -c1-160)"
done
wait "$pid"
status=$?
set -e
grep -E "error:" "$WORK/build.log" | head -40 || true
echo ">>> build finished with status $status after $(( ($(date +%s) - start) / 60 )) min"
if [ "$status" -ne 0 ]; then
  echo ">>> last lines of the build log:"
  tail -80 "$WORK/build.log"
  exit "$status"
fi

LIB="$SRC/out_ios_arm64/iphoneos-arm64/Release-iphoneos/NodeMobile.framework/NodeMobile"
[ -f "$LIB" ] || { echo "no NodeMobile built at $LIB"; find "$SRC/out_ios_arm64" -maxdepth 4 | head -40; exit 1; }
file "$LIB"

echo ">>> npm and corepack (Node v$NODE_VER for macOS)"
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
