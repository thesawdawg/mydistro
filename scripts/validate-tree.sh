#!/bin/sh
set -eu

required='
auto/config
auto/build
config/package-lists/webwarlock-desktop.list.chroot
config/package-lists/webwarlock-dev.list.chroot
config/hooks/010-third-party-repos.hook.chroot
config/hooks/020-dev-runtime-tools.hook.chroot
config/hooks/030-system-defaults.hook.chroot
config/hooks/040-installer.hook.chroot
config/includes.chroot/usr/share/webwarlock/tools/recommended_tools.sh
config/includes.chroot/usr/share/webwarlock/tools/helpful_tools.sh
config/includes.chroot/usr/share/webwarlock/docs/Welcome.md
config/includes.chroot/usr/share/webwarlock/docs/Security-and-Defaults.md
'

missing=0
for path in $required; do
  if [ ! -e "$path" ]; then
    printf 'missing: %s\n' "$path" >&2
    missing=1
  fi
done

nonexec="$(
  find \
    auto \
    scripts \
    config/hooks \
    config/includes.chroot/usr/local/bin \
    config/includes.chroot/usr/share/webwarlock/tools \
    -type f \
    \( -name '*.sh' -o -name '*.hook.chroot' -o -path 'auto/*' -o -path '*/bin/*' \) \
    ! -perm -111 \
    -print
)"

if [ -n "$nonexec" ]; then
  printf '%s\n' "$nonexec" | while IFS= read -r file; do
    printf 'not executable: %s\n' "$file" >&2
  done
  missing=1
fi

nonexec_desktop="$(
  find config/includes.chroot/etc/skel/Desktop \
    -type f \
    -name '*.desktop' \
    ! -perm -111 \
    -print
)"

if [ -n "$nonexec_desktop" ]; then
  printf '%s\n' "$nonexec_desktop" | while IFS= read -r file; do
    printf 'desktop launcher not executable: %s\n' "$file" >&2
  done
  missing=1
fi

if [ "$missing" -ne 0 ]; then
  exit 1
fi

printf 'Tree validation complete\n'
