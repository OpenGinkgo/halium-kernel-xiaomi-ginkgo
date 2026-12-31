# Kernel documentation

Documentation for `halium-kernel-xiaomi-ginkgo`: a Halium-ready Linux 4.14.190 kernel for the
Xiaomi Redmi Note 8 (`ginkgo`, SM6125 / "trinket"). Its users are the Droidian port
([droidian-xiaomi-ginkgo](https://github.com/OpenGinkgo/droidian-xiaomi-ginkgo)) and the archived
Ubuntu Touch port, whose specifics (boot image, initrd, rootfs, udev rules) live in
[ubuntu-touch-xiaomi-ginkgo](https://github.com/Sysrchive/ubuntu-touch-xiaomi-ginkgo/tree/main/docs).

## Evidence levels

| Tag | Meaning |
| --- | --- |
| **[device]** | Observed on a real Redmi Note 8 (flash, boot, reaction of the bootloader). |
| **[offline]** | Reproduced with tools on a PC (parsing, building, diffing). |
| **[source]** | Read from source code or a build log, not exercised on the device. |
| **[hypothesis]** | Plausible, unproven. Do not rely on it. |

## Index

| Document | What is in it |
| --- | --- |
| [building.md](building.md) | `halium/build.sh`, CI, status of the pipeline, how to change the kernel |
| [release-artifacts.md](release-artifacts.md) | What a release contains and the "one set" rule for `trinket.dtb` + `dtbo.img` |
| [using-in-other-ports.md](using-in-other-ports.md) | How Droidian or any Halium system can use this kernel |
| [kernel-config.md](kernel-config.md) | `ginkgo-halium_defconfig`, fragments, size history, config diff against stock |
| [dtb-and-dtbo.md](dtb-and-dtbo.md) | **The key finding**: the DTB and the dtbo overlay must be a matched pair |
| [bootloader-behavior.md](bootloader-behavior.md) | How the bootloader accepts or rejects images; every experiment and disproved theory |
| [hardware-and-partitions.md](hardware-and-partitions.md) | Device facts, partition sizes, the stock boot image |
| [open-issues.md](open-issues.md) | What is untested or unknown |
| [patches.md](patches.md) | Source patches on top of lineage-18.1 and the evidence for each |
| [mirror-gitlab.md](mirror-gitlab.md) | The read-only GitLab mirror: workflow, token, protected branches |

## Conventions

- All numbers are bytes unless a unit is written.
- `stock` is MIUI 12.5 `V12.5.2.0.RCOMIXM` (Android 11). `ours` is what this repository builds.
- `fastboot flash` changes the device; read the backup advice in
  [hardware-and-partitions.md](hardware-and-partitions.md) first.
