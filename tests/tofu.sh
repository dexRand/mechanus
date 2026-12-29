#!/usr/bin/env bash
# The OpenTofu files are valid and well formatted. Nothing is created. Needs Docker.
set -euo pipefail
cd "$(dirname "$0")/.."

work=$(mktemp -d)
cp tofu/*.tf "$work/"
tofu() { docker run --rm -v "$work:/work" -w /work ghcr.io/opentofu/opentofu:1.13.13 "$@"; }

for try in 1 2 3; do      # it downloads the Proxmox module
  if tofu init -backend=false -input=false > "$work/init.log" 2>&1; then break; fi
  if [ $try = 3 ]; then cat "$work/init.log"; exit 1; fi
  sleep 15
done
tofu fmt -check -diff
tofu validate
