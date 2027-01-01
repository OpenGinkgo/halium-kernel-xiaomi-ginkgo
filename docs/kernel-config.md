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
| `USB_CONFIGFS_RNDIS` | the initrd's USB debug network (see [halium-initrd.md](https://github.com/Sysrchive/ubuntu-touch-xiaomi-ginkgo/blob/main/docs/halium-initrd.md)) |

## `slim.config`: debug trims

Only debug options are left in this fragment. Everything in it is optional for booting.

| Option | Effect |
| --- | --- |
| `# CONFIG_KALLSYMS_ALL is not set` | smaller symbol table |
| `# CONFIG_PAGE_OWNER is not set`, `# CONFIG_DEBUG_LIST is not set` | debug only |
| `# CONFIG_DEBUG_INFO is not set` | faster, smaller CI build; no change to `Image.gz` |

### History: the size trims that were removed

The fragment used to contain two more lines, added while chasing a suspected bootloader size
limit: `CONFIG_CC_OPTIMIZE_FOR_SIZE=y` and `CONFIG_QCA_CLD_WLAN=m` (Wi-Fi as a module). The limit
was **not** the cause of the early rejections (the DTB/dtbo pair was, see
[dtb-and-dtbo.md](dtb-and-dtbo.md)). They were dropped once the trimmed build had been shown to
run the Halium initrd, so the kernel is now `-O2` with the Wi-Fi driver built in, as in
`ginkgo-perf_defconfig`.

| Evidence | Tag |
| --- | --- |
| A build with those two lines (zopfli, `Image.gz` 14,383,717 B), flashed together with its `dtbo.img`, was accepted by the bootloader and **started the Halium initrd** | **[device]** (reported by the maintainer, commit `d86b27b` of the Ubuntu Touch repository) |
| A build **without** them (`Image.gz` clearly larger, see below) boots | **not tested yet** |

### Size history **[offline]**

| Step | `Image.gz` | Decompressed `Image` |
| --- | --- | --- |
| First CI build (full config) | 18,223,870 | 48,691,712 |
| `slim.config` with `CC_OPTIMIZE_FOR_SIZE` (Wi-Fi still built in) | 17,035,796 | 44,474,880 |
| + `QCA_CLD_WLAN=m` | 14,810,883 | n/a |
| + zopfli (the build that booted) | 14,383,717 | 37,933,568 |
| stock kernel, for comparison | 15,014,973 | 35,795,456 |

`CONFIG_QCA_CLD_WLAN` was the largest built-in item (about 7.3 MB by `size -t`, bss included).
`build-info.txt` in the build output records the final `Image` and `Image.gz` sizes.

**Size caveat.** The largest `Image.gz` that was ever flashed and accepted is 15,080,509 B (stock
kernel plus padding, round 1; the 14.81 MB port kernel in round 2). The 16.5 MB and 15.5 MB
rejections happened with `fastboot boot`, which is unreliable on this bootloader, so they prove
nothing either way. With Wi-Fi built in and `-O2` the zopfli `Image.gz` will be well above 15 MB.
If a build of this configuration is rejected by the bootloader while its dtb/dtbo pair checks out,
a size limit is the first suspect: put `CONFIG_QCA_CLD_WLAN=m` back into `slim.config` (and nothing
else) and compare. **[hypothesis]**

### zopfli

`halium/build.sh` recompresses `Image` with `zopfli --i15`, validated
with `gzip -t`. It saved about 430 KB. The bootloader accepts the result (round 3 in
[bootloader-behavior.md](bootloader-behavior.md), and the build that started the initrd used it).
It needs the `zopfli` package; `SKIP_ZOPFLI=1` keeps the kernel's own gzip.

### Wi-Fi

The driver (`qcacld-3.0`) is built in (`CONFIG_QCA_CLD_WLAN=y`), so no `wlan.ko` has to be matched
to the kernel. It still needs the firmware and configuration files from the vendor partition, and
nothing about Wi-Fi has been tried on the device.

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

## pstore is enabled

