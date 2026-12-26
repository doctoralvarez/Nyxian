#!/bin/bash
# Fork doctoralvarez/Nyxian — version 1.0.0
# Changelog:
#  - 1.0.0 (2026-12-26 14:34 America/Mazatlan): sharp's native module for iOS (arm64): sharp's C++ sources (GitHub
#    tag) compiled against the iOS libvips built by ios-wheels/native.sh (static, with glib, jpeg,
#    png, webp, tiff, lcms) and Node's headers; linked as one .node (-undefined dynamic_lookup:
#    Node gives napi_*). Kept on nyxian-sdk's node-ios release as sharp-ios-arm64-<version>.node;
#    build.yml puts it where sharp looks first (sharp/src/build/Release). ccache when present.
#    First attempt: needs proper testing.
set -euo pipefail
SHARP_VERSION="${SHARP_VERSION:-0.35.6}"
NAPI_ADDON_VERSION="${NAPI_ADDON_VERSION:-8.3.1}"
NODE_VERSION="${NODE_VERSION:-22.9.0}"
HERE="$(cd "$(dirname "$0")/../../.." && pwd)"
ROOT=/tmp/nyxian-ios-native
W="${RUNNER_TEMP:-/tmp}/sharp-ios"
rm -rf "$W"; mkdir -p "$W"
log() { echo "[sharp] $*" >&2; }

bash "$HERE/tools/fork/ios-wheels/native.sh" ensure libvips

curl -fsSL "https://github.com/lovell/sharp/archive/refs/tags/v$SHARP_VERSION.tar.gz" | tar -xz -C "$W"
curl -fsSL "https://github.com/nodejs/node-addon-api/archive/refs/tags/v$NAPI_ADDON_VERSION.tar.gz" | tar -xz -C "$W"
GH_TOKEN="${SDK_TOKEN:-${GH_TOKEN:-}}" gh release download node-ios -R doctoralvarez/nyxian-sdk -p "node-headers-$NODE_VERSION.tar.gz" -O "$W/headers.tgz" --clobber
mkdir -p "$W/node" && tar -xzf "$W/headers.tgz" -C "$W/node" --strip-components=1
SRC="$W/sharp-$SHARP_VERSION/src"
NAA="$W/node-addon-api-$NAPI_ADDON_VERSION"

export PKG_CONFIG_LIBDIR="$(ls -d "$ROOT"/*/lib/pkgconfig | paste -sd: -)" PKG_CONFIG_PATH=""
CFLAGS_VIPS="$(pkg-config --cflags vips-cpp)"
LIBS_VIPS="$(pkg-config --libs --static vips-cpp)"
log "vips-cpp $(pkg-config --modversion vips-cpp): $LIBS_VIPS"

CXX="$(xcrun --sdk iphoneos -f clang++)"
SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
cc_launch=""; command -v ccache >/dev/null 2>&1 && cc_launch=ccache
FLAGS="-arch arm64 -isysroot $SDK -miphoneos-version-min=16.0 -O2 -fPIC -std=c++17 -fexceptions -fvisibility=hidden"
DEFS="-DG_DISABLE_ASSERT -DG_DISABLE_CAST_CHECKS -DG_DISABLE_CHECKS -DNAPI_VERSION=9 -DNODE_ADDON_API_DISABLE_DEPRECATED -DNODE_API_SWALLOW_UNTHROWABLE_EXCEPTIONS -DSHARP_USE_GLOBAL_LIBVIPS -DNODE_GYP_MODULE_NAME=sharp"
mkdir -p "$W/obj"
for f in common metadata stats operations pipeline utilities sharp; do
  log "CC $f.cc"
  # shellcheck disable=SC2086
  $cc_launch "$CXX" $FLAGS $DEFS -I"$W/node/include/node" -I"$NAA" $CFLAGS_VIPS -c "$SRC/$f.cc" -o "$W/obj/$f.o"
done
OUT="$W/sharp-ios-arm64-$SHARP_VERSION.node"
# shellcheck disable=SC2086
"$CXX" $FLAGS -bundle -undefined dynamic_lookup "$W"/obj/*.o $LIBS_VIPS \
  -L"$ROOT/libwebp/lib" -lsharpyuv -liconv -lresolv -lz \
  -framework CoreFoundation -framework Foundation -o "$OUT"
log "built $(basename "$OUT") ($(du -h "$OUT" | cut -f1))"
left="$(nm -u "$OUT" | grep -E '^_(vips_|g_|jpeg_|png_|WebP|TIFF|cms|FT_|cairo_)' || true)"
if [ -n "$left" ]; then log "unresolved library symbols left:"; echo "$left" | head -20; exit 1; fi
if [ -n "${SDK_TOKEN:-}" ]; then
  GH_TOKEN="$SDK_TOKEN" gh release upload node-ios "$OUT" -R doctoralvarez/nyxian-sdk --clobber && log "published on nyxian-sdk node-ios"
fi
