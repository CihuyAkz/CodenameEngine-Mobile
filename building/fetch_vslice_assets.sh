#!/usr/bin/env bash
# Downloads the base game Freeplay assets from the official funkin.assets repository.
# They are NOT committed: see https://github.com/FunkinCrew/funkin.assets/blob/main/LICENSE.md
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
REF=724eba9de9e76761d9cefd52169926bc51c760a5
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

git -C "$TMP" init -q
git -C "$TMP" remote add origin https://github.com/FunkinCrew/funkin.assets
git -C "$TMP" sparse-checkout set --no-cone '/preload/images/freeplay/' '/preload/images/digital_numbers.*' '/fonts/5by7.ttf'
git -C "$TMP" fetch -q --depth 1 --filter=blob:none origin "$REF"
git -C "$TMP" checkout -q FETCH_HEAD

mkdir -p "$ROOT/assets/images/freeplay" "$ROOT/assets/fonts"
cp -R "$TMP/preload/images/freeplay/." "$ROOT/assets/images/freeplay/"
cp "$TMP"/preload/images/digital_numbers.* "$ROOT/assets/images/"
cp "$TMP/fonts/5by7.ttf" "$ROOT/assets/fonts/"
echo "V-Slice Freeplay assets installed."