`ginkgo-perf_defconfig` already has `CONFIG_PSTORE`, `PSTORE_CONSOLE`, `PSTORE_PMSG`, `PSTORE_RAM`
and `PSTORE_LAST_KMSG`, and our overlay adds the `ramoops@61600000` node (4 MB: console 1 MB, pmsg
2 MB, record 512 KB, same as stock). **[source]** Earlier versions of this page said the opposite;
that was wrong (it looked only at the base DTB). Whether a log really survives a reset on the
device has not been tested. How to try: the Ubuntu Touch repository's
[testing-on-device.md](https://github.com/Sysrchive/ubuntu-touch-xiaomi-ginkgo/blob/main/docs/testing-on-device.md).

## Virtual terminals and the security module

Both come from the first Lomiri boot on the device.

- **`CONFIG_VT=y`** (without `VT_CONSOLE` and without `FRAMEBUFFER_CONSOLE`; the dummy console
  provides the `tty0` device). `lsc-wrapper` starts `lomiri-system-compositor` with
  `--console-provider=vt`; with no `/dev/tty0` Mir stops with `Failed to find the current VT`.
  Starting the compositor by hand with `--console-provider=none` brought up the wizard
  **[device]**; the kernel option is the cleaner fix and is not tested yet.
- **AppArmor** (`CONFIG_SECURITY_APPARMOR=y`, `CONFIG_SECURITYFS=y`) is compiled in, but it is **not**
  the default. In this tree only one major security module is active: `security_module_enable()`
  in `security/security.c` returns true only for the module named by `CONFIG_DEFAULT_SECURITY` or
  by `security=` **[source]**. SELinux and AppArmor therefore exclude each other here (the "LSM
  stacking" of newer kernels does not exist in 4.14). The default stays `selinux`
  (`CONFIG_DEFAULT_SECURITY_SELINUX=y`), because the vendor's `vndservicemanager` and `keystore`
  need SELinux to be enabled **[device]**. To try AppArmor, boot with `security=apparmor`.
- The code is the mainline 4.14 AppArmor. The UBports porting guide says to cherry-pick the
  AppArmor patches of a 4.14 Halium kernel (it points to the `halium` branch of
  `kdrag0n/proton_zf6`); whether Ubuntu Touch's profiles load and confine without them is untested
  **[hypothesis]**.
- Compile check done offline for `security/`, `security/apparmor`, `drivers/tty/vt`,
  `drivers/video/console` and `arch/arm64/kernel/setup.o` (aarch64 GCC, not the CI toolchain);
  the full link has not been run **[offline]**.


## A console driver is needed for the Droidian initramfs

The Droidian initramfs ends with klibc's `run-init`, which opens `/dev/console` before it
executes the real `init`. With no console driver in the kernel the open fails with `ENODEV`
(`run-init: opening console: No such device`) and the boot stops in the rescue shell. The kernel
log of the second Droidian boot shows the same problem earlier: `Warning: unable to open an
initial console.` **[device]**

`console=ttyMSM0,115200n8` was already on the command line, but `CONFIG_SERIAL_MSM_GENI_CONSOLE`
was off, so it registered nothing. It is now `=y` in `halium/config/halium.config`.

`console=tty0` is not an alternative: `CONFIG_VT_CONSOLE` and fbcon are off on purpose (see the
section above), so `tty0` would not become a console either. That the GENI console fixes
`run-init` is a **[hypothesis]** until tested on the device.

## Bluetooth needs the virtual HCI driver

On Droidian, `bluebinder` connects the Android Bluetooth HAL (running in the container,
`init.svc.vendor.bluetooth-1-0-qti: running`) to BlueZ through `/dev/vhci`. The stock config does not
build the virtual HCI driver, so the service fails in a loop with `Failed to open /dev/vhci device`
(ENODEV, error 19) and no adapter appears **[device]**.

`halium.config` now sets `CONFIG_BT_HCIVHCI=y`. It also enables `CONFIG_BT_RFCOMM`, `CONFIG_BT_BNEP`
and `CONFIG_BT_HIDP`, which the stock config leaves off and BlueZ profiles (hands-free, tethering,
input devices) use. Only `VHCI` is known to be required; the other three are **[hypothesis]** until a
headset, tethering and an input device have been tested.

## Binder nodes for Waydroid

`apt install waydroid` on Droidian stopped with `Binder node "binder" for waydroid not found`
**[device]**. The ginkgo image has `/dev/binderfs` with `binder`, `hwbinder`, `vndbinder` and the
links `/dev/binder`, `/dev/hwbinder`, `/dev/vndbinder` **[device]**, so the nodes the host's Android
container uses are there. What is missing is a second set for Waydroid:

- Droidian's Waydroid (`tools/helpers/drivers.py`, `setupBinderNodes`) only accepts, for a Halium
  vendor, `anbox-binder`, `puddlejumper` or `bonder` (the last entry of its list, plain `binder`, is
  skipped), and the matching `*-vndbinder` and `*-hwbinder` names **[source]**. Its message names the
  plain `binder` whichever of the three fails.
- The kernel creates binderfs nodes from `CONFIG_ANDROID_BINDER_DEVICES`
  (`drivers/android/binderfs.c`), and with `CONFIG_ANDROID_BINDERFS=y` the static devices of that option
  are not created (`binder.c`) **[source]**, which matches the empty `/dev` seen in the initramfs.
- Droidian's `pre-start.sh` mounts binderfs and links every `*binder` node into `/dev` **[source]**.

`halium.config` now sets the option to
`binder,hwbinder,vndbinder,anbox-binder,anbox-hwbinder,anbox-vndbinder`. With that kernel the three
`/dev/anbox-*` nodes exist, `dpkg --configure -a` finishes and the Waydroid container starts **[device]**.
Switching Waydroid on then reboots the whole phone about 50 seconds later with no pstore record **[device]**;
the cause is not known, see `docs/waydroid.md` in the Droidian repository.
