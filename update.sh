#!/usr/bin/env bash
# Writes the latest versions of camofox-browser and Camoucat in the Dockerfile.
# Pre-releases of Camoucat count: it only has betas.
set -euo pipefail
cd "$(dirname "$0")"

camofox=$(gh api 'repos/jo-inc/camofox-browser/releases?per_page=50' --jq '
  [.[] | select(.tag_name | test("^v[0-9]+[.][0-9]+[.][0-9]+$"))] | max_by(.published_at) | .tag_name | ltrimstr("v")')
read -r camoucat sha256 < <(gh api 'repos/daijro/camoucat/releases?per_page=50' --jq '
  [.[] | select(.tag_name | test("^v[0-9.]+-[a-z]+[.][0-9]+$"))
    | {version: (.tag_name | ltrimstr("v")), published_at, assets}
    | . as $r | .assets[] | select(.name == "camoucat-\($r.version)-lin.x86_64.zip" and .digest != null)
    | {version: $r.version, at: $r.published_at, sha256: (.digest | ltrimstr("sha256:"))}]
  | max_by(.at) | "\(.version) \(.sha256)"')

[[ $camofox =~ ^[0-9.]+$ && $camoucat =~ ^[0-9.]+-[a-z]+\.[0-9]+$ && $sha256 =~ ^[0-9a-f]{64}$ ]] ||
  { echo "unexpected versions: $camofox $camoucat $sha256" >&2; exit 1; }
sed -i -E \
  -e "s/^(ARG CAMOFOX_VERSION=).*/\1$camofox/" \
  -e "s/^(ARG CAMOUCAT_VERSION=).*/\1$camoucat/" \
  -e "s/^(ARG CAMOUCAT_SHA256=).*/\1$sha256/" Dockerfile
echo "camofox-browser $camofox, Camoucat $camoucat"
