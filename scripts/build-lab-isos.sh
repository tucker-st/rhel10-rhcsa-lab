#!/usr/bin/env bash
set -euo pipefail

# build-lab-isos.sh
# Author-side: build remastered Rocky 10 installer ISOs that auto-run Kickstart.
# Runs in a container (podman) so the host does NOT need xorriso/isomd5sum.

usage() {
  cat <<EOF
Usage:
  ./build-lab-isos.sh --base-iso /path/to/Rocky-10-aarch64-dvd.iso --out-dir /path/to/output

Notes:
- Requires podman on the author machine.
- Output:
  - rhcsa-infra-installer.iso
  - rhcsa-student-installer.iso
EOF
}

BASE_ISO=""
OUT_DIR=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --base-iso) BASE_ISO="$2"; shift 2;;
    --out-dir) OUT_DIR="$2"; shift 2;;
    -h|--help) usage; exit 0;;
    *) echo "Unknown arg: $1" >&2; usage; exit 2;;
  esac
done

[[ -f "$BASE_ISO" ]] || { echo "Missing --base-iso: $BASE_ISO" >&2; exit 2; }
[[ -n "$OUT_DIR" ]] || { echo "Missing --out-dir" >&2; exit 2; }
mkdir -p "$OUT_DIR"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

podman build -t rhcsa-iso-builder - <<'DOCKERFILE'
FROM rockylinux:10
RUN dnf -y install xorriso isomd5sum syslinux-utils findutils coreutils gzip tar sed && dnf clean all
WORKDIR /work
DOCKERFILE

podman run --rm -it   -v "${BASE_ISO}:/work/base.iso:ro"   -v "${REPO_DIR}:/work/repo:ro"   -v "${OUT_DIR}:/work/out:rw"   rhcsa-iso-builder   bash -lc '
set -euo pipefail

make_iso() {
  local role="$1"      # infra|student
  local ks="/work/repo/kickstart/${role}.ks"
  local out="/work/out/rhcsa-${role}-installer.iso"

  [[ -f "$ks" ]] || { echo "Missing kickstart: $ks" >&2; exit 3; }

  rm -rf /tmp/isowork
  mkdir -p /tmp/isowork/src

  # Extract base ISO
  xorriso -osirrox on -indev /work/base.iso -extract / /tmp/isowork/src >/dev/null

  # Copy KS into ISO root as ks.cfg
  cp -f "$ks" /tmp/isowork/src/ks.cfg

  # Patch EFI grub.cfg to include inst.ks=cdrom:/ks.cfg on linux lines
  if [[ -f /tmp/isowork/src/EFI/BOOT/grub.cfg ]]; then
    sed -i "s#^\(\s*linux.*\)#\1 inst.ks=cdrom:/ks.cfg#g" /tmp/isowork/src/EFI/BOOT/grub.cfg || true
  fi

  # Patch BIOS isolinux (if present)
  if [[ -f /tmp/isowork/src/isolinux/isolinux.cfg ]]; then
    sed -i "s#^\(\s*append .*\)#\1 inst.ks=cdrom:/ks.cfg#g" /tmp/isowork/src/isolinux/isolinux.cfg || true
  fi

  # Repack ISO (best-effort hybrid; exact flags vary by ISO layout)
  xorriso -as mkisofs     -iso-level 3     -o "$out"     -full-iso9660-filenames     -volid "RHCSA_${role^^}"     /tmp/isowork/src >/dev/null

  implantisomd5 "$out" >/dev/null 2>&1 || true

  echo "Wrote: $out"
}

make_iso infra
make_iso student
'
