#!/bin/sh
set -eu

iso="${1:-webwarlock-os-26.04-amd64.iso}"
limit_mb="${WEBWARLOCK_ISO_LIMIT_MB:-3072}"

if [ ! -f "$iso" ]; then
  printf 'ISO not found: %s\n' "$iso" >&2
  exit 1
fi

size_bytes=$(stat -c '%s' "$iso")
size_mb=$(( (size_bytes + 1048575) / 1048576 ))

printf 'ISO: %s\n' "$iso"
printf 'Size: %s MiB\n' "$size_mb"
printf 'Limit: %s MiB\n' "$limit_mb"

if [ "$size_mb" -gt "$limit_mb" ]; then
  printf 'Result: over target\n' >&2
  exit 1
fi

printf 'Result: within target\n'
