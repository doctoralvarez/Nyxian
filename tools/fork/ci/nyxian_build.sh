#!/bin/bash
# Fork doctoralvarez/Nyxian — version 1.0.0
# Changelog:
#  - 1.0.0 (2026-12-28 13:10 America/Mazatlan): build.yml's "Build Nyxian" and "Add the memory entitlements"
#    in one script, so on your Mac they run detached (offline_build.sh) and finish even without internet;
#    the IPA is kept in the outbox (archivos/Nyxian-<version>-<sha>.ipa) for outbox-sync.yml. Needs proper
#    testing.
# env: OWN_MAC, CLEAN_BUILD, TEAM_ID (optional), OFFLINE_TMP/OFFLINE_OUT (from offline_build.sh) or RUNNER_TEMP
set -e
tmp=${OFFLINE_TMP:-${RUNNER_TEMP:-$(mktemp -d)}}
mkdir -p "$tmp"
echo "== build started $(date -u +%H:%M:%SZ) on $(hostname -s)"

if [ "${OWN_MAC:-false}" = "true" ]; then
  if [ "${CLEAN_BUILD:-false}" = "true" ]; then
    echo "Clean build: removing Nyxian's DerivedData"
    rm -rf "$HOME"/Library/Developer/Xcode/DerivedData/Nyxian-*
  fi
  # an xcconfig on top of the project's, read by xcodebuild (Makefile unchanged, LLVM cache key the same)
  cat > "$tmp/fork-own-mac.xcconfig" <<'XCCONFIG'
COMPILATION_CACHE_ENABLE_CACHING = YES
COMPILATION_CACHE_CAS_PATH = $(HOME)/Library/Caches/NyxianBuild/xcode/CompilationCache.noindex
XCCONFIG
  mkdir -p "$HOME/Library/Caches/NyxianBuild/xcode"
  export XCODE_XCCONFIG_FILE="$tmp/fork-own-mac.xcconfig"
  du -sh "$HOME"/Library/Developer/Xcode/DerivedData/Nyxian-* 2>/dev/null || echo "No DerivedData yet (first build here)"
fi

CHECK_DEPS=0 make all
[ "${OWN_MAC:-false}" = "true" ] && echo "DerivedData kept for the next build"

# the memory entitlements (and the App Group) written into the IPA's binaries (see build.yml)
work="$tmp/entitlements"
rm -rf "$work" && mkdir -p "$work"
bins="Payload/Nyxian.app/Nyxian Payload/Nyxian.app/PlugIns/LiveProcess.appex/LiveProcess"
widget="Payload/Nyxian.app/PlugIns/NyxianWidget.appex/NyxianWidget"
if unzip -l Nyxian.ipa "$widget" >/dev/null 2>&1; then bins="$bins $widget"; fi
unzip -q Nyxian.ipa $bins -d "$work"
for bin in $bins; do
  case "$bin" in
    */Nyxian.app/Nyxian) ents="$PWD/tools/fork/sideload-app.entitlements" ;;
    */NyxianWidget) ents="$PWD/NyxianWidgetSupport/NyxianWidget.entitlements" ;;
    *) ents="$PWD/tools/fork/sideload.entitlements" ;;
  esac
  ldid -S"$ents" "$work/$bin"
  echo "== $bin"; ldid -e "$work/$bin"
done
if [ -n "${TEAM_ID:-}" ]; then
  unzip -q -o Nyxian.ipa Payload/Nyxian.app/Info.plist -d "$work"
  plist="$work/Payload/Nyxian.app/Info.plist"
  bid=$(/usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" "$plist")
  /usr/libexec/PlistBuddy -c "Add :BGTaskSchedulerPermittedIdentifiers:0 string $bid.$TEAM_ID.build" "$plist" || true
  bins="$bins Payload/Nyxian.app/Info.plist"
fi
ipa="$PWD/Nyxian.ipa"
(cd "$work" && zip -q "$ipa" $bins)

if [ -n "${OFFLINE_OUT:-}" ]; then
  version=$(sed -n 's/^NYXIAN_FORK_VERSION *= *//p' Config.xcconfig | tr -d ' ')
  sha=$(git rev-parse --short=7 HEAD 2>/dev/null || echo "${GITHUB_SHA:0:7}")
  cp -f Nyxian.ipa "$OFFLINE_OUT/archivos/Nyxian-${version}-${sha}.ipa"
  echo "IPA kept in the outbox: Nyxian-${version}-${sha}.ipa"
fi
echo "== build finished $(date -u +%H:%M:%SZ)"
