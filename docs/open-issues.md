# Open issues (kernel)

| # | Issue | Notes |
| --- | --- | --- |
| 1 | Full `halium/build.sh` and the `build`/`publish` CI jobs | **work [device]**: the published releases boot Ubuntu Touch to Lomiri; see [building.md](building.md) |
| 2 | Userland after the initrd | **works [device]**: Lomiri boots on its own; remaining userland work (audio, camera, Bluetooth, suspend) is tracked in the Ubuntu Touch repository |
| 3 | Which DT difference makes the bootloader reject a stock-`dtbo` boot is unknown | only "must be a matched pair" is proven; swaps Y1/Y2/Y4 in [bootloader-behavior.md](bootloader-behavior.md) were never run |
| 4 | Size limit of the bootloader unproven | the current builds (Wi-Fi built in) are accepted when flashed **[device]**; the real limit is still unknown, see [kernel-config.md](kernel-config.md) |
| 5 | Boot of the `-O2` + built-in Wi-Fi configuration | **works [device]**: current releases boot to Lomiri |
| 6 | pstore/ramoops | works **[device]**: console, oops and panic dumps survive a reset and are archived by `systemd-pstore` |
| 10 | MTP/PTP NULL dereference reset at 14.7 s | **fixed [device]** by the patch in `f_mtp.c`, see [patches.md](patches.md) |
| 7 | Merged device tree never dumped from a running device | the base DTB differs from stock in reserved memory, but our overlay overrides those regions with the Ginkgo values **[source]**; confirm with `/proc/device-tree` |
| 8 | Wi-Fi | **works [device]**: driver built in, vendor firmware from the MIUI vendor partition |
| 9 | The kernel tree was not audited for MIUI 12.5 firmware compatibility | modem, camera and audio blobs from MIUI are untested with this tree |
| 11 | SELinux vs AppArmor | **solved [device]** in userland: with AppArmor active the vendor `vndservicemanager` aborts, so the Ubuntu Touch image runs its own; see the Ubuntu Touch repo, `docs/vndservicemanager-without-selinux.md`. SELinux still works with the vendor policy loaded |
| 12 | `Failed to find the current VT` | **fixed [device]**: `CONFIG_VT=y` (no VT console, no framebuffer console); Lomiri starts |
| 13 | AppArmor vs SELinux | only one is active in this 4.14 tree. `security=apparmor` tested **[device]**: `/sys/kernel/security/lsm` = `capability,apparmor`, click apps run; the default stays SELinux (`CONFIG_DEFAULT_SECURITY_SELINUX`); see [kernel-config.md](kernel-config.md) |

