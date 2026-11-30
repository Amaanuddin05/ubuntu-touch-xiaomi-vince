#!/bin/sh

# vince: load the vendor SELinux policy before Android starts.
# The kernel boots with SELinux enabled (selinux=1, permissive) but nothing
# loads a policy inside the LXC container. Without one, vndservicemanager
# denies every request ("Unknown class service_manager"), HWC can't register
# display.qservice and the display never comes up.
# Must be a single write: the kernel rejects a policy split across writes.
POLICY=/android/vendor/etc/selinux/precompiled_sepolicy
if [ -e /sys/fs/selinux/load ] && [ ! -e /sys/fs/selinux/class/service_manager ] \
        && [ -f "$POLICY" ]; then
    dd if="$POLICY" of=/sys/fs/selinux/load bs=4M 2>/dev/null \
        || echo "pre-start: failed to load $POLICY" >&2
fi

# ---- stock lxc-android-config pre-start.sh below ----

# These things can be done only of rootfs is writable i.e. is ramdisk.
if [ -w $LXC_ROOTFS_PATH ]; then
    rm $LXC_ROOTFS_PATH/sbin/adbd

    sed -i "/mount_all /d" $LXC_ROOTFS_PATH/init.*.rc
    sed -i "/swapon_all /d" $LXC_ROOTFS_PATH/init.*.rc
    sed -i "/on nonencrypted/d" $LXC_ROOTFS_PATH/init.rc

    # Config snippet scripts
    run-parts /var/lib/lxc/android/pre-start.d || true
fi

# Make sure bind-mount-points are available.
mkdir -p /dev/__properties__ /dev/socket
