#!/usr/bin/env bash
# Run on a server: download a release of our chproxy fork, verify its checksum,
# and build a tiny local image from it. Needs docker, curl, python3, sha256sum.
#
# Usage:
#   read -rsp 'GitHub read token: ' GH_TOKEN; echo; export GH_TOKEN
#   ./zig-install-release.sh v1.30.0-zig.1
#
# GH_TOKEN: fine-grained token, Contents: read-only, limited to the fork.
# It is passed to curl through a private file, not on the command line.
set -euo pipefail

TAG="${1:?usage: $0 <tag, e.g. v1.30.0-zig.1>}"
REPO="${CHPROXY_REPO:-MuhammadAsim6/ch-proxy}"
: "${GH_TOKEN:?set GH_TOKEN first (read-only token)}"
VER="${TAG#v}"
TARBALL="chproxy_${VER}_linux_amd64.tar.gz"
SUMS="chproxy_${VER}_checksums.txt"
API="https://api.github.com/repos/${REPO}"

WORK="$(mktemp -d /tmp/chproxy-rel.XXXXXX)"
trap 'rm -rf "$WORK"' EXIT
printf 'Authorization: Bearer %s\n' "$GH_TOKEN" > "$WORK/auth"
chmod 600 "$WORK/auth"

curl -fsS -H @"$WORK/auth" -H 'Accept: application/vnd.github+json' \
  "${API}/releases/tags/${TAG}" -o "$WORK/release.json"

for name in "$TARBALL" "$SUMS"; do
  id="$(python3 -I -c 'import json,sys
d=json.load(open(sys.argv[1]))
print(next(a["id"] for a in d["assets"] if a["name"]==sys.argv[2]))' "$WORK/release.json" "$name")"
  curl -fsSL -H @"$WORK/auth" -H 'Accept: application/octet-stream' \
    "${API}/releases/assets/${id}" -o "$WORK/$name"
done

echo "== verify checksum"
(cd "$WORK" && grep -F " ${TARBALL}" "$SUMS" | sha256sum -c -)

mkdir "$WORK/pkg"
tar -xzf "$WORK/$TARBALL" -C "$WORK/pkg"
docker build -t "chproxy-zig:${TAG}" -f "$WORK/pkg/Dockerfile" "$WORK/pkg"

echo "== image"
docker run --rm "chproxy-zig:${TAG}" -version
docker image inspect "chproxy-zig:${TAG}" --format 'image id: {{.Id}}'
