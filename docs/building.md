# Building the kernel

## Quick start

```bash
git clone https://github.com/OpenGinkgo/halium-kernel-xiaomi-ginkgo
cd halium-kernel-xiaomi-ginkgo
halium/build.sh -o out
```

Host needs: `bc bison flex build-essential libssl-dev libelf-dev git curl zopfli python3`, plus
`python2` (the old AOSP clang prebuilt ships a python2 wrapper; `build.sh` bypasses it when it can
find the real binary). CI runs the `checks` and `build` jobs in an `ubuntu:22.04` container on the Ubuntu 24.04 runner:
the old toolchain needs `libtinfo5` and `python2`, which Ubuntu 24.04 dropped (a direct build on
24.04 failed **[device]** CI log). The container runs as root, so the steps have no `sudo`.
The first run clones about 1 GB of AOSP toolchains into `halium-work/`;
later runs reuse them.

| Option / variable | Meaning |
| --- | --- |
| `-o DIR` | output directory (default `out/`) |
| `-w DIR` | work directory for toolchains and the object tree (default `halium-work/`) |
| `--dtbs-only` | build only the device trees and `dtbo.img`, with any `aarch64-linux-gnu-` gcc (about 15 s, no toolchain download) |
| `CLANG_DIR`, `GCC_DIR` | reuse existing toolchain installs |
| `CROSS_COMPILE`, `CLANG_TRIPLE` | change the cross prefixes |
| `SKIP_ZOPFLI=1` | keep the kernel's own `Image.gz` |
| `JOBS=N` | make parallelism |

## What it does

1. Makes sure clang `r383902` (branch `android11-gsi`) and `aarch64-linux-android-4.9` (branch
   `pie-gsi`) are available. These are the toolchains the Halium build tools choose for Halium 11.
2. `make ginkgo-halium_defconfig`, then `make` and `make dtbs` out of tree
   (`ARCH=arm64 CC=clang CLANG_TRIPLE=aarch64-linux-gnu- CROSS_COMPILE=aarch64-linux-android-`).
3. Re-encodes `Image.gz` with `zopfli --i15` (valid gzip, checked with `gzip -t`).
4. Copies the outputs, packs `dtbo.img` and runs `dtbo-check.py` on the pair
   ([dtb-and-dtbo.md](dtb-and-dtbo.md)). A missing label fails the build.
5. Writes `build-info.txt` (kernel version, commit, compiler, sizes) and `SHA256SUMS`.

The base defconfig `ginkgo-perf_defconfig` lives at the root of `arch/arm64/configs/`, not in
`vendor/`.

## Continuous integration

`.github/workflows/halium-kernel.yml`:

| Job | What it checks / does | Runs on |
| --- | --- | --- |
| `checks` | defconfig is in sync with the fragments, fragments fully applied, DTBs build, pair gate passes | every push and PR |
| `build` | full kernel build, uploads the `halium-kernel-ginkgo` artifact | after `checks` |
| `publish` | creates the release described in [release-artifacts.md](release-artifacts.md) | pushes to `main`/`dev` and `v*` tags |

## Status of this pipeline

| Step | Evidence |
| --- | --- |
| Defconfig regenerated and equal to the fragment merge | **[offline]** |
| `halium/build.sh --dtbs-only`: DTB 328,099 B, overlay 342,732 B, `dtbo.img` byte-identical to the image accepted on the device | **[offline]** |
| Full build through `halium/build.sh` and the `build`/`publish` jobs | **not run yet**: the toolchain download needs `android.googlesource.com`, unreachable from the sandbox where this layout was written. The same commands built the kernel in the previous (single-repository) CI. |

## Changing the kernel

- Source patches: commit them to this tree. Keep each patch small and explain it in the commit
  message, so Halium and other systems can pick them up.
- Config: edit `halium/config/*.config`, run `halium/update-defconfig.sh`, commit both.
- Device tree: after any change under `arch/arm64/boot/dts/xiaomi/` or `qcom-base/`, run
  `halium/build.sh --dtbs-only`. If the gate fails, the base and the overlay no longer match and
  the phone would reject the boot.
- Whoever consumes a new build must flash **both** `boot.img` (with the new `trinket.dtb`) and
  `dtbo.img`.
