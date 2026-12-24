# Patches on top of LineageOS lineage-18.1

Changes to the kernel source that are not part of the defconfig. Each one lists its evidence.

## USB gadget: MTP/PTP NULL dereference

`drivers/usb/gadget/function/f_mtp.c`

**Symptom [device]:** the phone reset about 14.7 s after boot, every time, once Android `init`
(in the Halium LXC container) ran the vendor `init.qcom.usb.rc`:

```
mtp gadget driver failed to initialize
Error setting MTP
init: Command 'mkdir /config/usb_gadget/g1/functions/mtp.gs0' ... Device or resource busy
Internal error: Accessing user space memory outside uaccess.h routines: 96000045 [#1] PREEMPT SMP
pc : __mutex_init+0x4/0x1c
lr : alloc_inst_mtp_ptp+0x1e8/0x2bc
Kernel panic - not syncing: Fatal exception
```

**Cause [source]:** `__mtp_setup()` registers a fixed misc device and the global `_mtp_dev`. A second
instance fails in `misc_register()` and its error path sets `_mtp_dev = NULL`, although the first
instance is alive. The following PTP instance (`alloc_inst_mtp_ptp(false)`) then copies the NULL
pointer and calls `mutex_init(&fi_mtp->dev->read_mutex)`.

**Change:**

1. `__mtp_setup()` returns `-EBUSY` at once when `_mtp_dev` already exists, so the error path can
   no longer clear it.
2. `alloc_inst_mtp_ptp(false)` returns `-ENODEV` if there is no MTP device to share.

**Status:** reviewed and built only by reading; not compiled here and not booted yet. The kernel CI
build compiles it. Whether the first MTP instance really comes from the same vendor script is
**[hypothesis]**. With the patch the second `mkdir` fails with an error, as it already did, and
the phone no longer resets there.
