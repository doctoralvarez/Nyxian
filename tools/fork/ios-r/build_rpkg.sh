#!/bin/bash
# Fork doctoralvarez/Nyxian — version 0.12.0
# Changelog:
#  - 0.12.0 (2026-12-24 16:04 America/Mazatlan): ps's C code is macOS's own
#    (mach_vm, IOKit, CoreServices), too much of it missing on iOS even with
#    the macOS headers. On iOS ps is now its R code only: same functions, no C,
#    .onLoad does nothing, and a call that needs the system says it is not
#    available on iOS. processx, callr, pkgbuild and rstan load with it (iOS
#    runs no other processes anyway). Needs proper testing.
#  - 0.11.1 (2026-12-24 15:56 America/Mazatlan): rstan: Boost odeint names
#    members system, which nyxian_ios.h's system() macro rewrote (now off for
#    rstan/rstanarm). rstanarm: its configure loaded the iOS copies of its
#    dependencies (QuickJSR) on the Mac; it now installs into an empty folder,
#    so R loads the Mac copies, and is moved into the iOS library after.
#    StanHeaders' iOS library comes first when linking. ps also gets the macOS
#    SDK's frameworks' headers (IOKit). Needs proper testing.
#  - 0.11.0 (2026-12-24 15:49 America/Mazatlan): ps builds for iOS: processx
#    (and so callr, pkgbuild and rstan) imports it, so without ps rstan could not
#    even load on the iPad. iOS has libproc's functions but not its headers
#    (libproc.h, sys/proc_info.h, net/if_media.h): for ps only, the macOS SDK's
#    headers come after iOS's (-idirafter). Starting processes still does not
#    work on iOS; ps is there so the packages that import it load.
#  - 0.10.2 (2026-12-24 15:29 America/Mazatlan): rstan/rstanarm: TBB_LIB pointed
#    the Mac R at the iOS libtbb, so RcppParallel failed to load and its TBB
#    flags were lost ('tbb/tbb_stddef.h' not found). TBB_INC/TBB_LIB dropped;
#    iOS TBB headers first with -DTBB_INTERFACE_NEW (RcppParallel ships oneTBB).
#    ps and watcher stay out: they need libproc / FSEvents, which iOS lacks.
#  - 0.10.1 (2026-12-24 15:06 America/Mazatlan): "already built" saw only the
#    release's first 100 assets (gh release view): with 300+, cli, glue, Matrix…
#    were built and published again each run. The full list now comes page by
#    page from the API, once, and grows as packages are published.
#  - 0.10.0 (2026-12-24 13:27 America/Mazatlan): after the 24-Dec run (FAILED:
#    quadprog ps rstan watcher igraph rstanarm):
#    - Fortran: flang refused R's '-fvisibility=hidden' (F_VISIBILITY) in quadprog
#      and igraph's ARPACK: F_VISIBILITY/FC_VISIBILITY emptied for iOS.
#    - rstan/rstanarm: rstanarm's configure also loads RcppParallel; while they
#      install, the iOS copy of RcppParallel is moved aside (R loads the Mac one)
#      and TBB_INC/TBB_LIB point RcppParallel at the iOS libtbb.
#    - ps stays out (iOS has no net/if_media.h).
#  - 0.9.0 (2026-12-24 13:20 America/Mazatlan): rstan (and rstanarm) for iOS:
#    their Makevars ask RcppParallel::CxxFlags()/RcppParallelLibs() for TBB, but
#    R found the iOS copy of RcppParallel first and could not load it on the Mac
#    ("unable to load libtbb.dylib"), so 'tbb/tbb_stddef.h' was not found: TBB's
#    headers (Mac copy, the same) and the iOS libtbb are now given directly.
#    Plain CXX gets -std=gnu++17 as R's own CXX has (watcher's bundled fswatch
#    needs C++17: "std::unique_lock requires template arguments").
#    Needs proper testing.
#  - 0.8.0 (2026-12-24 12:11 America/Mazatlan): the Mac copies of the packages
#    are kept outside the runner's _temp (emptied at every job), in
#    ~/Library/Caches/nyxian-r-mac/<R version> (RPKGS_MAC_LIB to change it):
#    the next run finds the ~200 already installed and only adds what is new.
#    Locks left by a cancelled run are removed first. Needs proper testing.
#  - 0.7.0 (2026-12-24 12:07 America/Mazatlan): faster builds. The Mac copies
#    (needed to install for iOS) are compiled without debug info (-g dropped:
#    rstanarm's Stan models took minutes each with it) and through ccache; every
#    package compiles its files in parallel (MAKEFLAGS=-j<cores>), for the Mac
#    and for iOS (rstanarm compiled its stanExports files one by one).
#    Needs proper testing.
#  - 0.6.0 (2026-12-24 08:24 America/Mazatlan): compilers go through ccache
#    when it is installed (the workflow keeps its folder between runs), so a
#    package that failed half way, or one built again, reuses what compiled.
#    Needs proper testing.
#  - 0.5.0 (2026-11-19): packages built without a dependency iOS cannot
#    have yet (rpkg_patch.R: epiR without sf, which needs GDAL/GEOS/PROJ and
#    epiR uses only for maps): left out of the closure, installed for the
#    Mac from a patched source (that source also builds the iOS copy), then
#    checked on the Mac (epi.tests, epi.2by2, epi.kappa, epi.ccc, epi.conf).
#  - 0.4.1 (2026-11-19): pkg-config also sees native.sh's zlib.pc (the iOS
#    SDK's zlib), which freetype2 and libcurl require; it says which
#    libraries it finds before the packages build; harfbuzz is built again
#    if it carries its own freetype.
#  - 0.4.0 (2026-11-19): packages that link C libraries find them built for
#    iOS (native.sh: openssl, curl, libpng, libjpeg, libtiff, libwebp,
#    freetype, harfbuzz, fribidi) through pkg-config, before their configure
#    falls back to Homebrew's Mac libraries (openssl, curl, s2, systemfonts,
#    textshaping, ragg, gdtools); png gets a libpng-config for iOS and jpeg
#    JPEG_CFLAGS/JPEG_LIBS. V8 is said to be left out: its JavaScript engine
#    needs JIT, which iOS does not allow.
#  - 0.3.0 (2026-11-19): the Mac builds link CoreFoundation (R for the Mac
#    was built without it, and timechange/s2 need it: "_CFRelease not
#    found"), the iOS builds too; a package that cannot install for the Mac
#    (a missing system library: units needs udunits2, sf needs GDAL) no
#    longer stops the rest: it and the packages needing it are reported and
#    everything else is built.
#  - 0.2.2 (2026-11-19): fs builds its bundled libuv (USE_BUNDLED_LIBUV=1).
#  - 0.2.1 (2026-11-19): cross-compiling is said through a config.site
#    (CONFIG_SITE: cross_compiling=yes), every autoconf script reads it (the
#    configure check was cut short by pipefail); CMake builds inside packages
#    (fs's libuv, nloptr's NLopt) get an iOS toolchain file
#    (CMAKE_TOOLCHAIN_FILE) instead of building for the Mac.
#  - 0.2.0 (2026-11-19): packages with a configure script: autoconf ones are
#    told they cross-compile (--host/--build: they tried to run iOS test
#    programs: stringi, nloptr); pkg-config sees no Mac libraries (fs linked
#    Homebrew's libuv: now its bundled one); per-package settings (xml2:
#    the iOS SDK's libxml2 instead of downloading a Mac one; stringi: its
#    bundled ICU).
#  - 0.1.1 (2026-11-19): the iOS copy starts from the Mac install and only
#    its compiled code is rebuilt for iOS (--libs-only): Matrix runs its own
#    C code while installing, which the iOS build cannot do on the Mac.
#  - 0.1.0 (2026-11-19): R packages (CRAN) for R for iOS. Each package and
#    its dependencies is installed twice: for the Mac (so R for the Mac can
#    load the dependencies while installing) and for iOS, with R for the Mac
#    running R CMD INSTALL but compiling with the iOS toolchain (a Makevars
#    file: Apple's clang for iOS, Flang for iOS, R for iOS's BLAS/LAPACK,
#    nyxian_ios.h first). The iOS copies are checked to be iOS Mach-O and
#    published on the ios-r-packages release as <name>-ios-arm64.tar.gz.
#
# Usage: build_rpkg.sh <package>...   (CRAN names; REBUILD=true builds again)
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
NATIVE="$HERE/../ios-wheels/native.sh"
REPO="${GITHUB_REPOSITORY:-doctoralvarez/Nyxian}"
RVER="${R_IOS_VERSION:-4.6.2}"
T="${RUNNER_TEMP:-/tmp}/r-pkgs"
HOST=/tmp/nyxian-host-R
ROOT=/tmp/nyxian-ios-native
RELEASE=ios-r-packages
CRAN="https://cloud.r-project.org"
JOBS=$(sysctl -n hw.ncpu)
mkdir -p "$T"
log() { echo "[r-pkgs] $*" >&2; }
[ $# -gt 0 ] || { echo "usage: build_rpkg.sh <package>..." >&2; exit 2; }

# ---------- R for the Mac and R for iOS (from the ios-r release) ----------
if [ ! -x "$HOST/bin/R" ]; then
  gh release download ios-r -R "$REPO" -p "host-R-$RVER-macos-arm64.tar.gz" -D "$T" --clobber
  tar -xzf "$T/host-R-$RVER-macos-arm64.tar.gz" -C /tmp
fi
IOS_RH="$T/R"
if [ ! -d "$IOS_RH/lib" ]; then
  gh release download ios-r -R "$REPO" -p "r-ios-$RVER-arm64.tar.gz" -D "$T" --clobber
  tar -xzf "$T/r-ios-$RVER-arm64.tar.gz" -C "$T"
fi
# the Mac build of packages with Fortran (R for the Mac was built with Homebrew's gfortran)
brew list gcc >/dev/null 2>&1 || brew install gcc

# ---------- the iOS toolchain as a Makevars file ----------
IOS_NATIVE_FORTRAN=1 bash "$NATIVE" ensure flang-rt >/dev/null
FC_WRAP=$(bash "$NATIVE" fc)
# C libraries some packages link, built for iOS (from the ios-native release, or built now)
R_NATIVE="openssl curl libpng libjpeg libtiff libwebp freetype harfbuzz fribidi"
for l in $R_NATIVE; do
  bash "$NATIVE" ensure "$l" >/dev/null || log "$l: did not build for iOS (packages that need it will fail)"
done
# harfbuzz built before native.sh 1.4.1 carried its own freetype (pkg-config did not find ours): again
if [ -f "$ROOT/harfbuzz/lib/libfreetype.a" ]; then
  IOS_NATIVE_REBUILD=1 bash "$NATIVE" ensure harfbuzz >/dev/null || log "harfbuzz: did not build for iOS"
fi
PCDIRS=""
for l in $R_NATIVE sdk-zlib; do [ -d "$ROOT/$l/lib/pkgconfig" ] && PCDIRS="${PCDIRS:+$PCDIRS:}$ROOT/$l/lib/pkgconfig"; done
log "C libraries for iOS: $(ls "$ROOT" | tr '\n' ' ')"
for m in openssl libcurl libpng libjpeg libtiff-4 libwebp freetype2 harfbuzz fribidi; do
  log "pkg-config $m: $(PKG_CONFIG_LIBDIR="$PCDIRS" PKG_CONFIG_PATH="" pkg-config --static --libs "$m" 2>&1 | head -2 | tr '\n' ' ')"
done
SDK=$(xcrun --sdk iphoneos --show-sdk-path)
CC_BIN=$(xcrun --sdk iphoneos -f clang)
CXX_BIN=$(xcrun --sdk iphoneos -f clang++)
# ccache in front of the iOS compilers when present (not for linking)
CCW=""
command -v ccache >/dev/null 2>&1 && CCW="$(command -v ccache) "
log "ccache: ${CCW:-not installed}"
IOS="-arch arm64 -isysroot $SDK -mios-version-min=13.0"
RT=$(ls "$ROOT"/flang-rt/lib/libflang_rt*.a | tr '\n' ' ')
# on the device: <site-packages>/nyxian_r_library/<pkg>/libs/<pkg>.so, R in <site-packages>/nyxian_r/R
RPATH="-Wl,-rpath,@loader_path/../../../nyxian_r/R/lib"
MV="$T/Makevars-ios"
cat > "$MV" <<EOF
CC = $CCW$CC_BIN $IOS
CXX = $CCW$CXX_BIN $IOS -std=gnu++17
CXX11 = $CCW$CXX_BIN $IOS
CXX14 = $CCW$CXX_BIN $IOS
CXX17 = $CCW$CXX_BIN $IOS
CXX20 = $CCW$CXX_BIN $IOS
CXX23 = $CCW$CXX_BIN $IOS
OBJC = $CCW$CC_BIN $IOS
OBJCXX = $CCW$CXX_BIN $IOS
FC = $FC_WRAP
F77 = $FC_WRAP
CFLAGS = -O2 -fPIC -include $HERE/nyxian_ios.h
CXXFLAGS = -O2 -fPIC -include $HERE/nyxian_ios.h
CXX11FLAGS = -O2 -fPIC -include $HERE/nyxian_ios.h
CXX14FLAGS = -O2 -fPIC -include $HERE/nyxian_ios.h
CXX17FLAGS = -O2 -fPIC -include $HERE/nyxian_ios.h
CXX20FLAGS = -O2 -fPIC -include $HERE/nyxian_ios.h
CXX23FLAGS = -O2 -fPIC -include $HERE/nyxian_ios.h
OBJCFLAGS = -O2 -fPIC
FFLAGS = -O2 -fPIC
FCFLAGS = -O2 -fPIC
# flang does not take -fvisibility=hidden (R's gfortran setting)
F_VISIBILITY =
FC_VISIBILITY =
CPPFLAGS =
LDFLAGS = $RPATH -framework CoreFoundation
SHLIB_LD = $CC_BIN $IOS
SHLIB_CXXLD = $CXX_BIN $IOS
SHLIB_CXX11LD = $CXX_BIN $IOS
SHLIB_CXX14LD = $CXX_BIN $IOS
SHLIB_CXX17LD = $CXX_BIN $IOS
SHLIB_CXX20LD = $CXX_BIN $IOS
SHLIB_CXX23LD = $CXX_BIN $IOS
SHLIB_FCLD = $CC_BIN $IOS
BLAS_LIBS = -L$IOS_RH/lib -lRblas
LAPACK_LIBS = -L$IOS_RH/lib -lRlapack
FLIBS = $RT -lc++
LIBINTL =
JPEG_CFLAGS = -I$ROOT/libjpeg/include
JPEG_LIBS = -L$ROOT/libjpeg/lib
EOF

# ---------- dependencies, for the Mac ----------
# the Mac copies live outside the runner's _temp (emptied at every job): kept per R version
HOST_RVER=$("$HOST/bin/Rscript" --vanilla -e 'cat(R.version$major, R.version$minor, sep = ".")' 2>/dev/null || echo unknown)
HOSTLIB="${RPKGS_MAC_LIB:-$HOME/Library/Caches/nyxian-r-mac/$HOST_RVER}"; IOSLIB="$T/lib-ios"; SRC="$T/src"
mkdir -p "$HOSTLIB" && rm -rf "$HOSTLIB"/00LOCK-* 2>/dev/null || true
log "Mac copies in $HOSTLIB ($(ls "$HOSTLIB" 2>/dev/null | wc -l | tr -d ' ') already there)"
mkdir -p "$HOSTLIB" "$IOSLIB" "$SRC"
PKGS_R=$(printf '"%s",' "$@"); PKGS_R="c(${PKGS_R%,})"
log "for the Mac: $* and their dependencies"
# packages expect R for the Mac to bring CoreFoundation (the official one links it)
printf 'LDFLAGS += -framework CoreFoundation\n' > "$T/Makevars-mac"
# the Mac copies only serve the iOS install: no debug info (much faster), through ccache when there
cat >> "$T/Makevars-mac" <<EOF
CFLAGS = -O2
CXXFLAGS = -O2
CXX11FLAGS = -O2
CXX14FLAGS = -O2
CXX17FLAGS = -O2
CXX20FLAGS = -O2
FFLAGS = -O2
FCFLAGS = -O2
EOF
if [ -n "$CCW" ]; then
  for v in CC CXX CXX11 CXX14 CXX17 CXX20; do printf '%s := %s$(%s)\n' "$v" "$CCW" "$v" >> "$T/Makevars-mac"; done
fi
MAKEFLAGS="-j$JOBS" R_MAKEVARS_USER="$T/Makevars-mac" "$HOST/bin/Rscript" --vanilla -e "
  options(repos = c(CRAN = '$CRAN'))
  pkgs <- $PKGS_R
  db <- available.packages()
  # packages built without a dependency iOS cannot have yet (epiR without sf)
  source('$HERE/rpkg_patch.R')
  db <- nyx_strip_db(db)
  miss <- setdiff(pkgs, rownames(db)); if (length(miss)) stop('not on CRAN: ', paste(miss, collapse = ', '))
  deps <- unique(c(pkgs, unlist(tools::package_dependencies(pkgs, db = db, which = c('Depends', 'Imports', 'LinkingTo'), recursive = TRUE))))
  base <- rownames(installed.packages(lib.loc = .Library, priority = 'base'))
  deps <- setdiff(deps, base)
  writeLines(deps, '$T/closure.txt')
  todo <- setdiff(deps, rownames(installed.packages(lib.loc = '$HOSTLIB')))
  patched <- intersect(todo, names(nyx_drop))
  rest <- setdiff(todo, patched)
  if (length(rest)) install.packages(rest, lib = '$HOSTLIB', Ncpus = $JOBS, quiet = TRUE)
  for (p in patched) tryCatch(nyx_install_patched(p, '$HOSTLIB', '$T/patched'),
                              error = function(e) message(p, ' (patched): ', conditionMessage(e)))
  # and they work on the Mac without it
  for (p in intersect(deps, names(nyx_drop))) if (p %in% rownames(installed.packages(lib.loc = '$HOSTLIB')))
    tryCatch(nyx_smoke(p, '$HOSTLIB'), error = function(e) { message(conditionMessage(e)); remove.packages(p, lib = '$HOSTLIB') })
  ok <- deps %in% rownames(installed.packages(lib.loc = '$HOSTLIB'))
  # what could not install for the Mac (a system library it needs is missing), and every
  # package that needs one of those: left out, the rest goes on
  bad <- deps[!ok]
  if (length(bad)) {
    rdeps <- tools::package_dependencies(deps, db = db, which = c('Depends', 'Imports', 'LinkingTo'), recursive = TRUE)
    blocked <- deps[vapply(deps, function(p) p %in% bad || any(rdeps[[p]] %in% bad), NA)]
    message('could not install for the Mac: ', paste(bad, collapse = ', '))
    message('left out (they need those): ', paste(setdiff(blocked, bad), collapse = ', '))
    writeLines(blocked, '$T/blocked.txt')
    deps <- setdiff(deps, blocked)
  }
  # install order for iOS: dependencies first
  order <- character()
  visit <- function(p) { if (p %in% order) return(invisible())
    for (d in intersect(tools::package_dependencies(p, db = db, which = c('Depends', 'Imports', 'LinkingTo'))[[1]], deps)) visit(d)
    order <<- c(order, p) }
  for (p in deps) visit(p)
  writeLines(order, '$T/order.txt')
  download.packages(order, destdir = '$SRC', quiet = TRUE)
  # the iOS build takes the patched source
  for (p in intersect(order, names(nyx_drop))) if (dir.exists(file.path('$T/patched', p))) nyx_repack(p, '$T/patched', '$SRC')
"
log "closure: $(tr '\n' ' ' < "$T/order.txt")"

# ---------- for iOS ----------
# every asset of the release, page by page (gh release view shows only the first 100)
ASSETS_TXT="$T/release-assets.txt"
release_assets() {
  local id; id=$(gh api "repos/$REPO/releases/tags/$RELEASE" -q .id 2>/dev/null) || return 0
  gh api --paginate "repos/$REPO/releases/$id/assets?per_page=100" -q '.[].name' > "$ASSETS_TXT" 2>/dev/null || true
}
published() { [ -f "$ASSETS_TXT" ] || release_assets; grep -qx "$1-ios-arm64.tar.gz" "$ASSETS_TXT" 2>/dev/null; }
gh release view "$RELEASE" -R "$REPO" >/dev/null 2>&1 || gh release create "$RELEASE" -R "$REPO" --prerelease \
  --title "R packages for iOS" --notes "CRAN packages built for R for iOS (Nyxian): <name>-ios-arm64.tar.gz, unpacked into R's library by install.packages() in Nyxian." >/dev/null
# what a package's own configure needs to build for iOS
mkdir -p "$T/pkgconfig-none" "$T/bin"
# png's Makevars asks libpng-config (Homebrew's is the Mac one): this one answers for iOS
cat > "$T/bin/libpng-config" <<EOF
#!/bin/sh
export PKG_CONFIG_LIBDIR="$PCDIRS" PKG_CONFIG_PATH=""
case "\$*" in
  *--cflags*|*--I_opts*) exec pkg-config --cflags libpng ;;
  *) exec pkg-config --static --libs libpng ;;
