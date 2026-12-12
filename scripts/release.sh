#!/usr/bin/env bash
# Usage: release.sh <image archive>. Pushes <tagPrefix>.<build+1> only when the closure label differs
# from the newest tag. Needs skopeo and jq on PATH, and GHCR_USER/GHCR_TOKEN.
set -euo pipefail

archive=$1
repo=ghcr.io/jhofer-cloud/tang
prefix=$(nix eval --raw .#lib.tagPrefix)
closure=$(nix eval --raw .#lib.closureId)
creds="$GHCR_USER:$GHCR_TOKEN"

tags=$(skopeo list-tags --creds "$creds" "docker://$repo" 2>/dev/null | jq -r '.Tags[]' || true)
latest=$(grep -E "^${prefix//./\\.}\.[0-9]+$" <<<"$tags" | sort -V | tail -1 || true)

build=1
if [ -n "$latest" ]; then
  current=$(skopeo inspect --creds "$creds" "docker://$repo:$latest" | jq -r '.Labels["dev.jhofer.tang.closure"] // ""')
  if [ "$current" = "$closure" ]; then
    echo "unchanged since $latest, nothing to push"
    exit 0
  fi
  build=$((${latest##*.} + 1))
fi

tag="$prefix.$build"
if skopeo inspect --creds "$creds" "docker://$repo:$tag" >/dev/null 2>&1; then
  echo "$repo:$tag already exists, refusing to overwrite (tag listing failed?)" >&2
  exit 1
fi
skopeo copy --dest-creds "$creds" "docker-archive:$archive" "docker://$repo:$tag"
echo "pushed $repo:$tag"
