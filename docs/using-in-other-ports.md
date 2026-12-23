# Using this kernel from other Halium-based systems

This kernel is meant to be **the Halium kernel for the Redmi Note 8**, not only for Ubuntu
Touch. Droidian, other Halium-based systems or a plain Halium experiment can use it.

## What you take

| You need | Take |
| --- | --- |
| A kernel image | `Image.gz` from a [release](release-artifacts.md) (plain `Image.gz`, **not** `Image.gz-dtb`) |
| A boot image | header **v2**, DTB in its own section: `trinket.dtb` from the same release |
| The dtbo partition | `dtbo.img` from the same release |
| Or building yourself | `make ARCH=arm64 ginkgo-halium_defconfig`, or `halium/build.sh` |

Everything about the boot image (offsets, size, command line) is in the Ubuntu Touch repository,
because it is a property of the `boot.img` and not of the kernel:
[boot-image-layout.md](https://github.com/OpenGinkgo/ubuntu-touch-xiaomi-ginkgo/blob/main/docs/boot-image-layout.md).
The values there come from the stock MIUI 12.5 `boot.img`; the key ones are page size 4096,
kernel offset `0x00008000`, DTB offset `0x01f00000` and a ramdisk offset above the end of the
decompressed kernel (`0x02000000` in our build; the kernel decompresses to about 38 MB).

## What the kernel config already contains

`ginkgo-halium_defconfig` has the options Halium 11 needs (namespaces, cgroups, SYSV IPC, devtmpfs,
squashfs, configfs RNDIS...), listed in [kernel-config.md](kernel-config.md). A system with
additional requirements should add a fragment under `halium/config/` and regenerate with
`halium/update-defconfig.sh`; please send it upstream to this repository if it is generic.

## Honest status

| Claim | Evidence |
| --- | --- |
| Bootloader accepts `Image.gz` + `trinket.dtb` + Halium (Ubuntu Touch) ramdisk with `dtbo.img` | **[device]** |
| The Halium initrd starts and gives a USB shell | not verified |
| The rest of Android HAL bring-up (display, modem, Wi-Fi, audio, camera) | not tried |
| Works with Droidian's ramdisk | **[hypothesis]**: the kernel side should be identical, nobody tried it |

The Wi-Fi driver is built as a module (`CONFIG_QCA_CLD_WLAN=m`) and no module is installed yet
([kernel-config.md](kernel-config.md)). Do not assume Wi-Fi works.

## Flashing

Always `fastboot flash`, never rely on `fastboot boot` on this bootloader (it reports success
and falls back to fastboot even for images that work when flashed):

```bash
fastboot flash dtbo dtbo.img
fastboot flash boot boot.img
fastboot reboot
```

Back up the original `boot` and `dtbo` partitions first, see
[hardware-and-partitions.md](hardware-and-partitions.md) and
[bootloader-behavior.md](bootloader-behavior.md).
