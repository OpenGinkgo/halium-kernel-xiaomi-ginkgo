# halium-kernel-xiaomi-ginkgo

A Halium-ready Linux kernel for the **Xiaomi Redmi Note 8 (`ginkgo`, SM6125 / "trinket")**.

It is a fork of LineageOS `android_kernel_xiaomi_sm6125` (`lineage-18.1`, Linux 4.14.190) with the
configuration Halium 11 needs and a verified device tree pair. It is built for **any
Halium-based system**. Its main user today is the Droidian port,
[droidian-xiaomi-ginkgo](https://github.com/OpenGinkgo/droidian-xiaomi-ginkgo). It was first
brought up with Ubuntu Touch
([ubuntu-touch-xiaomi-ginkgo](https://github.com/Sysrchive/ubuntu-touch-xiaomi-ginkgo), archived
and discontinued; the Droidian port continues it).

> Status: this kernel booted Ubuntu Touch (Halium 11) to **Lomiri** on a real Redmi Note 8
> **[device]**, with display, touch, Wi-Fi (built in), SIM detection, vibration, rotation and
> fingerprint wake working. It runs AppArmor (22 profiles enforcing, click apps open) or SELinux,
> chosen with the `security=` boot parameter. Audio, camera, Bluetooth and suspend are userland
> work still open. See [docs/open-issues.md](docs/open-issues.md).

## Get a build

Prebuilt files are published by CI as a [release](https://github.com/OpenGinkgo/halium-kernel-xiaomi-ginkgo/releases)
(`continuous` for the newest, `v*` tags for pinned versions; use a tag for anything you want to
reproduce):

| File | Purpose |
| --- | --- |
| `Image.gz` | kernel |
| `trinket.dtb` | base device tree for the DTB section of `boot.img` (header v2) |
| `dtbo.img` | flash to the `dtbo` partition |
| `kernel.config`, `build-info.txt`, `SHA256SUMS` | config, provenance, checksums |

**`trinket.dtb` and `dtbo.img` are a matched pair. Always use both from the same release.** The
bootloader silently returns to fastboot otherwise ([docs/dtb-and-dtbo.md](docs/dtb-and-dtbo.md)).

## Build it yourself

```bash
halium/build.sh -o out              # full build (downloads AOSP clang r383902 and binutils)
halium/build.sh --dtbs-only -o out  # device trees + dtbo.img only, about 15 seconds
```

Or use the defconfig directly: `make ARCH=arm64 ginkgo-halium_defconfig`.
Details: [docs/building.md](docs/building.md).

## Layout

| Path | What |
| --- | --- |
| `arch/arm64/configs/ginkgo-halium_defconfig` | generated defconfig: `ginkgo-perf_defconfig` + Halium + debug trims |
| `halium/config/*.config` | the fragments it is generated from (edit these) |
| `halium/update-defconfig.sh` | regenerates (or `--check`s) the defconfig |
| `halium/build.sh` | build + pair check + checksums |
| `halium/tools/` | `dtbo-check.py`, `make-dtbo.py`, `extract-ikconfig`, `config-diff.sh` |
| `.github/workflows/halium-kernel.yml` | CI: checks, build, release |
| `docs/` | everything we learned about this kernel, bootloader and device trees |

The remaining files are the unmodified kernel tree.

## Bugs and contact

Issues are disabled in the repositories on purpose. Report bugs in the
[OpenGinkgo BugTracker](https://github.com/OpenGinkgo/BugTracker). Contact: openginkgo@proton.me.

## Documentation

Start at [docs/README.md](docs/README.md).

## License

The kernel is under **GPL-2.0** (`COPYING`), like upstream. Scripts and documentation added under
`halium/`, `docs/` and `.github/` are released under the same license, so they can be merged
upstream or into other kernel trees without friction. Copyright of the original kernel code stays
with its authors; the project is maintained by OpenGinkgo.