esac
EOF
chmod +x "$T/bin/libpng-config"
# autoconf scripts read this: no iOS test program can run here
cat > "$T/config.site" <<EOF
cross_compiling=yes
EOF
# CMake builds inside a package (bundled libraries) target iOS
cat > "$T/ios-toolchain.cmake" <<EOF
set(CMAKE_SYSTEM_NAME iOS)
set(CMAKE_SYSTEM_PROCESSOR arm64)
set(CMAKE_OSX_SYSROOT "$SDK")
set(CMAKE_OSX_ARCHITECTURES arm64)
set(CMAKE_OSX_DEPLOYMENT_TARGET 13.0)
set(CMAKE_C_COMPILER "$CC_BIN")
set(CMAKE_CXX_COMPILER "$CXX_BIN")
set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)
set(CMAKE_FIND_ROOT_PATH "$SDK")
set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
EOF
ios_install() {  # pkg tarball
  local pkg="$1" tarball="$2" cargs="" envs=() mv="$MV"
  # ps on iOS: its R code only (its C is macOS's own); full install, nothing to compile
  if [ "$pkg" = ps ]; then
    local d="$T/ps-ios"; rm -rf "$d"; mkdir -p "$d"; tar -xzf "$tarball" -C "$d" || return 1
    rm -rf "$d/ps/src" "$d/ps/configure" "$d/ps/configure.win" "$d/ps/cleanup"
    sed -i '' -e '/^useDynLib/d' "$d/ps/NAMESPACE"
    sed -i '' -e '/^NeedsCompilation/d' "$d/ps/DESCRIPTION"; echo "NeedsCompilation: no" >> "$d/ps/DESCRIPTION"
    cat > "$d/ps/R/zzz-ios.R" <<'RS'
# Fork doctoralvarez/Nyxian: ps on iOS has no C code (an iOS app runs no other processes)
.onLoad <- function(libname, pkgname) invisible()
.Call <- function(.NAME, ...) stop("ps: not available on iOS", call. = FALSE)
RS
    # with a Collate field, zzz-ios.R goes last in it, so these definitions win
    if grep -q '^Collate:' "$d/ps/DESCRIPTION"; then
      awk 'BEGIN{c=0} /^Collate:/{c=1} c&&/^[A-Za-z]+:/&&!/^Collate:/{if(!done){print "    '\''zzz-ios.R'\''";done=1};c=0} {print} END{if(c&&!done)print "    '\''zzz-ios.R'\''"}' "$d/ps/DESCRIPTION" > "$d/desc" && mv "$d/desc" "$d/ps/DESCRIPTION"
    fi
    R_LIBS="$HOSTLIB" "$HOST/bin/R" CMD INSTALL --no-test-load --library="$IOSLIB" "$d/ps"
    local status=$?; rm -rf "$d"; return $status
  fi
  case "$pkg" in
    # Stan packages ask RcppParallel for TBB; R would load its iOS copy on the Mac and fail: given here
    rstan|rstanarm)
      # the iOS copy moved aside while they install: R loads the Mac one (configure and Makevars ask it);
      # no TBB_LIB here: the Mac R loads RcppParallel with it and cannot open the iOS libtbb.
      # The iOS -L comes first in LDFLAGS, so ld takes the iOS libtbb (needs proper testing)
      if [ -d "$IOSLIB/RcppParallel" ]; then rm -rf "$T/RcppParallel-ios"; mv "$IOSLIB/RcppParallel" "$T/RcppParallel-ios"; fi
      mv="$T/Makevars-ios-$pkg"
      { cat "$MV"
        echo "CPPFLAGS += -I$T/RcppParallel-ios/include -DRCPP_PARALLEL_USE_TBB=1 -DTBB_INTERFACE_NEW -DNYXIAN_NO_SYSTEM_MACRO"
        echo "LDFLAGS += -L$IOSLIB/StanHeaders/lib -L$T/RcppParallel-ios/lib -ltbb -Wl,-rpath,@loader_path/../../RcppParallel/lib"
      } > "$mv" ;;
    xml2) envs+=("INCLUDE_DIR=$SDK/usr/include/libxml2" "LIB_DIR=$SDK/usr/lib") ;;
    stringi) cargs="--disable-pkg-config" ;;
    # its configure downloads Homebrew's Mac libuv (autobrew); the bundled one builds for iOS
    fs) envs+=("USE_BUNDLED_LIBUV=1") ;;
  esac
  # rstanarm's configure loads its dependencies: from an empty folder R takes the Mac copies, not the iOS ones
  local target="$IOSLIB"
  if [ "$pkg" = rstanarm ]; then
    target="$T/stage-ios"; rm -rf "$target"; mkdir -p "$target"
    # --libs-only adds the libs to the copy already there (R code from the Mac install)
    [ -d "$IOSLIB/$pkg" ] && cp -R "$IOSLIB/$pkg" "$target/$pkg"
  fi
  env ${envs[@]+"${envs[@]}"} MAKEFLAGS="-j$JOBS" PATH="$T/bin:$PATH" PKG_CONFIG_LIBDIR="${PCDIRS:-$T/pkgconfig-none}" PKG_CONFIG_PATH="" \
    CONFIG_SITE="$T/config.site" CMAKE_TOOLCHAIN_FILE="$T/ios-toolchain.cmake" SDKROOT="$SDK" \
    R_LIBS="$HOSTLIB" R_LIBS_USER="$HOSTLIB" R_MAKEVARS_USER="$mv" R_MAKEVARS_SITE=/dev/null \
    "$HOST/bin/R" CMD INSTALL --libs-only --no-test-load --library="$target" \
    ${cargs:+--configure-args="$cargs"} "$tarball"
  local status=$?
  if [ "$target" != "$IOSLIB" ]; then
    if [ $status -eq 0 ] && [ -d "$target/$pkg" ]; then rm -rf "$IOSLIB/$pkg"; mv "$target/$pkg" "$IOSLIB/$pkg"; fi
    rm -rf "$target"
  fi
  # the iOS RcppParallel back in place
  if [ -d "$T/RcppParallel-ios" ] && [ ! -d "$IOSLIB/RcppParallel" ]; then mv "$T/RcppParallel-ios" "$IOSLIB/RcppParallel"; fi
  return $status
}

