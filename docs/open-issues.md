# Open issues (kernel)

| # | Issue | Notes |
| --- | --- | --- |
| 1 | Full `halium/build.sh` and the `build`/`publish` CI jobs have not run yet | `--dtbs-only` is verified; see [building.md](building.md) |
| 2 | The initrd starting on the device is not confirmed | requires a `boot.img` built from a release; tracked in the Ubuntu Touch repository |
| 3 | Which DT difference makes the bootloader reject a stock-`dtbo` boot is unknown | only "must be a matched pair" is proven; swaps Y1/Y2/Y4 in [bootloader-behavior.md](bootloader-behavior.md) were never run |
| 4 | Size limit of the bootloader unproven | kernel is 14.4 MB (zopfli), stock 15.0 MB; larger images were rejected for DTB reasons, so no limit was ever shown |
| 5 | `slim.config` is not required for boot | kept because the accepted images were built with it; re-test without it |
| 6 | No `CONFIG_PSTORE`/ramoops | a hang leaves no post-mortem log; the stock DTB has `ramoops@61600000` |
| 7 | Reserved-memory map differs from stock | ADSP 0x2200000 vs 0x1e00000, ips_fw/ipa_gsi/gpu at +0x400000; may matter for modem and GPU |
| 8 | Wi-Fi module (`wlan.ko`) is not packaged | vermagic must match this kernel |
| 9 | The kernel tree was not audited for MIUI 12.5 firmware compatibility | modem, camera and audio blobs from MIUI are untested with this tree |
