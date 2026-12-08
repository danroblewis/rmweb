#!/usr/bin/env bash
set -euo pipefail
# Repack an existing release tarball with the sysroot libraries the newer firmware lacks
# (scripts/bundle-sysroot-libs.sh), without rebuilding WebKit. Needs the rmweb-sdk image built
# from the SAME SDK the release was built with (toolchain/Dockerfile: 3.27.0.97).
#   usage: scripts/repack-release.sh dist/rmweb-0.9.7.tar.gz [version-suffix]
#   writes dist/rmweb-<VERSION><suffix>.tar.gz   (default suffix: +bundled-icu)
cd "$(dirname "$0")/.."
IN="${1:?usage: $0 <release.tar.gz> [version-suffix]}"; SUF="${2:-+bundled-icu}"
W=build/repack; rm -rf "$W"; mkdir -p "$W"
tar -C "$W" -xzf "$IN"
docker run --rm -v "$PWD:/work" -w /work rmweb-sdk bash -euc \
  '. /opt/rmpp-sdk/environment-setup-cortexa53-crypto-remarkable-linux; scripts/bundle-sysroot-libs.sh build/repack'
VER="$(cat "$W/VERSION")$SUF"; echo "$VER" > "$W/VERSION"
mkdir -p dist; OUT="dist/rmweb-$VER.tar.gz"
COPYFILE_DISABLE=1 tar -C "$W" -czf "$OUT" .
echo "[repack] wrote $OUT ($(du -h "$OUT" | cut -f1))"
