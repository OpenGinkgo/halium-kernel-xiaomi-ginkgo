#!/bin/bash
# Build the Halium kernel for the Xiaomi Redmi Note 8 (ginkgo, SM6125 "trinket").
#
# Usage: halium/build.sh [-o OUT_DIR] [-w WORK_DIR] [--dtbs-only]
#
# Output (OUT_DIR, default ./out):
#   Image.gz                      kernel (re-encoded with zopfli, still a plain gzip stream)
#   trinket.dtb                   base device tree, merged by the bootloader with the dtbo overlay
#   ginkgo-trinket-overlay.dtbo   the overlay on its own
#   dtbo.img                      Android DT table holding the overlay, flash it to `dtbo`
#   kernel.config                 final .config of the build
#   build-info.txt, SHA256SUMS    provenance and checksums
#
# trinket.dtb and dtbo.img are a matched pair and MUST be used together (docs/dtb-and-dtbo.md).
#
# Environment overrides:
#   CLANG_DIR        use this clang install instead of downloading AOSP clang-r383902
#   GCC_DIR          use this binutils/gcc install instead of downloading aarch64-linux-android-4.9
#   CROSS_COMPILE    cross prefix (default aarch64-linux-android-)
#   CLANG_TRIPLE     clang target prefix (default aarch64-linux-gnu-)
#   JOBS             make parallelism (default: all cores)
#   SKIP_ZOPFLI=1    keep the kernel's own Image.gz
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/out"
WORK="$ROOT/halium-work"
DTBS_ONLY=false

while [ $# -gt 0 ]; do
    case "$1" in
        -o) OUT="$2"; shift ;;
        -w) WORK="$2"; shift ;;
        --dtbs-only) DTBS_ONLY=true ;;
        *) echo "$0: unknown option $1" >&2; exit 1 ;;
    esac
    shift
done

mkdir -p "$OUT" "$WORK"
OUT="$(realpath "$OUT")"
WORK="$(realpath "$WORK")"
OBJ="$WORK/obj"
JOBS="${JOBS:-$(nproc --all)}"

DEFCONFIG="ginkgo-halium_defconfig"
CLANG_BRANCH="android11-gsi"
CLANG_REVISION="r383902"
GCC_BRANCH="pie-gsi"

drop_python_wrapper() {
    # Old AOSP prebuilts ship a python2 wrapper around the real binary, call the binary directly
    local wrapper="$1" real="real-${1##*/}"
    [ -f "${wrapper%/*}/$real" ] || real="${wrapper##*/}.real"
    if grep -q "python$" "$wrapper"; then
        ln -sf "$real" "$wrapper"
    fi
}

fetch_toolchains() {
    if [ -z "${CLANG_DIR:-}" ]; then
        CLANG_DIR="$WORK/linux-x86/clang-$CLANG_REVISION"
        if [ ! -d "$CLANG_DIR" ]; then
            git clone --depth 1 -b "$CLANG_BRANCH" \
                https://android.googlesource.com/platform/prebuilts/clang/host/linux-x86 "$WORK/linux-x86"
            rm -rf "$WORK/linux-x86/.git"
            find "$WORK/linux-x86" -mindepth 1 -maxdepth 1 ! -name "clang-$CLANG_REVISION" -exec rm -rf {} +
        fi
        drop_python_wrapper "$CLANG_DIR/bin/clang"
    fi
    if [ -z "${GCC_DIR:-}" ]; then
        GCC_DIR="$WORK/aarch64-linux-android-4.9"
        if [ ! -d "$GCC_DIR" ]; then
            git clone --depth 1 -b "$GCC_BRANCH" \
                https://android.googlesource.com/platform/prebuilts/gcc/linux-x86/aarch64/aarch64-linux-android-4.9 "$GCC_DIR"
        fi
        drop_python_wrapper "$GCC_DIR/bin/aarch64-linux-android-gcc"
    fi
}

cd "$ROOT"

if $DTBS_ONLY; then
    # Only device trees: any aarch64 cross gcc will do, no AOSP toolchain download
    : "${CROSS_COMPILE:=aarch64-linux-gnu-}"
    MAKE_ARGS=(ARCH=arm64 CROSS_COMPILE="$CROSS_COMPILE" O="$OBJ")
