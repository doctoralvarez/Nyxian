#!/bin/bash
# Fork doctoralvarez/Nyxian - version 1.0.0
# Changelog:
#  - 1.0.0 (2026-12-26 23:43 America/Mazatlan): one fixed folder per project on your Mac for everything a
#    build can reuse, shared by every runner of that Mac ("nyxian", "henge" or any new one), so the next
#    build there is faster no matter which runner takes it:
#      ~/Library/Caches/NyxianBuild/<project>/ccache   compiled objects (ccache)
#      ~/Library/Caches/NyxianBuild/<project>/work     sources and build folders a script can keep
#    Paths inside each runner's folder (_work) are made relative for ccache (base_dir), so an object
#    compiled by one runner is a hit for the other. On GitHub's Macs nothing changes: the folder is
#    the job's temp folder and GitHub's cache keeps it, as before. Needs proper testing.
#
# Use in a workflow step:   bash tools/fork/ci/mac_cache.sh setup <project> [max size, e.g. 10G] [temp folder]
#   [temp folder]: on GitHub's Macs, the ccache folder GitHub's cache already restores and saves (same path,
#   so earlier caches still match)
#   GITHUB_ENV:    CCACHE_DIR, CCACHE_MAXSIZE, CCACHE_BASEDIR, CCACHE_COMPILERCHECK, CCACHE_NOHASHDIR,
#                  CCACHE_SLOPPINESS, NYX_CACHE_DIR (project folder), NYX_KEEP_WORK (work folder, own Mac only)
#   GITHUB_OUTPUT: persist=true|false (true: own Mac, skip GitHub's cache save)
#                  seed=true|false    (true: GitHub's cache restore is worth it: nothing kept here yet)
#                  ccache_dir=<path>
# Seed an empty folder from an earlier temp copy (GitHub's cache restored into the old path):
#                           bash tools/fork/ci/mac_cache.sh import <project> <restored folder>
set -u
cmd="${1:-setup}"
project="${2:-default}"
project="$(printf '%s' "$project" | tr -c 'A-Za-z0-9._-' '-')"

own_mac=false
if [ "${RUNNER_ENVIRONMENT:-}" = "self-hosted" ] && [ "$(uname -s)" = "Darwin" ]; then own_mac=true; fi

if [ "$own_mac" = true ]; then
  base="$HOME/Library/Caches/NyxianBuild/$project"
else
  base="${RUNNER_TEMP:-/tmp}/nyxbuild-$project"
fi
ccdir="$base/ccache"
if [ "$own_mac" != true ] && [ -n "${4:-}" ]; then ccdir="$4"; fi

case "$cmd" in
  setup)
    size="${3:-5G}"
    mkdir -p "$ccdir"
    if ! command -v ccache >/dev/null 2>&1; then
      HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_CLEANUP=1 HOMEBREW_NO_INSTALLED_DEPENDENTS_CHECK=1 \
        brew install --force-bottle ccache >/dev/null 2>&1 || echo "::warning::ccache could not be installed: plain compiler"
    fi
    # each runner's folder (.../_work): paths under it become relative, the same for every runner
    work_root="$(dirname "${RUNNER_TEMP:-/tmp/_temp}")"
    files=$(find "$ccdir" -type f -name '*' -not -name 'ccache.conf' -not -name 'stats' 2>/dev/null | head -50 | wc -l | tr -d ' ')
    seed=false; [ "$files" -lt 20 ] && seed=true
    {
      echo "CCACHE_DIR=$ccdir"
      echo "CCACHE_MAXSIZE=$size"
      echo "CCACHE_BASEDIR=$work_root"
      echo "CCACHE_COMPILERCHECK=content"
      echo "CCACHE_NOHASHDIR=true"
      echo "CCACHE_SLOPPINESS=time_macros,include_file_mtime,include_file_ctime"
      echo "NYX_CACHE_DIR=$base"
      [ "$own_mac" = true ] && echo "NYX_KEEP_WORK=$base/work"
    } >> "${GITHUB_ENV:-/dev/null}"
    {
      echo "persist=$own_mac"
      echo "seed=$seed"
      echo "ccache_dir=$ccdir"
    } >> "${GITHUB_OUTPUT:-/dev/null}"
    if [ "$own_mac" = true ]; then
      echo "Kept on this Mac for every runner: $base ($(du -sh "$base" 2>/dev/null | cut -f1))"
    else
      echo "GitHub's Mac: $base (kept in GitHub's cache)"
    fi
    command -v ccache >/dev/null 2>&1 && CCACHE_DIR="$ccdir" ccache --show-stats 2>/dev/null | grep -E 'Cache size|Hits|Misses' || true
    ;;
  import)
    from="${3:-}"
    [ -n "$from" ] && [ -d "$from" ] || exit 0
    [ "$(cd "$from" && pwd)" = "$(cd "$ccdir" 2>/dev/null && pwd)" ] && exit 0
    mkdir -p "$ccdir"
    echo "Seeding $ccdir from $from ($(du -sh "$from" 2>/dev/null | cut -f1))"
    # copy only what is not here yet (another runner may be filling it right now)
    (cd "$from" && find . -type f -print0 | while IFS= read -r -d '' f; do
       [ -e "$ccdir/$f" ] || { mkdir -p "$ccdir/$(dirname "$f")"; cp -p "$f" "$ccdir/$f"; }
     done)
    rm -rf "$from"
    ;;
  *)
    echo "usage: mac_cache.sh setup <project> [size] | import <project> <folder>" >&2; exit 2 ;;
esac
exit 0
