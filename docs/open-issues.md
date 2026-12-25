# Open issues (kernel)

| # | Issue | Notes |
| --- | --- | --- |
| 1 | Full `halium/build.sh` and the `build`/`publish` CI jobs have not run yet | `--dtbs-only` is verified; see [building.md](building.md) |
| 2 | Everything after the initrd (rootfs, display, Android container) | the Halium initrd ran on the device **[device]**; the phone then stays on the Redmi logo with no UI; tracked in the Ubuntu Touch repository |
| 3 | Which DT difference makes the bootloader reject a stock-`dtbo` boot is unknown | only "must be a matched pair" is proven; swaps Y1/Y2/Y4 in [bootloader-behavior.md](bootloader-behavior.md) were never run |
| 4 | Size limit of the bootloader unproven | accepted when flashed: up to 15.08 MB; `Image.gz` with Wi-Fi built in and `-O2` will be larger, so this is the first flashed test above that size; see [kernel-config.md](kernel-config.md) |
| 5 | Boot of the `-O2` + built-in Wi-Fi configuration | the 14.4 MB build (size-optimized, Wi-Fi module) started the Halium initrd **[device]**; the current defconfig has not been flashed |
| 6 | pstore/ramoops | works **[device]**: console, oops and panic dumps survive a reset and are archived by `systemd-pstore` |
| 10 | MTP/PTP NULL dereference reset at 14.7 s | **fixed [device]** by the patch in `f_mtp.c`, see [patches.md](patches.md) |
| 7 | Merged device tree never dumped from a running device | the base DTB differs from stock in reserved memory, but our overlay overrides those regions with the Ginkgo values **[source]**; confirm with `/proc/device-tree` |
| 8 | Wi-Fi is untested | driver is built in; needs vendor firmware and config files |
| 9 | The kernel tree was not audited for MIUI 12.5 firmware compatibility | modem, camera and audio blobs from MIUI are untested with this tree |
| 11 | SELinux: no policy in the Android container | with no policy `vndservicemanager` denies every request; with `selinux=0` it aborts **[device]**; loading the vendor `precompiled_sepolicy` into the running kernel (permissive) makes the composer register **[device]**. The Ubuntu Touch image now does this at boot (untested). The `selinux=` boot parameter stays available; see the Ubuntu Touch repo, `docs/first-userland-boot.md` |
| 12 | `Failed to find the current VT` | no `CONFIG_VT`, so no `/dev/tty0`; `CONFIG_VT=y` added, untested on the device |
| 13 | AppArmor vs SELinux | only one is active in this 4.14 tree; AppArmor is needed by Ubuntu Touch (click apps), SELinux by the vendor's `vndservicemanager`/`keystore`; see [kernel-config.md](kernel-config.md) |

