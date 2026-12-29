#!/bin/bash
# Fork doctoralvarez/Nyxian - version 1.0.0
# Changelog:
#  - 1.0.0 (2026-12-29 16:40 America/Mazatlan): downloads a release file once per Mac. On your own Mac
#    (self-hosted) every file is kept in ~/Library/Caches/NyxianBuild/downloads/<repo>/<tag>/ with the
#    size and date GitHub gives it; the next build copies the kept one (APFS clone, instant) and only
#    downloads again when the file on the release changed. On GitHub's Macs it just downloads.
#    Needs proper testing.
#
# Use:  bash tools/fork/ci/kept_download.sh <owner/repo> <tag> <file name> <destination file>
#   GH_TOKEN must be able to read the release. Exit 1 when the file is not on the release.
set -u
repo="$1"; tag="$2"; name="$3"; dest="$4"
mkdir -p "$(dirname "$dest")"

if [ "${RUNNER_ENVIRONMENT:-}" != "self-hosted" ]; then
  exec gh release download "$tag" -R "$repo" -p "$name" -O "$dest" --clobber
fi

keep="$HOME/Library/Caches/NyxianBuild/downloads/$repo/$tag"
mkdir -p "$keep"
# the release's file list, asked once per job and tag
list="${RUNNER_TEMP:-/tmp}/kept-$(printf '%s-%s' "$repo" "$tag" | tr -c 'A-Za-z0-9._-' '-').txt"
if [ ! -s "$list" ]; then
  rid=$(gh api "repos/$repo/releases/tags/$tag" -q .id 2>/dev/null || true)
  if [ -n "$rid" ]; then
    gh api --paginate "repos/$repo/releases/$rid/assets?per_page=100" \
      -q '.[]|"\(.id)\t\(.size)\t\(.updated_at)\t\(.name)"' > "$list" 2>/dev/null || true
  fi
fi
line=$(awk -F'\t' -v n="$name" '$4==n' "$list" 2>/dev/null | head -1)
if [ -z "$line" ]; then
  # GitHub not reachable: use the kept copy if there is one
  if [ -f "$keep/$name" ]; then
    echo "kept_download: $name from this Mac (GitHub's list not available)"
    cp -c "$keep/$name" "$dest" 2>/dev/null || cp "$keep/$name" "$dest"
    exit 0
  fi
  echo "kept_download: $name is not on $repo $tag"
  exit 1
fi
id=$(printf '%s' "$line" | cut -f1); stamp=$(printf '%s' "$line" | cut -f2,3)
if [ -f "$keep/$name" ] && [ "$(cat "$keep/$name.stamp" 2>/dev/null)" = "$stamp" ]; then
  echo "kept_download: $name from this Mac (unchanged on the release)"
else
  echo "kept_download: downloading $name (new or changed)"
  gh api -H "Accept: application/octet-stream" "repos/$repo/releases/assets/$id" > "$keep/$name.part" || { rm -f "$keep/$name.part"; exit 1; }
  mv "$keep/$name.part" "$keep/$name"; printf '%s' "$stamp" > "$keep/$name.stamp"
fi
touch "$keep/$name"
cp -c "$keep/$name" "$dest" 2>/dev/null || cp "$keep/$name" "$dest"
