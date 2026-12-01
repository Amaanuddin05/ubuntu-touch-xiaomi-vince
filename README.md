# Ubuntu Touch for Xiaomi Redmi 5 Plus (vince)

Community port of [Ubuntu Touch](https://ubports.com) 24.04 to the **Xiaomi Redmi 5 Plus** (also sold as Redmi Note 5 in India, codename **vince**), built with the Halium 12 *standalone kernel* method.

> **Status: developer preview.** It boots to Lomiri and most of the hardware works, including the camera. It is not ready for daily use yet: installation is manual, and several features have not been tested. Read the whole page before flashing anything.

| | |
|---|---|
| SoC | Qualcomm Snapdragon 625 (msm8953), 8× Cortex-A53 |
| Ubuntu Touch | 24.04-2.x (Halium 12) |
| Android vendor | Android 12L, LineageOS 19.1 based, on the `cust` partition (see [VENDOR.md](VENDOR.md)) |
| Kernel | Linux 4.9.232 ([Amaanuddin05/android_kernel_xiaomi_vince](https://github.com/Amaanuddin05/android_kernel_xiaomi_vince), branch `halium-12`) |
| Build method | [halium-generic-adaptation-build-tools](https://gitlab.com/ubports/porting/community-ports/halium-generic-adaptation-build-tools) |

## What works

✅ works · ⚠️ works with caveats · ❓ not tested yet · ❌ does not work

| Feature | Status | Notes |
|---|---|---|
| Boot, display, GPU (Lomiri) | ✅ | |
| Touchscreen | ✅ | |
| Rotation (accelerometer) | ✅ | |
| Brightness slider | ✅ | |
| Sleep / wake | ✅ | |
| Battery status / charging | ✅ | |
| Vibration | ✅ | |
| Notification LED | ✅ | Shown while locked |
| Flashlight | ✅ | |
| Apps (AppArmor confinement) | ✅ | |
| Wi-Fi | ✅ | |
| Bluetooth | ✅ | |
| Loudspeaker | ✅ | |
| Headphones + headset mic | ✅ | |
| Built-in microphone | ✅ | |
| Camera preview | ✅ | Rear camera preview confirmed |
| Camera photo / video capture, front camera | ❓ | |
| Modem detection | ✅ | Both SIM slots and IMEI are detected |
| Calls, SMS, mobile data | ❓ | Not tested yet (no SIM available) |
| GPS | ❓ | No fix indoors; needs an outdoor test |
| Earpiece | ❓ | |
| Proximity / light sensor | ❓ | |
| Fingerprint reader | ❓ | |
| Hardware video decoding | ❓ | Video firmware (venus) loads |
| Wi-Fi hotspot, FM radio | ❓ | |
| SSH over USB, ADB (Developer Mode) | ✅ | See [Developer access](#developer-access) |
| MTP file transfer | ⚠️ | See known issues |
| Installer (UBports Installer), OTA updates | ❌ | Not set up yet; install manually |

If you test something marked ❓, please open an issue with the result.

## Known issues

- **Manual install only.** The Ubuntu Touch root filesystem is installed as an image file on `/data` (`/data/rootfs.img`), not on the system partition. There is no UBports Installer support yet.
- **USB mode can come up wrong.** Android's init and Ubuntu Touch's `usb-moded` both configure the USB gadget. Occasionally the phone shows up as an empty "Mass Storage" device instead of USB networking or ADB. Unplug and replug the cable, or reboot.
- **Developer Mode needs a passcode.** Ubuntu Touch disables Developer Mode (and with it SSH/ADB over USB) when the lock-screen passcode is removed.
- **Kernel version.** Newer 4.9.3xx vince kernels (e.g. OctaviOS's, even their official prebuilt build) do not start on this device, so the port uses the 4.9.232 kernel with the newer camera driver ported in. See [Kernel](#kernel).

## Before you start

**Flashing a custom OS can brick your phone and wipes your data. You do this at your own risk.**

You need:

- A Redmi 5 Plus / Redmi Note 5 (India), codename **vince**, with an **unlocked bootloader**.
- A Linux PC with `adb` and `fastboot` (`sudo apt install adb fastboot` on Ubuntu/Debian).
- **OrangeFox** (or TWRP) recovery for vince.
- The **Android 12 vendor image** this port is built against, on the `cust` partition. Easiest is to install the LineageOS 19.1-based Android 12 ROM for vince once, before installing Ubuntu Touch. Details and the exact image are in [VENDOR.md](VENDOR.md).
- About 4 GB free on the phone's internal storage.

**Back up first.** From recovery, back up at least `persist`, `modemst1`, `modemst2` and `fsg` (IMEI and calibration data), plus your personal data. These partitions are unique to your phone and cannot be downloaded again.

## Installing

1. **Install the Android 12 vendor.** Flash the Android 12 ROM in recovery, or flash the `cust` image directly:

   ```bash
   fastboot flash cust vince-cust-lineage19.1-20220708.img
   ```

2. **Get the images.** [Build them](#building) (`boot.img`, `rootfs.img` and `android-rootfs.img` end up in `images/`).

3. **Flash the kernel** from fastboot (hold Power + Volume Down):

   ```bash
   fastboot flash boot images/boot.img
   ```

4. **Copy the root filesystem** from recovery (`fastboot reboot recovery`, or Power + Volume Up):

   ```bash
   adb push images/rootfs.img /data/rootfs.img
   adb push images/android-rootfs.img /data/android-rootfs.img
   adb shell sync
   adb reboot
   ```

5. **First boot** takes a few minutes. Then the Ubuntu Touch welcome wizard starts.

Do not flash `rootfs.img` to the `system` partition: it does not fit, and the port expects it on `/data`.

## Developer access

While the port is in development, USB networking ("rescue mode") is enabled by default. Connect the USB cable and run:

```bash
ssh -p 8022 phablet@10.15.19.82
```

For ADB instead, set a lock-screen passcode, then enable **System Settings → About → Developer Mode** and replug the cable:

```bash
adb shell
```

## Building

On Ubuntu 22.04 or newer (x86_64) with the [Halium build dependencies](https://docs.ubports.com/en/latest/porting/build_and_boot/standalone_kernel_build.html) installed:

```bash
git clone https://github.com/Amaanuddin05/ubuntu-touch-xiaomi-vince.git
cd ubuntu-touch-xiaomi-vince
./build.sh -b workdir                                   # kernel + boot image
./build/prepare-fake-ota.sh out/device_vince.tar.xz ota # download Ubuntu Touch rootfs
./build/system-image-from-ota.sh ota/ubuntu_command images   # needs sudo
```

`build.sh` clones the build tools into `build/`, downloads the kernel and the toolchain (clang r416183b with GNU binutils) into `workdir/`, and writes the boot image to `workdir/tmp/partitions/boot.img`. Copy it to `images/` before flashing. The last command creates `images/rootfs.img` and `images/android-rootfs.img`.

## Kernel

[Amaanuddin05/android_kernel_xiaomi_vince](https://github.com/Amaanuddin05/android_kernel_xiaomi_vince), branch `halium-12`, is [starlight5234's 4.9.232 vince kernel](https://github.com/starlight5234/android_kernel_xiaomi_vince) plus these changes for Ubuntu Touch:

| Change | Why |
|---|---|
| `halium_vince_defconfig` | Halium/systemd/LXC options, AppArmor as the major LSM, Bluetooth for bluebinder |
| AppArmor from Ubuntu 4.10 (zesty), backported by Alfred Neumayer, plus a clang fix | App confinement in Ubuntu Touch |
| binder: deliver transactions without a security context when no LSM provides one | Android 12 services under AppArmor instead of SELinux |
| firmware_class: search Android firmware paths, read with kernel credentials | Wi-Fi, modem, audio DSP and video firmware live on Android partitions |
| tas2557: retry firmware load | Loudspeaker amplifier firmware is only available after the vendor partition is mounted |
| f_mtp, audit build fixes | Build fixes for this configuration |
| Non-legacy `camera_v2` driver from [OctaviOS-Devices/kernel_xiaomi_vince](https://github.com/OctaviOS-Devices/kernel_xiaomi_vince) | Matches the Android 12 vendor's camera blobs |
| ISPIF IRQ enable/disable balance fix | Ubuntu Touch probes the camera device nodes at startup. Each probe disabled the ISPIF interrupt once more, so the camera never produced frames ("VFE0 reset wait timeout") |

## How this port differs from a stock Halium 12 port

- **AppArmor instead of SELinux.** Android 12's `vndservicemanager` aborts without SELinux. [`pre-start.sh`](overlay/system/var/lib/lxc/android/pre-start.sh) mounts a tmpfs on the container's `/odm` and preloads a small libselinux shim ([`selinux-shim/`](selinux-shim)) into it.
- **Overlay files** under [`overlay/system`](overlay/system) adjust udev permissions (numeric Android IDs), audio routing for both microphones, the flashlight, oFono's binder plugin and the Bluetooth start order.
- **Device settings** for Lomiri are in [`halium.yaml`](overlay/system/etc/deviceinfo/devices/halium.yaml) and [`android.conf`](overlay/system/etc/ubuntu-touch-session.d/android.conf).

## Credits

- [UBports](https://ubports.com) and [Halium](https://halium.org) for Ubuntu Touch, the build tools and the porting guide
- [starlight5234](https://github.com/starlight5234) for the vince kernel this port is based on
- Alfred Neumayer for the AppArmor backport to 4.9
- [OctaviOS-Devices](https://github.com/OctaviOS-Devices) for the vince camera driver
- The LineageOS vince maintainers for the Android 12 device tree and vendor
- Volla's Halium 12 reference port, used as the starting template

## Contributing

Issues and pull requests are welcome, especially test results for features marked ❓.
