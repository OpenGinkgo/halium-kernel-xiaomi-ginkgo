# Kernel configuration

## Source and recipe

| | |
| --- | --- |
| Source | this repository, a fork of `LineageOS/android_kernel_xiaomi_sm6125` branch `lineage-18.1` (4.14.190) |
| Base defconfig | `ginkgo-perf_defconfig` (at the root of `arch/arm64/configs/`, **not** `vendor/`) |
| Fragments (source of truth) | `halium/config/halium.config`, `halium/config/slim.config` |
| **Defconfig to build** | `arch/arm64/configs/ginkgo-halium_defconfig` (generated) |
| Toolchain | AOSP clang `r383902` (`android11-gsi`) + `aarch64-linux-android-4.9` binutils (`pie-gsi`) |

`ginkgo-halium_defconfig` is `ginkgo-perf_defconfig` + `halium.config` + `slim.config`, saved with
`make savedefconfig`. Build it like any other defconfig: `make ARCH=arm64 ginkgo-halium_defconfig`.
Other Halium-based systems (Droidian and others) can use it directly
([using-in-other-ports.md](using-in-other-ports.md)).

Edit the fragments, never the generated file by hand:

```bash
$EDITOR halium/config/halium.config
halium/update-defconfig.sh          # regenerates ginkgo-halium_defconfig
halium/update-defconfig.sh --check  # what CI runs; fails if the committed file is stale
```

CI also verifies that **every line of every fragment ended up in the final `.config`** (including
`# CONFIG_X is not set` lines). If you add an option that a Kconfig dependency silently drops, the
job fails instead of the option vanishing. The merged result was checked equal to the plain
`make ginkgo-perf_defconfig halium.config slim.config` result when the defconfig was generated.
**[offline]**

Official Xiaomi OSS kernels exist only up to Android 10 (`ginkgo-q-oss`); there is no Android 11
source drop. That is why the LineageOS tree is the base.

## `halium.config`: what Halium needs

Fifteen options that the defconfig lacked, all verified applied **[offline]**:

| Option(s) | Why |
| --- | --- |
| `DEVTMPFS`, `DEVTMPFS_MOUNT` | `/dev` for the initrd and the container |
| `FHANDLE`, `AUTOFS4_FS` | systemd |
| `SQUASHFS`, `SQUASHFS_XZ` | squashfs images |
| `SYSVIPC`, `POSIX_MQUEUE` | Android container IPC |
| `IPC_NS`, `PID_NS`, `USER_NS` | LXC namespaces |
| `CGROUP_DEVICE`, `CGROUP_PIDS` | cgroup controllers LXC uses |
| `NETFILTER_XT_TARGET_CHECKSUM` | networking in the container |
| `USB_CONFIGFS_RNDIS` | the initrd's USB debug network (see [halium-initrd.md](https://github.com/OpenGinkgo/ubuntu-touch-xiaomi-ginkgo/blob/main/docs/halium-initrd.md)) |

## `slim.config`: size trimming

Added while chasing the suspected bootloader size limit. That limit turned out **not** to be
what blocked us (the DTB/dtbo pair was, see [dtb-and-dtbo.md](dtb-and-dtbo.md)), but the
trimmed kernel is the one that was proven to boot past the bootloader, so we keep it. It is not
needed for boot and can be removed.

| Option | Effect |
| --- | --- |
| `# CONFIG_KALLSYMS_ALL is not set` | smaller symbol table |
| `# CONFIG_PAGE_OWNER is not set`, `# CONFIG_DEBUG_LIST is not set` | debug only |
| `CONFIG_CC_OPTIMIZE_FOR_SIZE=y` | biggest single saving |
| `# CONFIG_DEBUG_INFO is not set` | faster, smaller CI build; no change to `Image.gz` |
| `CONFIG_QCA_CLD_WLAN=m` | Wi-Fi driver (qcacld-3.0) as a module instead of built in |

