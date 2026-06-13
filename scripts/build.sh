#!/bin/sh
# WebWarlock OS build runner.
#
# Drives `lb clean / config / build` with two goals:
#   1. Survive flaky single-package downloads. debootstrap shells out to
#      `wget` with no retry/timeout flags, so one transient .deb miss aborts
#      the whole bootstrap. We point WGETRC at a retry config so every
#      debootstrap (and apt) download retries instead of failing the build.
#   2. Respect a constrained host. Pins the build to a small core count and
#      caps the memory-hungry mksquashfs stage, then runs the whole thing at
#      low CPU/IO priority so the desktop stays usable.
#
# Must run as root (live-build requirement):  sudo scripts/build.sh
#
# Tunables (env):
#   WEBWARLOCK_BUILD_CORES   cores to pin the build to        (default 4)
#   WEBWARLOCK_BUILD_MEM     mksquashfs memory ceiling        (default 2048M)
#   WEBWARLOCK_PURGE=1       also wipe the package cache on clean (default: keep)
#   WEBWARLOCK_BINARY_ONLY=1 reuse the existing chroot, rebuild only the binary
#                            (ISO) stage. Fast iteration when the chroot is good.
set -eu

if [ "$(id -u)" -ne 0 ]; then
  echo "This build must run as root: sudo $0" >&2
  exit 1
fi

# Move to the project root (parent of this script's directory).
script_dir=$(cd "$(dirname "$0")" && pwd)
cd "$script_dir/.."

CORES="${WEBWARLOCK_BUILD_CORES:-4}"
MEM="${WEBWARLOCK_BUILD_MEM:-2048M}"

# --- Reliability: make every wget download retry ---------------------------
# debootstrap and live-build's wget calls honour the WGETRC env var.
WGETRC_FILE="$(pwd)/.build-wgetrc"
cat > "$WGETRC_FILE" <<'EOF'
tries = 20
timeout = 30
waitretry = 10
retry_connrefused = on
EOF
export WGETRC="$WGETRC_FILE"

# --- Resource limits -------------------------------------------------------
# lb_binary_rootfs appends to $MKSQUASHFS_OPTIONS, so exporting it caps the
# heaviest CPU/RAM stage of the build.
export MKSQUASHFS_OPTIONS="-processors ${CORES} -mem ${MEM}"

# Confine the whole build (all stages, all children) to the first N cores.
AFFINITY=""
if command -v taskset >/dev/null 2>&1; then
  AFFINITY="taskset -c 0-$((CORES - 1))"
fi

# Run at low CPU/IO priority so the limited host stays responsive.
limited() {
  echo "+ ${AFFINITY:+$AFFINITY }nice -n 10 ionice -c3 $*"
  # shellcheck disable=SC2086
  $AFFINITY nice -n 10 ionice -c3 "$@"
}

echo "== Build settings =="
echo "  cores pinned      : ${CORES} (0-$((CORES - 1)))"
echo "  mksquashfs limits : ${MKSQUASHFS_OPTIONS}"
echo "  wget retry config : ${WGETRC}"
echo

# Keep the package cache across retries unless an explicit purge is requested.
# A plain `lb clean` removes the (possibly half-finished) chroot but preserves
# cache/, so the next attempt reuses already-downloaded packages.
echo "== lb clean =="
if [ "${WEBWARLOCK_BINARY_ONLY:-0}" = "1" ]; then
  # Keep the chroot; only redo the binary/ISO stage.
  lb clean --binary
  # lb_binary_iso assembles the image inside the chroot (chroot/binary*). A
  # previously aborted iso run leaves those behind and `lb clean --binary`
  # doesn't reach inside chroot/, so the next `mv binary chroot/binary` fails.
  # Clear them here so binary-only retries are self-healing.
  rm -rf chroot/binary chroot/binary.sh chroot/binary.iso chroot/binary.*.iso

  # The iso-hybrid step runs `isohybrid` inside the chroot. On a binary-only
  # build the chroot stage (which installs syslinux-utils from the package
  # list) is skipped, so ensure isohybrid is present. Resolve the exact .deb
  # from the chroot's own apt index so this stays version-proof.
  if [ ! -x chroot/usr/bin/isohybrid ]; then
    echo "Providing isohybrid (syslinux-utils) for the hybrid ISO step..."
    deb_path=$(awk '/^Package: syslinux-utils$/{f=1} f&&/^Filename:/{print $2; exit}' \
      chroot/var/lib/apt/lists/*universe*_Packages 2>/dev/null)
    if [ -n "$deb_path" ]; then
      tmp=$(mktemp -d)
      if curl -fsSL -o "$tmp/su.deb" "https://archive.ubuntu.com/ubuntu/${deb_path}"; then
        dpkg-deb -x "$tmp/su.deb" chroot
      fi
      rm -rf "$tmp"
    fi
    [ -x chroot/usr/bin/isohybrid ] \
      && echo "  isohybrid ready: chroot/usr/bin/isohybrid" \
      || echo "  WARNING: could not provide isohybrid; the iso-hybrid step may fail" >&2
  fi
elif [ "${WEBWARLOCK_PURGE:-0}" = "1" ]; then
  lb clean --purge
else
  lb clean
fi

echo "== lb config =="
limited lb config

echo "== lb build =="
limited lb build 2>&1 | tee build.log

echo
echo "== Post-build =="
if [ -f webwarlock-os-26.04-amd64.iso ]; then
  ls -lh webwarlock-os-26.04-amd64.iso
  echo "Build succeeded."
else
  echo "No ISO produced. Inspect build.log; the last 'E:' line is the next thing to fix." >&2
  exit 1
fi
