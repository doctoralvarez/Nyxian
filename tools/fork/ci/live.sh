#!/bin/bash
# Fork doctoralvarez/Nyxian — version 1.1.0
# Changelog:
#  - 1.1.0 (2026-12-28 13:35 America/Mazatlan): it stops when no job runs on the runner any more (or after 24 h):
#    a copy from a finished build kept publishing for a day. Needs proper testing.
#  - 1.0.0 (2026-12-26 20:30 America/Mazatlan): live progress of a job on your Mac's runners. Started in the
#    background right after checkout; every minute it reads the runner's own live log (_diag/pages
#    of the runner that runs this job), and publishes live-<workflow>.txt on nyxian-sdk's "live"
#    release: current step, elapsed time, log lines, the last lines, and an estimate (% and time
#    left) against the last run of the same workflow on this Mac. The runner stops it when the job
#    ends. Never fails the job. Needs proper testing.
WF="${1:-${GITHUB_WORKFLOW:-job}}"
SLUG="$(echo "$WF" | tr 'A-Z' 'a-z' | tr -c 'a-z0-9\n' '-' | sed 's/--*/-/g; s/^-//; s/-$//')"
STATE="$HOME/.cache/nyxian-live"; mkdir -p "$STATE"
OUT="$STATE/live-$SLUG.txt"
REPO_SDK="doctoralvarez/nyxian-sdk"
start=$(date +%s)
mark="$STATE/.start-${GITHUB_RUN_ID:-$$}"; touch "$mark"
# the previous run's numbers become the reference unless it stopped far short of the one before
# (a run that failed early would make every estimate too optimistic)
for k in lines secs; do
  if [ -f "$STATE/$SLUG.$k.new" ]; then
    new=$(cat "$STATE/$SLUG.$k.new"); old=$(cat "$STATE/$SLUG.$k" 2>/dev/null || echo 0)
    if [ "$old" -eq 0 ] || [ "$new" -ge $(( old / 2 )) ]; then mv "$STATE/$SLUG.$k.new" "$STATE/$SLUG.$k"; else rm -f "$STATE/$SLUG.$k.new"; fi
  fi
done
find "$STATE" -name '.start-*' -mtime +2 -delete 2>/dev/null
mmss() { printf '%dh%02dm' $(( $1 / 3600 )) $(( ($1 % 3600) / 60 )); }

# this runner's folder: the one whose .runner names $RUNNER_NAME
rdir=""
for d in "$HOME"/actions-runner*; do
  [ -f "$d/.runner" ] && grep -q "\"agentName\": *\"$RUNNER_NAME\"" "$d/.runner" 2>/dev/null && { rdir="$d"; break; }
done
# the last run of this workflow on this Mac: its log lines and minutes (for the estimate)
prev_lines=$(cat "$STATE/$SLUG.lines" 2>/dev/null || echo 0)
prev_secs=$(cat "$STATE/$SLUG.secs" 2>/dev/null || echo 0)
gh release view live -R "$REPO_SDK" >/dev/null 2>&1 || gh release create live -R "$REPO_SDK" --title "Live progress" --notes "Live progress of builds on your Mac (tools/fork/ci/live.sh)" >/dev/null 2>&1 || true

total=0
while true; do
  sleep 60
  now=$(date +%s); el=$(( now - start ))
  # 1.1.0: it ends with its job (it kept writing for a day after the build: "elapsed 17h58m")
  pgrep -f "Runner.Worker" >/dev/null 2>&1 || exit 0
  [ "$el" -gt 86400 ] && exit 0
  step="?"; last=""; lines_step=0
  if [ -n "$rdir" ] && [ -d "$rdir/_diag/pages" ]; then
    # pages of this job: written since it started; the newest is the step that runs now
    pages=$(find "$rdir/_diag/pages" -name '*.log' -newer "$mark" 2>/dev/null)
    [ -z "$pages" ] && pages=$(ls -t "$rdir/_diag/pages"/*.log 2>/dev/null | head -1)
    cur=$(ls -t $pages 2>/dev/null | head -1)
    if [ -n "$cur" ]; then
      lines_step=$(wc -l < "$cur" | tr -d ' ')
      total=0; for p in $pages; do total=$(( total + $(wc -l < "$p" | tr -d ' ') )); done
      last=$(tail -6 "$cur" | sed 's/^[0-9TZ:.-]* //' | cut -c1-160)
      step=$(grep -m1 -o '##\[group\]Run .*' "$cur" | cut -c13-90)
    fi
  fi
  est="no earlier run to compare yet"
  if [ "$prev_lines" -gt 0 ] && [ "$total" -gt 0 ]; then
    pct=$(( total * 100 / prev_lines )); [ "$pct" -gt 99 ] && pct=99
    left=$(( pct > 0 ? el * (100 - pct) / pct : 0 ))
    [ "$prev_secs" -gt "$el" ] && left2=$(( prev_secs - el )) || left2=0
    est="~${pct}% (by log lines vs the last run) · time left ~$(mmss $left) (by pace) / ~$(mmss $left2) (last run took $(mmss $prev_secs))"
  elif [ "$prev_secs" -gt 0 ]; then
    [ "$prev_secs" -gt "$el" ] && est="last run took $(mmss $prev_secs): ~$(mmss $(( prev_secs - el ))) left" || est="longer than the last run ($(mmss $prev_secs))"
  fi
  {
    echo "$WF · run ${GITHUB_RUN_ID:-?} · runner ${RUNNER_NAME:-?}"
    echo "updated $(TZ=America/Mazatlan date '+%Y-%m-%d %H:%M') (Mazatlan) · elapsed $(mmss $el)"
    echo "step: $step ($lines_step lines; job $total lines)"
    echo "estimate: $est"
    echo "--- last lines ---"
    echo "$last"
  } > "$OUT"
  # kept for the next run's estimate (the last value written is this run's total)
  echo "$total" > "$STATE/$SLUG.lines.new"; echo "$el" > "$STATE/$SLUG.secs.new"
  gh release upload live "$OUT" -R "$REPO_SDK" --clobber >/dev/null 2>&1 || true
done
