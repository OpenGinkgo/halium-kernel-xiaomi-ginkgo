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

**Status:** confirmed **[device]**: with the patch the phone no longer resets at 14.7 s and stayed up for
338 s until it was powered off. Whether the first MTP instance really comes from the same vendor script is
**[hypothesis]**; the second `mkdir` now fails with an error, as it already did, instead of crashing.

## `skip_initramfs` can be ignored on request

`init/initramfs.c`

**Symptom [device]:** a Droidian boot image (Droidian's initramfs as the ramdisk) panicked 3.9 s
after the kernel started, then the phone reset in a loop:

```
Kernel command line: ... droidian.lvm.prefer ... root=PARTUUID=a5a1014c-... skip_initramfs rootwait ro init=/init ...
Freeing initrd memory: 16452K
Kernel panic - not syncing: VFS: Unable to mount root fs on unknown-block(259,54)
```

**Cause [device] + [source]:** the bootloader appends `skip_initramfs root=PARTUUID=<system partition>
init=/init` to every normal boot (our own command line is only the first part; the Ubuntu Touch
log has the same tail). `populate_rootfs()` then frees the ramdisk and uses the `system`
partition as the root filesystem. The Ubuntu Touch image works with this, because `ubuntu.img` is
an ext4 rootfs flashed to `system` (`mmcblk0p86`, `259:54`). Droidian's rootfs lives in an LVM
volume in `userdata` and needs its initramfs, which the kernel never ran.

**Change:** a new boot parameter `ignore_skip_initramfs`. When it is present, `skip_initramfs`
is ignored and the ramdisk is unpacked as usual. Without the parameter nothing changes, so the
Ubuntu Touch layout keeps working.

**Status:** not yet booted **[hypothesis]**. Check on the device that the log shows the initramfs
running (`Unpacking initramfs`, then Droidian's own messages) instead of the VFS panic.
