#!/bin/bash
# Fork doctoralvarez/Nyxian — version 1.0.1
# Changelog:
#  - 1.0.1 (2026-12-26 14:58 America/Mazatlan): no -I of canvas' src folder: its own png.h hid libpng's (png_structp unknown).
#  - 1.0.0 (2026-12-26 14:48 America/Mazatlan): node-canvas 3.2.5's native module for iOS (arm64), over the iOS
#    pango/cairo/fontconfig/freetype/pixman/libpng/libjpeg built by ios-wheels/native.sh. Fonts go
#    through fontconfig (Nyxian's fonts.conf: the iPad's fonts + ~/fonts), so registerFont() is
#    patched to use fontconfig instead of CoreText (pango would not see CoreText's fonts). Kept on
#    nyxian-sdk's node-ios release as canvas-ios-arm64-<version>.node. First attempt: needs proper testing.
set -euo pipefail
CANVAS_VERSION="${CANVAS_VERSION:-3.2.5}"
NAPI_ADDON_VERSION="${NAPI_ADDON_VERSION:-8.3.1}"
NODE_VERSION="${NODE_VERSION:-22.9.0}"
HERE="$(cd "$(dirname "$0")/../../.." && pwd)"
ROOT=/tmp/nyxian-ios-native
W="${RUNNER_TEMP:-/tmp}/canvas-ios"
rm -rf "$W"; mkdir -p "$W"
log() { echo "[canvas] $*" >&2; }

bash "$HERE/tools/fork/ios-wheels/native.sh" ensure pango libjpeg

curl -fsSL "https://github.com/Automattic/node-canvas/archive/refs/tags/v$CANVAS_VERSION.tar.gz" | tar -xz -C "$W"
curl -fsSL "https://github.com/nodejs/node-addon-api/archive/refs/tags/v$NAPI_ADDON_VERSION.tar.gz" | tar -xz -C "$W"
GH_TOKEN="${SDK_TOKEN:-${GH_TOKEN:-}}" gh release download node-ios -R doctoralvarez/nyxian-sdk -p "node-headers-$NODE_VERSION.tar.gz" -O "$W/headers.tgz" --clobber
mkdir -p "$W/node" && tar -xzf "$W/headers.tgz" -C "$W/node" --strip-components=1
TOP="$W/node-canvas-$CANVAS_VERSION"
NAA="$W/node-addon-api-$NAPI_ADDON_VERSION"
# fonts through fontconfig, as on Linux (see the changelog)
/usr/bin/sed -i '' 's/#ifdef __APPLE__/#if defined(__APPLE__) \&\& !defined(CANVAS_FONTCONFIG)/' "$TOP/src/register_font.cc"
/usr/bin/sed -i '' 's/  #ifdef __APPLE__/  #if defined(__APPLE__) \&\& !defined(CANVAS_FONTCONFIG)/' "$TOP/src/register_font.cc"
grep -c "CANVAS_FONTCONFIG" "$TOP/src/register_font.cc" >&2

export PKG_CONFIG_LIBDIR="$(ls -d "$ROOT"/*/lib/pkgconfig | paste -sd: -)" PKG_CONFIG_PATH=""
MODS="pangocairo pangoft2 cairo pixman-1 libpng freetype2 fontconfig libjpeg"
CFLAGS_LIBS="$(pkg-config --cflags $MODS)"
LIBS="$(pkg-config --libs --static $MODS)"
log "pango $(pkg-config --modversion pangocairo), cairo $(pkg-config --modversion cairo): $LIBS"

CXX="$(xcrun --sdk iphoneos -f clang++)"
SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
cc_launch=""; command -v ccache >/dev/null 2>&1 && cc_launch=ccache
FLAGS="-arch arm64 -isysroot $SDK -miphoneos-version-min=16.0 -O2 -fPIC -std=c++17 -fvisibility=hidden"
DEFS="-DNAPI_DISABLE_CPP_EXCEPTIONS -DNODE_ADDON_API_ENABLE_MAYBE -DHAVE_JPEG -DCANVAS_FONTCONFIG -DNODE_GYP_MODULE_NAME=canvas"
mkdir -p "$W/obj"
for f in bmp/BMPParser Canvas CanvasGradient CanvasPattern CanvasRenderingContext2d closure color Image ImageData init register_font FontParser; do
  log "CC $f.cc"
  # shellcheck disable=SC2086
  $cc_launch "$CXX" $FLAGS $DEFS -I"$W/node/include/node" -I"$NAA" $CFLAGS_LIBS -c "$TOP/src/$f.cc" -o "$W/obj/$(basename "$f").o"
done
OUT="$W/canvas-ios-arm64-$CANVAS_VERSION.node"
# shellcheck disable=SC2086
"$CXX" $FLAGS -bundle -undefined dynamic_lookup "$W"/obj/*.o $LIBS \
  -L"$ROOT/glib/lib" -lintl -liconv -lresolv -lz \
  -framework CoreFoundation -framework Foundation -framework CoreText -framework CoreGraphics -o "$OUT"
log "built $(basename "$OUT") ($(du -h "$OUT" | cut -f1))"
left="$(nm -u "$OUT" | grep -E '^_(cairo_|pango_|Fc|FT_|png_|jpeg_|pixman_|hb_|g_|fribidi_)' || true)"
if [ -n "$left" ]; then log "unresolved library symbols left:"; echo "$left" | head -20; exit 1; fi
if [ -n "${SDK_TOKEN:-}" ]; then
  GH_TOKEN="$SDK_TOKEN" gh release upload node-ios "$OUT" -R doctoralvarez/nyxian-sdk --clobber && log "published on nyxian-sdk node-ios"
fi