### Size history **[offline]**

| Step | `Image.gz` | Decompressed `Image` |
| --- | --- | --- |
| First CI build | 18,223,870 | 48,691,712 |
| `slim.config` (without the Wi-Fi change) | 17,035,796 | 44,474,880 |
| + `QCA_CLD_WLAN=m` | 14,810,883 | n/a |
| + zopfli | 14,383,717 | 37,933,568 |
| stock kernel, for comparison | 15,014,973 | 35,795,456 |

`CONFIG_QCA_CLD_WLAN` was the largest built-in item (about 7.3 MB by `size -t`, bss included).
`build-info.txt` in the build output records the final `Image` and `Image.gz` sizes.

### zopfli

`halium/build.sh` recompresses `Image` with `zopfli --i15`, validated
with `gzip -t`. It saved about 430 KB. The bootloader accepts the result (round 3 in
[bootloader-behavior.md](bootloader-behavior.md)). It needs the `zopfli` package; `SKIP_ZOPFLI=1` keeps the kernel's own gzip.

### Wi-Fi is a module now

`halium/build.sh` does not run `modules_install`, so the Wi-Fi module is not
packaged yet. Before Wi-Fi works we must install `wlan.ko`, match its vermagic to this kernel,
and load it. The stock vendor module will probably not load because the vermagic differs.

## What the stock-vs-port config diff says

`halium/tools/extract-ikconfig` pulls the config out of the stock kernel (`CONFIG_IKCONFIG` is enabled
there); `halium/tools/config-diff.sh stock.config port.config` lists what is `=y` only in the port.
Result **[offline]**: stock 1,641 enabled options, port 1,710, **93 only in the port**. They fall
into groups:

| Group | Examples | Comment |
| --- | --- | --- |
| Halium additions (ours) | `DEVTMPFS`, `SQUASHFS*`, `*_NS`, `SYSVIPC*`, `CGROUP_*`, `USB_CONFIGFS_RNDIS`, `AUTOFS4_FS`, `FHANDLE`, `XZ_DEC*` | expected |
| Debug that stock turns off | `DEBUG_FS`, `SLUB_DEBUG`, `IOMMU_DEBUG*`, `IOMMU_TESTS`, `IPA_UT`, `CORESIGHT_*`, `CMA_DEBUGFS`, `BLK_DEBUG_FS`, `*_CAMERA_DEBUG`, `WIL6210_DEBUGFS`, `ARM64_PTDUMP_CORE`, `PAGE_EXTENSION` | candidates to drop for a smaller, faster kernel |
| LineageOS platform symbols | `MACH_XIAOMI`, `MACH_XIAOMI_C3J`, `MACH_XIAOMI_TRINKET`, `TOUCHSCREEN_HIMAX_*`, `NFC_NQ`, `INPUT_FINGERPRINT`, `SDFAT_*` | differences in the source trees, not options to toggle |
| Memory | `MEMORY_HOTPLUG*`, `ARCH_MEMORY_PROBE`, `QCOM_MEM_OFFLINE`, `OVERRIDE_MEMORY_LIMIT` | in the LineageOS tree |
| Build | `BUILD_ARM64_APPENDED_DTB_IMAGE`, `IMG_GZ_DTB`, `BUILD_ARM64_DT_OVERLAY`, `CC_OPTIMIZE_FOR_SIZE` | the arm64 Makefile exports `DTC_FLAGS := -@`, which is what makes dtc emit `__symbols__` (the labels the pair depends on) **[source]** |

None of these explained the bootloader rejection (it was the DTB pair). The list is useful if
you want to prune the kernel.

## Not enabled: pstore

Our kernel has no `CONFIG_PSTORE*`, and our DTB has no `ramoops` node, so a hang leaves no log
we can read afterwards. The stock DTB has `ramoops@61600000`. See [open-issues.md](open-issues.md).