failed=""; built=""
while read -r pkg; do
  [ -n "$pkg" ] || continue
  if [ "${REBUILD:-false}" != "true" ] && published "$pkg"; then
    # the closure's packages already built: fetched, so later ones find their headers (LinkingTo)
    gh release download "$RELEASE" -R "$REPO" -p "$pkg-ios-arm64.tar.gz" -D "$T" --clobber && tar -xzf "$T/$pkg-ios-arm64.tar.gz" -C "$IOSLIB"
    log "$pkg: already built for iOS"
    continue
  fi
  if [ "$pkg" = V8 ]; then
    log "V8: left out (Google's V8 JavaScript engine needs JIT, which iOS does not allow)"
    failed="$failed $pkg"; continue
  fi
  tarball=$(ls "$SRC"/"${pkg}"_*.tar.gz | head -1)
  log "$pkg: building for iOS"
  # the Mac install (R code, lazy-load databases, help: the same on any platform; packages
  # like Matrix run their own C code while installing, which only the Mac build can) is
  # copied, and only its compiled code is built again for iOS (--libs-only)
  rm -rf "$IOSLIB/$pkg"; cp -R "$HOSTLIB/$pkg" "$IOSLIB/$pkg"
  ok=0
  if [ ! -d "$IOSLIB/$pkg/libs" ]; then
    ok=1   # R code only
  elif ios_install "$pkg" "$tarball" > "$T/$pkg.log" 2>&1; then
    ok=1
  fi
  if [ "$ok" = 1 ]; then
    bad=""
    for so in "$IOSLIB/$pkg"/libs/*.so; do
      [ -f "$so" ] || continue
      plat=$(xcrun vtool -show-build "$so" 2>/dev/null | awk '/platform/{print $2; exit}')
      [ "$plat" = "IOS" ] || bad="$bad $(basename "$so")($plat)"
    done
    if [ -n "$bad" ]; then
      log "$pkg: not built for iOS:$bad"; failed="$failed $pkg"; continue
    fi
    tar -czf "$T/$pkg-ios-arm64.tar.gz" -C "$IOSLIB" "$pkg"
    gh release upload "$RELEASE" "$T/$pkg-ios-arm64.tar.gz" -R "$REPO" --clobber >/dev/null
    echo "$pkg-ios-arm64.tar.gz" >> "$ASSETS_TXT"
    log "$pkg: published ($(du -sh "$IOSLIB/$pkg" | cut -f1))"
    built="$built $pkg"
  else
    log "$pkg: did not build for iOS:"; grep -E "error|Error|ERROR" "$T/$pkg.log" | head -25; tail -15 "$T/$pkg.log"
    failed="$failed $pkg"
  fi
done < "$T/order.txt"

echo "built for iOS:${built:- (none new)}"
if [ -s "$T/blocked.txt" ]; then
  echo "not possible yet (a system library is missing): $(tr '\n' ' ' < "$T/blocked.txt")"
  failed="$failed $(tr '\n' ' ' < "$T/blocked.txt")"
fi
if [ -n "$failed" ]; then echo "FAILED for iOS:$failed"; exit 1; fi
