# Supported vendor image

This Halium 12 port runs on an Android 12 vendor, not on the stock MIUI
firmware (Android 7.1/8.1, no vendor partition). Treble ROMs for vince use the
`cust` partition as `/vendor`, and the port mounts it from there
(`/dev/mmcblk0p49`, mounted at `/android/vendor`).

The port is developed and tested against exactly this image:

| Field | Value |
|---|---|
| File | `vince-cust-lineage19.1-20220708.img` |
| SHA-256 | `a4109c1782d8ca7d4dfadf2b77a380f334b623b65e20dadf5f17bb3664361388` |
| Size | 872415232 bytes (ext4, volume name `vendor`) |
| Fingerprint | `Xiaomi/vince/vince:12/SQ3A.220705.003/2045:userdebug/release-keys` |
| Build date | 2022-07-08 |
| Security patch | 2022-07-05 |
| Origin | Unofficial LineageOS 19.1 (Android 12L) for vince, or a ROM built on its device tree (vendor sepolicy contains `lineage_*` services) |

Other vendor images may work but are untested. In particular, the udev rules in
`overlay/system/usr/lib/udev/rules.d/70-android.rules` were generated from this
vendor's `ueventd.rc`.

## Getting the image

The image contains proprietary Xiaomi and Qualcomm files and is not included in
this repository. Install it by flashing the Android 12 (LineageOS 19.1 based)
ROM for vince in recovery once, before installing Ubuntu Touch.

To back it up from a phone that already has it, boot to recovery and run:

```bash
adb pull /dev/block/mmcblk0p49 vince-cust-lineage19.1-20220708.img
sha256sum -c vince-cust-lineage19.1-20220708.img.sha256
```

## Installing it

From fastboot:

```bash
fastboot flash cust vince-cust-lineage19.1-20220708.img
```

Then flash `boot.img` and install the Ubuntu Touch rootfs as usual.
