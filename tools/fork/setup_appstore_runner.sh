#!/bin/bash
# fork doctoralvarez/Nyxian — version 1.1.0 (2026-12-31 19:32 America/Mazatlan)
# Changelog:
#  - 1.1.0 (2026-12-31 19:32 America/Mazatlan): a second App Store runner: bash setup_appstore_runner.sh <TOKEN> 2
#    installs it in ~/actions-runner-appstore-2 as "<Mac>-appstore-2" with the labels appstore-mac and
#    appstore-mac-2, so two uploads of different apps build at the same time (one on each runner).
#  - 1.0.0 (2026-12-17 18:55 America/Mazatlan): installs a SECOND GitHub Actions runner on your Mac, only for
#    App Store (Xcode) uploads. It has the single label "appstore-mac" (no default labels: self-hosted, macOS,
#    ARM64), so Build iOS App never takes it and an upload no longer waits for a Nyxian build to finish: both
#    run at the same time on the same Mac. It lives in ~/actions-runner-appstore and starts with the Mac
#    (launchd service), like your first runner.
#
# Run it once in Terminal on the Mac (the virtual machine), as your user (not sudo):
#
#   bash setup_appstore_runner.sh <TOKEN>        (first App Store runner)
#   bash setup_appstore_runner.sh <TOKEN> 2      (1.1.0: second App Store runner)
#
# <TOKEN> is the registration token GitHub shows at
#   https://github.com/doctoralvarez/Nyxian/settings/actions/runners/new
# (the long text after --token in its "Configure" box; it is valid for one hour).
# If the GitHub CLI (gh) is logged in on the Mac with access to the repository, the token can be left out.
#
# To remove it later:  cd ~/actions-runner-appstore && ./svc.sh stop && ./svc.sh uninstall && ./config.sh remove --token <TOKEN>

set -euo pipefail
REPO="doctoralvarez/Nyxian"
TOKEN="${1:-}"
NUM="${2:-}"
DIR="$HOME/actions-runner-appstore"
LABEL="appstore-mac"
SUFFIX="appstore"
if [ -n "$NUM" ] && [ "$NUM" != "1" ]; then
  case "$NUM" in *[!0-9]*) echo "The second argument is the runner number (2, 3...)"; exit 1 ;; esac
  DIR="$HOME/actions-runner-appstore-$NUM"
  LABEL="appstore-mac,appstore-mac-$NUM"
  SUFFIX="appstore-$NUM"
fi

if [ -z "$TOKEN" ] && command -v gh >/dev/null 2>&1; then
  TOKEN=$(gh api -X POST "repos/$REPO/actions/runners/registration-token" --jq .token 2>/dev/null || true)
fi
if [ -z "$TOKEN" ]; then
  echo "Missing the registration token. Open https://github.com/$REPO/settings/actions/runners/new"
  echo "and run again:  bash $0 <TOKEN>"
  exit 1
fi

case "$(uname -m)" in arm64) ARCH=arm64 ;; *) ARCH=x64 ;; esac
mkdir -p "$DIR"
cd "$DIR"

if [ ! -x ./config.sh ]; then
  VER=$(curl -fsSL https://api.github.com/repos/actions/runner/releases/latest | python3 -c 'import json,sys; print(json.load(sys.stdin)["tag_name"].lstrip("v"))')
  echo "Downloading the GitHub Actions runner $VER ($ARCH)…"
  curl -fsSL -o runner.tar.gz "https://github.com/actions/runner/releases/download/v$VER/actions-runner-osx-$ARCH-$VER.tar.gz"
  tar xzf runner.tar.gz
  rm -f runner.tar.gz
fi

NAME="$(scutil --get ComputerName 2>/dev/null || hostname -s)-$SUFFIX"
NAME=$(printf '%s' "$NAME" | tr -c 'A-Za-z0-9._-' '-')
./config.sh --unattended --replace \
  --url "https://github.com/$REPO" --token "$TOKEN" \
  --name "$NAME" --labels "$LABEL" --no-default-labels --work _work

./svc.sh install >/dev/null 2>&1 || true
./svc.sh start
echo
echo "Done: runner \"$NAME\" (label $LABEL) is installed and running."
echo "It shows at https://github.com/$REPO/settings/actions/runners next to your first runner."