else
    fetch_toolchains
    : "${CROSS_COMPILE:=aarch64-linux-android-}"
    : "${CLANG_TRIPLE:=aarch64-linux-gnu-}"
    export PATH="$CLANG_DIR/bin:$GCC_DIR/bin:$PATH"
    export CLANG_TRIPLE CROSS_COMPILE_ARM32="${CROSS_COMPILE_ARM32:-arm-linux-androideabi-}"
    MAKE_ARGS=(ARCH=arm64 CC=clang CROSS_COMPILE="$CROSS_COMPILE" CLANG_TRIPLE="$CLANG_TRIPLE" O="$OBJ")
fi

make "${MAKE_ARGS[@]}" "$DEFCONFIG" < /dev/null

if $DTBS_ONLY; then
    make "${MAKE_ARGS[@]}" -j"$JOBS" dtbs < /dev/null
else
    make "${MAKE_ARGS[@]}" -j"$JOBS" < /dev/null
    make "${MAKE_ARGS[@]}" -j"$JOBS" dtbs < /dev/null
fi

BOOT="$OBJ/arch/arm64/boot"
DTB_SRC="$BOOT/dts/xiaomi/qcom-base/trinket.dtb"
DTBO_SRC="$BOOT/dts/xiaomi/ginkgo-trinket-overlay.dtbo"
for f in "$DTB_SRC" "$DTBO_SRC"; do
    [ -s "$f" ] || { echo "error: $f was not built" >&2; exit 1; }
done

rm -f "$OUT/Image.gz"
if ! $DTBS_ONLY; then
    cp "$BOOT/Image.gz" "$OUT/Image.gz"
    if [ "${SKIP_ZOPFLI:-0}" != "1" ]; then
        echo "Recompressing Image.gz with zopfli (was $(stat -c%s "$OUT/Image.gz") bytes)"
        zopfli -c --i15 "$BOOT/Image" > "$OUT/Image.gz.zopfli"
        gzip -t "$OUT/Image.gz.zopfli"
        mv "$OUT/Image.gz.zopfli" "$OUT/Image.gz"
    fi
fi
cp "$OBJ/.config" "$OUT/kernel.config"
cp "$DTB_SRC" "$OUT/trinket.dtb"
cp "$DTBO_SRC" "$OUT/ginkgo-trinket-overlay.dtbo"
python3 "$ROOT/halium/tools/make-dtbo.py" "$OUT/dtbo.img" "$OUT/ginkgo-trinket-overlay.dtbo"

# Gate: the bootloader merges the overlay into the base dtb, every label the overlay needs
# must exist in the base, otherwise the boot is rejected (docs/dtb-and-dtbo.md).
python3 "$ROOT/halium/tools/dtbo-check.py" "$OUT/dtbo.img" "$OUT/trinket.dtb"

{
    echo "kernel:      $(make -s "${MAKE_ARGS[@]}" kernelrelease < /dev/null 2>/dev/null || true)"
    echo "source:      $(git -C "$ROOT" remote get-url origin 2>/dev/null || echo unknown)"
    echo "commit:      $(git -C "$ROOT" rev-parse HEAD 2>/dev/null || echo unknown)"
    echo "defconfig:   $DEFCONFIG"
    echo "built:       $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    if $DTBS_ONLY; then
        echo "mode:        dtbs-only (no kernel image)"
    else
        echo "compiler:    $("$CLANG_DIR/bin/clang" --version | head -n 1)"
        echo "Image.gz:    $(stat -c%s "$OUT/Image.gz") bytes"
        echo "Image:       $(stat -c%s "$BOOT/Image") bytes (uncompressed)"
    fi
    echo "trinket.dtb: $(stat -c%s "$OUT/trinket.dtb") bytes"
    echo "overlay:     $(stat -c%s "$OUT/ginkgo-trinket-overlay.dtbo") bytes"
    echo "dtbo.img:    $(stat -c%s "$OUT/dtbo.img") bytes"
} > "$OUT/build-info.txt"

(cd "$OUT" && sha256sum $(ls Image.gz trinket.dtb ginkgo-trinket-overlay.dtbo dtbo.img kernel.config build-info.txt 2>/dev/null) > SHA256SUMS)

cat "$OUT/build-info.txt"
echo "done: $OUT"
