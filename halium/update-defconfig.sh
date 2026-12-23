#!/bin/bash
# Regenerate arch/arm64/configs/ginkgo-halium_defconfig from the stock-derived defconfig plus
# the fragments in halium/config/. The fragments are the human-edited source of truth; the
# generated defconfig is what everybody builds (and what other Halium ports should use).
#
# Usage: halium/update-defconfig.sh [--check]
#   --check   do not write anything, exit 1 if the committed defconfig is out of date (CI gate)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CONFIGS="$ROOT/arch/arm64/configs"
BASE="ginkgo-perf_defconfig"
FRAGMENTS=(halium.config slim.config)
TARGET="$CONFIGS/ginkgo-halium_defconfig"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"; for f in "${FRAGMENTS[@]}"; do rm -f "$CONFIGS/$f"; done' EXIT

# Kbuild only finds "*.config" fragments inside arch/arm64/configs, copy them in temporarily
for f in "${FRAGMENTS[@]}"; do
    cp "$ROOT/halium/config/$f" "$CONFIGS/$f"
done

make -C "$ROOT" -s ARCH=arm64 O="$WORK/out" "$BASE" "${FRAGMENTS[@]}" < /dev/null > /dev/null
make -C "$ROOT" -s ARCH=arm64 O="$WORK/out" savedefconfig < /dev/null > /dev/null

if [ "${1:-}" = "--check" ]; then
    if cmp -s "$WORK/out/defconfig" "$TARGET"; then
        echo "ginkgo-halium_defconfig is up to date"
    else
        echo "ginkgo-halium_defconfig is out of date, run halium/update-defconfig.sh" >&2
        exit 1
    fi
else
    cp "$WORK/out/defconfig" "$TARGET"
    echo "wrote $TARGET"
fi
