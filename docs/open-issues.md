# Open issues (kernel)

| # | Issue | Notes |
| --- | --- | --- |
| 1 | Full `halium/build.sh` and the `build`/`publish` CI jobs have not run yet | `--dtbs-only` is verified; see [building.md](building.md) |
| 2 | Everything after the initrd (rootfs, display, Android container) | the Halium initrd ran on the device **[device]**; the phone then stays on the Redmi logo with no UI; tracked in the Ubuntu Touch repository |
| 3 | Which DT difference makes the bootloader reject a stock-`dtbo` boot is unknown | only "must be a matched pair" is proven; swaps Y1/Y2/Y4 in [bootloader-behavior.md](bootloader-behavior.md) were never run |
| 4 | Size limit of the bootloader unproven | accepted when flashed: up to 15.08 MB; `Image.gz` with Wi-Fi built in and `-O2` will be larger, so this is the first flashed test above that size; see [kernel-config.md](kernel-config.md) |
| 5 | Boot of the `-O2` + built-in Wi-Fi configuration | the 14.4 MB build (size-optimized, Wi-Fi module) started the Halium initrd **[device]**; the current defconfig has not been flashed |
| 6 | pstore/ramoops is configured but untested | `CONFIG_PSTORE_RAM=y`, ramoops node in the overlay **[source]**; nobody has read `/sys/fs/pstore` after a reset yet |
| 7 | Merged device tree never dumped from a running device | the base DTB differs from stock in reserved memory, but our overlay overrides those regions with the Ginkgo values **[source]**; confirm with `/proc/device-tree` |
| 8 | Wi-Fi is untested | driver is built in; needs vendor firmware and config files |
| 9 | The kernel tree was not audited for MIUI 12.5 firmware compatibility | modem, camera and audio blobs from MIUI are untested with this tree |
