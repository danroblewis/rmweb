#!/usr/bin/env bash
set -euo pipefail
# Copy the SDK-sysroot libraries whose SONAME the reMarkable OS changes between firmware releases
# into a bundle's lib/ dir, so the bundle no longer depends on the device's copies.
#
# Why: rmweb links ICU and libxml2 from the SDK it was built with (3.27: ICU 74, libxml2.so.2).
# OS 3.29 ships ICU 78 (libicu*.so.78) and libxml2 2.14+ (libxml2.so.16), so the dynamic loader
# finds neither and rmweb cannot start (issue #5). ICU's symbols carry the version suffix
# (u_strlen_74 vs u_strlen_78), so the bundled ICU 74 coexists with the device's ICU 78 that Qt
# loads in the same process. Both libraries need only libc/libm/libz/libstdc++/libgcc_s, which
# every firmware has.
#
# Run INSIDE the SDK container (rmweb-sdk image): needs $SDKTARGETSYSROOT and patchelf.
#   usage: scripts/bundle-sysroot-libs.sh <bundle-dir>
B="${1:?usage: $0 <bundle-dir>}"
: "${SDKTARGETSYSROOT:?source the SDK environment-setup script first}"
SR="$SDKTARGETSYSROOT/usr/lib"
mkdir -p "$B/lib"
for so in libicudata.so.74 libicuuc.so.74 libicui18n.so.74 libxml2.so.2; do
  [ -e "$SR/$so" ] || { echo "[sysroot-libs] ERROR: $SR/$so missing — SDK does not match the WebKit build" >&2; exit 1; }
  real="$(readlink -f "$SR/$so")"
  cp -f "$real" "$B/lib/"
  ln -sfn "$(basename "$real")" "$B/lib/$so"
  patchelf --set-rpath '$ORIGIN' "$B/lib/$(basename "$real")"
  echo "[sysroot-libs] bundled $so -> $(basename "$real")"
done
