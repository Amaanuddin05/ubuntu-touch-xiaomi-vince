#!/bin/sh

log() { echo "pre-start: $*" >&2; }

# ---- vince: run the vendor vndservicemanager without SELinux ----
# AppArmor is the major LSM on Ubuntu Touch, so there is no selinuxfs and
# Android 12 vndservicemanager aborts in CHECK(selinux_status_open(true) >= 0).
# Without it HWC never gets display.qservice and the display stays dark.
#
# Fix, independent of the vendor image: mount a tmpfs on the container's
# (empty) /odm, which the vendor linker namespace may load from and whose
# etc/init is parsed after /vendor/etc/init. Put libsestatus_shim.so there and
# an "override" copy of the vendor's vndservicemanager service that preloads it.
SHIM_SRC=
for d in /usr/share/vince-halium/odm /opt/halium-overlay/usr/share/vince-halium/odm; do
    if [ -f "$d/lib64/libsestatus_shim.so" ]; then SHIM_SRC=$d; break; fi
done
ODM="$LXC_ROOTFS_PATH/odm"
VSM_RC=$(grep -l '^service vndservicemanager ' /android/vendor/etc/init/*.rc 2>/dev/null | head -n1)

if [ -e /sys/fs/selinux/status ]; then
    log "SELinux is active, vndservicemanager shim not needed"
elif [ -z "$SHIM_SRC" ] || [ -z "$VSM_RC" ]; then
    log "vndservicemanager shim or vendor rc missing, skipping"
elif mountpoint -q "$ODM"; then
    log "$ODM is already a mount point, leaving it alone"
else
    # The Halium rootfs ships /odm as symlinks into /vendor/odm. Keep them on
    # the tmpfs, but turn the dirs we add to into real dirs whose entries
    # still link to the original targets.
    odm_orig=$(mktemp -d)
    cp -a "$ODM/." "$odm_orig/"
    mount -t tmpfs -o mode=0755,size=1m vince-odm "$ODM"
    cp -a "$odm_orig/." "$ODM/"
    rm -rf "$odm_orig"

    # make_real_dir <dir under $ODM>: replace a symlink with a directory of
    # symlinks to the old target's entries (paths are valid on the host too,
    # since /vendor -> /android/vendor here).
    make_real_dir() {
        if [ -L "$1" ]; then
            target=$(readlink "$1")
            rm "$1"
            mkdir -p "$1"
            for e in "$target"/* ; do
                [ -e "$e" ] && ln -s "$target/$(basename "$e")" "$1/"
            done
        fi
        mkdir -p "$1"
    }
    for d in lib lib64 etc etc/init; do make_real_dir "$ODM/$d"; done
    cp "$SHIM_SRC/lib/libsestatus_shim.so" "$ODM/lib/"
    cp "$SHIM_SRC/lib64/libsestatus_shim.so" "$ODM/lib64/"
    chmod 644 "$ODM/lib/libsestatus_shim.so" "$ODM/lib64/libsestatus_shim.so"

    # Pick the shim matching the binary's ELF class (byte 5: 1=32-bit, 2=64-bit).
    vsm_bin=$(sed -n 's/^service vndservicemanager \([^ ]*\).*/\1/p' "$VSM_RC")
    if [ "$(od -An -tx1 -j4 -N1 "/android$vsm_bin" | tr -d ' ')" = "01" ]; then
        shim=/odm/lib/libsestatus_shim.so
    else
        shim=/odm/lib64/libsestatus_shim.so
    fi

    # Copy the vendor's service block, adding override + LD_PRELOAD.
    awk -v shim="$shim" '
        /^service vndservicemanager / { inblk = 1; print
            print "    override"; print "    setenv LD_PRELOAD " shim; next }
        inblk && /^[^ \t#]/ { inblk = 0 }
        inblk { print }
    ' "$VSM_RC" > "$ODM/etc/init/vince-vndservicemanager.rc"
    chmod 644 "$ODM/etc/init/vince-vndservicemanager.rc"
    log "vndservicemanager will preload $shim"
fi

# ---- vince: SELinux-mode boots only ----
# If the kernel is booted with security=selinux selinux=1 instead, load the
# vendor policy (nothing in the container does). Must be a single write: the
# kernel rejects a policy split across writes.
POLICY=/android/vendor/etc/selinux/precompiled_sepolicy
if [ -e /sys/fs/selinux/load ] && [ ! -e /sys/fs/selinux/class/service_manager ] \
        && [ -f "$POLICY" ]; then
    dd if="$POLICY" of=/sys/fs/selinux/load bs=4M 2>/dev/null \
        || log "failed to load $POLICY"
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
