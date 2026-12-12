#!/usr/bin/env bash
# Usage: smoke.sh <loaded image ref>. Needs tangd-keygen, clevis and curl on PATH.
set -euo pipefail

image=$1
name=tang-smoke
url=http://127.0.0.1:18080
work=$(mktemp -d)
trap 'docker rm -f "$name" >/dev/null 2>&1 || true; rm -rf "$work"' EXIT

mkdir "$work/keys"
tangd-keygen "$work/keys" 2>/dev/null
chmod -R a+rX "$work/keys"

docker run -d --name "$name" -p 18080:8080 -v "$work/keys:/keys:ro" "$image" >/dev/null
for _ in $(seq 20); do
  curl -sf "$url/adv" >/dev/null && break
  sleep 0.5
done
curl -sf "$url/adv" >/dev/null

echo ok | clevis encrypt tang "{\"url\":\"$url\"}" -y >"$work/secret.jwe"
test "$(clevis decrypt <"$work/secret.jwe")" = ok
echo "round trip ok"

docker stop "$name" >/dev/null
if clevis decrypt <"$work/secret.jwe" >/dev/null 2>&1; then
  echo "decrypt succeeded without a Tang server" >&2
  exit 1
fi
echo "decrypt fails without Tang: ok"
