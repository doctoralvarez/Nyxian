#!/bin/bash
# Fork doctoralvarez/Nyxian — version 1.0.0
# Changelog:
#  - 1.0.0 (2026-12-28 13:10 America/Mazatlan): builds on your Mac that survive losing the internet.
#    The long part of a job runs as a process of its own (not the runner's: RUNNER_TRACKING_ID empty, so the
#    runner does not kill it when GitHub drops the job), with caffeinate so the Mac does not sleep. It writes
#    everything into an outbox folder: log, exit code, the files it made (IPA, ...). ccache and Xcode's
#    compilation cache are folders of the Mac, so they are kept either way. If the job is still alive it waits
#    and goes on as before; if GitHub dropped it, outbox-sync.yml (every 15 min on your Mac, so as soon as it
#    is back online) uploads the files and a report (estado-<id>.json + log) to the private backup. Needs
#    proper testing.
#
# usage: offline_build.sh start  ID SCRIPT [ARGS…]   run SCRIPT detached in the workspace; outbox: $OUTBOX/ID
#        offline_build.sh wait   ID                   show its log while it runs; exit with its exit code
#        offline_build.sh guard                       wait until no detached build uses this workspace
#        offline_build.sh file   ID PATH [NAME]        keep a made file in the outbox (archivos/), to upload
#        offline_build.sh done   ID                   the job itself uploaded everything: mark it sent
#        offline_build.sh list                        what the outbox holds
# env:   OUTBOX (default ~/Library/Caches/NyxianBuild/outbox); the job's GITHUB_* variables for the report
set -uo pipefail

OUTBOX=${OUTBOX:-$HOME/Library/Caches/NyxianBuild/outbox}
cmd=${1:-}
shift || true
mkdir -p "$OUTBOX"

now() { date -u +%Y-%m-%dT%H:%M:%SZ; }
json_escape() { python3 -c 'import json,sys;print(json.dumps(sys.stdin.read()))'; }

case "$cmd" in
  start)
    id=$1; script=$2; shift 2
    dir="$OUTBOX/$id"
    rm -rf "$dir"; mkdir -p "$dir/archivos" "$dir/tmp"
    version=$(sed -n 's/^NYXIAN_FORK_VERSION *= *//p' Config.xcconfig 2>/dev/null | tr -d ' ')
    cat > "$dir/meta.json" <<META
{"id": "$id", "repo": "${GITHUB_REPOSITORY:-}", "workflow": "${GITHUB_WORKFLOW:-}", "run_id": "${GITHUB_RUN_ID:-}",
 "attempt": "${GITHUB_RUN_ATTEMPT:-}", "sha": "${GITHUB_SHA:-}", "ref": "${GITHUB_REF_NAME:-}", "version": "$version",
 "runner": "${RUNNER_NAME:-}", "workspace": "$PWD", "started": "$(now)"}
META
    echo "$PWD" > "$dir/workspace"
    # the detached process: not the runner's child any more (no RUNNER_TRACKING_ID), and the Mac stays awake
    (
      export RUNNER_TRACKING_ID=""
      export OFFLINE_OUT="$dir" OFFLINE_TMP="$dir/tmp"
      nohup /usr/bin/caffeinate -ims /bin/bash -c '
        dir="$1"; shift
        echo $$ > "$dir/pid"
        "$@"; code=$?
        echo "$code" > "$dir/exit_code"
        date -u +%Y-%m-%dT%H:%M:%SZ > "$dir/finished"
        rm -f "$dir/pid"
      ' _ "$dir" /bin/bash "$script" "$@" > "$dir/build.log" 2>&1 < /dev/null &
      disown 2>/dev/null || true
    )
    for i in 1 2 3 4 5 6 7 8 9 10; do [ -f "$dir/pid" ] && break; sleep 1; done
    echo "offline build $id started (pid $(cat "$dir/pid" 2>/dev/null || echo '?')); outbox $dir"
    ;;
  wait)
    id=$1; dir="$OUTBOX/$id"
    [ -d "$dir" ] || { echo "no outbox $dir"; exit 2; }
    shown=0
    while :; do
      if [ -f "$dir/build.log" ]; then
        total=$(wc -l < "$dir/build.log" | tr -d ' ')
        if [ "$total" -gt "$shown" ]; then sed -n "$((shown + 1)),${total}p" "$dir/build.log"; shown=$total; fi
      fi
      [ -f "$dir/exit_code" ] && break
      if [ -f "$dir/pid" ] && ! kill -0 "$(cat "$dir/pid")" 2>/dev/null; then
        echo "the detached build ended without an exit code"; echo 99 > "$dir/exit_code"; break
      fi
      sleep 5
    done
    total=$(wc -l < "$dir/build.log" | tr -d ' '); [ "$total" -gt "$shown" ] && sed -n "$((shown + 1)),${total}p" "$dir/build.log"
    exit "$(cat "$dir/exit_code")"
    ;;
  guard)
    # a build GitHub dropped may still be compiling in this folder: checkout would wipe it under it
    for d in "$OUTBOX"/*/; do
      [ -f "$d/pid" ] || continue
      [ "$(cat "$d/workspace" 2>/dev/null)" = "$PWD" ] || continue
      pid=$(cat "$d/pid")
      while kill -0 "$pid" 2>/dev/null; do
        echo "an earlier build ($(basename "$d")) is still compiling here; waiting for it…"
        sleep 30
      done
    done
    echo "workspace free"
    ;;
  file)
    id=$1; src=$2; name=${3:-$(basename "$2")}
    mkdir -p "$OUTBOX/$id/archivos" && cp -f "$src" "$OUTBOX/$id/archivos/$name" && echo "kept $name in the outbox"
    ;;
  done)
    id=$1; [ -d "$OUTBOX/$id" ] && now > "$OUTBOX/$id/sent" && rm -rf "$OUTBOX/$id/tmp"
    ;;
  list)
    for d in "$OUTBOX"/*/; do
      [ -d "$d" ] || continue
      s="running"; [ -f "$d/exit_code" ] && s="exit $(cat "$d/exit_code")"; [ -f "$d/sent" ] && s="$s, sent"
      echo "$(basename "$d"): $s"
    done
    ;;
  *)
    sed -n '2,20p' "$0"; exit 1
    ;;
esac
