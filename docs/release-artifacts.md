# Release artifacts

Every push to `main` or `dev` replaces the rolling prerelease `continuous`; every `v*` tag creates
a normal release. Pin a tag when you need a reproducible image.

| File | What it is |
| --- | --- |
| `Image.gz` | kernel, gzip stream (zopfli); see `build-info.txt` for the exact size |
| `trinket.dtb` | base device tree, goes into the DTB section of `boot.img` (header v2) |
| `ginkgo-trinket-overlay.dtbo` | the overlay alone, useful for inspection and `dtbo-check.py` |
| `dtbo.img` | Android DT table with the overlay, flashed to the `dtbo` partition |
| `kernel.config` | the final `.config` |
| `build-info.txt` | kernel version, source commit, compiler, sizes |
| `SHA256SUMS` | checksums of all of the above |

## The rule

`trinket.dtb` and `dtbo.img` are **one set**. The bootloader merges the overlay in the `dtbo`
partition into the DTB of the boot image, and a mismatch makes it return to fastboot without any
message. Only take both from the same release. Evidence and explanation:
[dtb-and-dtbo.md](dtb-and-dtbo.md).

## Download

```bash
BASE=https://github.com/OpenGinkgo/halium-kernel-xiaomi-ginkgo/releases/download/continuous
for f in Image.gz trinket.dtb dtbo.img SHA256SUMS; do curl --fail --location -O "$BASE/$f"; done
sha256sum --check --ignore-missing SHA256SUMS
```

Use `releases/download/<tag>/` for a tagged release.
