#!/bin/bash
# Fork doctoralvarez/Nyxian — version 1.0.0
# Changelog:
#  - 1.0.0 (2026-12-28 13:10 America/Mazatlan): build.yml's "IPA with your signing certificate" as a script,
#    so outbox-sync.yml makes it too for a build that finished without internet. Needs proper testing.
# usage: cert_ipa.sh IPA NAME   (NAME: Nyxian-<version>-<sha>-cert.ipa); env GH_TOKEN, BACKUP_REPO, P12_PASSWORD,
#        BACKUP_ASSET (path of backup_asset.sh when the repository is not checked out)
set -u
ipa=$1; name=$2
BACKUP_REPO=${BACKUP_REPO:-doctoralvarez/nyxian-sdk}
[ -n "${GH_TOKEN:-}" ] || { echo "no SDK_REPO_TOKEN: no IPA with a certificate"; exit 0; }
here=$(cd "$(dirname "$0")/../../.." && pwd)
work=$(mktemp -d)
got=""
for try in 1 2 3 4; do
  if gh api "repos/$BACKUP_REPO/contents/signing/nyxian-signing.p12" -H "Accept: application/vnd.github.raw" > "$work/signing.p12"; then got=1; break; fi
  echo "try $try: GitHub did not give the certificate, again in $((try * 10)) s"; sleep $((try * 10))
done
[ -n "$got" ] && [ -s "$work/signing.p12" ] || { echo "no signing/nyxian-signing.p12 on $BACKUP_REPO"; rm -rf "$work"; exit 0; }
P12_PASSWORD=${P12_PASSWORD:-}
if [ -z "$P12_PASSWORD" ]; then
  for try in 1 2 3 4; do
    P12_PASSWORD=$(gh api "repos/$BACKUP_REPO/contents/signing/nyxian-signing.password" -H "Accept: application/vnd.github.raw" 2>/dev/null) && break
    P12_PASSWORD=""; sleep $((try * 10))
  done
fi
mkdir -p "$work/x"
unzip -q "$ipa" -d "$work/x"
app=$(ls -d "$work"/x/Payload/*.app | head -1)
mkdir -p "$app/Shared/Backup"
cp "$work/signing.p12" "$app/Shared/Backup/signing.p12"
printf '%s' "$P12_PASSWORD" > "$app/Shared/Backup/signing.password"
(cd "$work/x" && zip -qry "$work/$name" Payload)
"${BACKUP_ASSET:-$here/tools/fork/backup_asset.sh}" save ipa "$name" "$work/$name"
rm -rf "$work"
