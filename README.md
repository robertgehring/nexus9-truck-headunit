# Nexus 9 truck head unit

Turning an old HTC Nexus 9 tablet into an Android Auto screen for an old
infotainmentless car, powered from the car 12v and behaving like a factory
head unit: on with the ignition, off (and not draining) when parked.

This repo holds the notes, scripts and small fixes. The kernel changes
live in a separate fork:

**Kernel:** <https://github.com/robertgehring/ElementalX-N9/tree/ycable-otg-charging>

## What it's for

| Item        | Details                                                        |
|-------------|----------------------------------------------------------------|
| Tablet      | HTC Nexus 9, Wi-Fi model (codename `flounder`)                 |
| Android     | Stock 7.1.1, build N9F27M, bootloader unlocked                 |
| Kernel base | ElementalX-N9 by flar2, branch `ElementalX-5.00` (Nougat)      |
| Root        | Magisk                                                         |
| Head unit   | Open Headunit (formerly Headunit Revived)                      |
| Accessory   | Wireless Android Auto USB dongle                               |
| Cable       | Micro-USB OTG Y-cable (one leg to the dongle, one to 5 V power) |

Nothing here has been tested on any other tablet, Android version or
the LTE Nexus 9.

## Disclaimer

**Use at your own risk.** Everything here is shared as-is, with no
warranty of any kind and no promise of support.

- Unlocking the bootloader **erases everything on the tablet**.
- Rooting, flashing boot images and editing system partitions can leave
  a device unable to boot ("bricked") or damage it. You are responsible
  for your own hardware, data and vehicle.
- Wiring anything into a vehicle's electrical system is at your own
  risk. Use a fused supply and a proper 12 V to USB converter.
- Don't operate the screen while driving, and follow your local laws on
  screens in vehicles. Mount the tablet so it can't come loose, and keep
  it out of airbag deployment areas.
- The prebuilt files are made for one tablet and one Android build
  (below). On anything else they may not boot.
- Not affiliated with or endorsed by Google, HTC, Ford, or the
  ElementalX, Magisk or Open Headunit projects. Android and Android Auto
  are trademarks of Google LLC.

See [LICENSE](LICENSE) for the full terms.

## The problem

The Nexus 9 has one micro-USB port. To host a USB accessory *and*
charge at the same time you need an OTG Y-cable, and the stock kernel
handles that badly for a vehicle:

1. **Slow charging.** Y-cable charging was capped at 1.2 A.
2. **Battery drain when parked.** When Y-cable power went away, the
   tablet switched on its own 5 V output and powered the dongle from
   its battery (about 1.75 A drain), all night.
3. **No recovery.** When power came back, the tablet stayed stuck
   supplying 5 V instead of charging, until the cable was replugged.
4. **Android didn't know it was charging.** The battery filled, but
   Android reported "not charging", so *Stay awake* and anything
   triggered by power never worked.
5. **A USB permission pop-up on every start**, which stalled Android Auto.
6. **The screen never turned off** after power was lost.
7. **The tablet never slept**, for two separate reasons (below).

## The fixes

| # | Problem                         | Fix                                              | Where                     |
|---|---------------------------------|--------------------------------------------------|---------------------------|
| 1 | Slow charging                   | Y-cable current raised to 1.5 A; fast charge on by default | Kernel             |
| 2 | Drain when parked               | `ycable_no_boost`: never supply 5 V from the battery | Kernel                |
| 3 | No recovery                     | Restart charging when Y-cable power returns      | Kernel                    |
| 4 | "Not charging"                  | Report Y-cable power to Android as AC            | Kernel                    |
| 5 | USB pop-up                      | Framework overlay disables the dialog            | `overlay/`                |
| 6 | Screen stays on                 | Script turns it off 30 s after power loss        | `scripts/autosleep.sh`    |
| 7 | Never sleeps                    | Two settings changes                             | "Settings" below          |

### Result

- **Ignition on:** tablet wakes at once, the dongle powers up, Android
  Auto starts by itself, the tablet charges.
- **Ignition off:** the dongle loses power, the screen turns off after
  30 seconds, and the tablet goes into deep sleep.

## Quick install (prebuilt files)

If your tablet matches exactly (Nexus 9 **Wi-Fi**, stock Android 7.1.1
build **N9F27M**), you can skip building. The
[Releases page](https://github.com/robertgehring/nexus9-truck-headunit/releases)
has:

| File                                  | What it is                                                                 |
|---------------------------------------|----------------------------------------------------------------------------|
| `boot-ycable-N9F27M.img`              | Patched kernel with the stock N9F27M ramdisk. Not rooted. **Recommended:** patch it with your own Magisk app. |
| `boot-ycable-N9F27M-magisk-31.1.img`  | The same image, already patched with Magisk 31.1. Install the Magisk 31.1 app after flashing. |
| `UsbNoPrompt.apk`                     | The USB permission overlay, built against the N9F27M framework.            |
| `SHA256SUMS.txt`                      | Checksums, to confirm the downloads are intact.                            |

Steps:

1. Unlock the bootloader with `fastboot oem unlock`. **This erases the tablet.**
2. Download Google's factory image for N9F27M and keep its `boot.img`.
   It's your undo.
3. Patch `boot-ycable-N9F27M.img` in the Magisk app (step 3 under
   "Installing" below), or use the pre-patched Magisk image.
4. Try it with `fastboot boot`, run the checks in step 5 under
   "Installing", then make it permanent with `fastboot flash boot`.
5. Install the overlay: follow section 2 from "Install, in a root
   shell", using `UsbNoPrompt.apk` from the release (skip the build).
6. Install the screen-off script (section 3) and change the settings
   (section 4).

## 1. Kernel

Four commits on top of `ElementalX-5.00`:

| File                                   | Change                                                  |
|----------------------------------------|---------------------------------------------------------|
| `scripts/dtc/dtc-lexer.lex.c_shipped`  | Build fix for modern host compilers (no effect on the kernel) |
| `drivers/power/fastcharge.c`           | `force_fast_charge` defaults to on                      |
| `drivers/usb/phy/tegra-otg.c`          | 1.5 A Y-cable current; `ycable_no_boost`; resume charging |
| `drivers/power/power_supply_extcon.c`  | Y-cable power is reported to Android as AC              |

Each change is commented in the code, and each commit message explains why.

**Side effect of `ycable_no_boost`:** OTG accessories with no power of
their own (a plain USB stick on a plain OTG cable) will not work. To get
stock behaviour back without rebuilding:

```
echo N > /sys/module/tegra_otg/parameters/ycable_no_boost
```

### Building (Linux or WSL, x86-64)

Needs Google's prebuilt `aarch64-linux-android-4.9` GCC toolchain.

```
git clone -b ycable-otg-charging https://github.com/robertgehring/ElementalX-N9.git
cd ElementalX-N9
export ARCH=arm64
export CROSS_COMPILE=/path/to/aarch64-linux-android-4.9/bin/aarch64-linux-android-
make elementalx_defconfig
make -j4
```

The result is `arch/arm64/boot/Image.gz-dtb`.

If GCC crashes at random places ("internal compiler error: Segmentation
fault"), the machine is short on memory: restart WSL (`wsl --shutdown`)
and run `make` again with `-j2`.

### Installing

1. Get the stock `boot.img` for build N9F27M (from Google's factory or
   OTA image). **Keep it: it is the undo.**
2. Unpack it with [Android Image Kitchen](https://xdaforums.com/t/tool-android-image-kitchen-unpack-repack-kernel-ramdisk-win-android-linux-mac.2073775/) (AIK), replace the boot.img-kernel file in
   `split_img` with the new `Image.gz-dtb`, aka rename Image.gz-dtb to boot.img-kernel, then repack.
3. Patch the repacked image in the Magisk app.
	a. > .\adb.exe push image-new.img /sdcard/Download/
	b. In Magisk, choose Install → Select and Patch a File → image-new.img. Then:
	c. .\adb.exe shell ls -t /sdcard/Download/
	d. .\adb.exe pull /sdcard/Download/magisk_patched-XXXXX.img
4. Try it without installing (a reboot undoes this):
   ```
   adb reboot bootloader
   fastboot boot magisk_patched-XXXXX.img
   ```
5. Check, in a root shell, with the charger and Y-cable connected:
   ```
   uname -v
   cat /sys/module/tegra_otg/parameters/ycable_no_boost     # Y
   dmesg | grep -iE "registration failed|Y cable"           # "Y cable charging detected"
   dumpsys battery | grep -iE "powered|status"              # AC powered: true, status: 2
   DOES NOT WORK ON LAPTOP POWER, MUST BE A WALL OUTLET/12v Charger
   ```
6. Make it permanent: `fastboot flash boot magisk_patched-XXXXX.img`

Notes: the Nexus 9 bootloader unlocks with `fastboot oem unlock` (not
`flashing unlock`). Newer fastboot versions print a harmless
"Fetching super ... FAILED" line when flashing.

## 2. USB permission overlay

Android 7 forgets USB device permission every time the device
disconnects, so the "Allow Open Headunit to access this USB device?"
dialog comes back on every start. The overlay in `overlay/` sets the
framework switch `config_disableUsbPermissionDialogs` to true.

**Side effect:** any app can use any USB device without asking.

Build (Linux or WSL):

```
adb pull /system/framework/framework-res.apk
cd overlay
./build.sh ../framework-res.apk
adb push UsbNoPrompt.apk /sdcard/Download/
```

Install, in a root shell. A Magisk module does **not** work for this on
the Nexus 9, because `/vendor` is its own partition with no `overlay`
folder and Magisk cannot create one. First confirm `/vendor` is not
verity-protected (`grep vendor /fstab.flounder` must not show `verify`),
then:

```
adb shell
su
mount -o rw,remount /vendor
mkdir /vendor/overlay
cp /sdcard/Download/UsbNoPrompt.apk /vendor/overlay/
chmod 755 /vendor/overlay
chmod 644 /vendor/overlay/UsbNoPrompt.apk
restorecon -R /vendor/overlay
mount -o ro,remount /vendor
reboot
exit
exit
```

Check after the reboot: `pm list packages | grep usbnoprompt`.

In Open Headunit, tick "use by default for this USB device" once so
Android launches it when the dongle appears.

## 3. Screen-off script

Open Headunit keeps the screen on while it is in front, which overrides
Android's screen timeout. `scripts/autosleep.sh` turns the screen off
30 seconds after power is lost, unless the screen is being touched.

```
adb push scripts/autosleep.sh /sdcard/Download/
```
Root shell:
```
adb shell
su
mkdir -p /data/adb/service.d
cp /sdcard/Download/autosleep.sh /data/adb/service.d/
chmod 755 /data/adb/service.d/autosleep.sh
reboot
```

Magisk runs every script in `service.d` at each boot. It is not a Magisk
module, so it does not appear in the app's Modules list. To check that it
is running (root shell):

```
grep -l 'autoslee[p]' /proc/[0-9]*/cmdline 2>/dev/null
```

One `/proc/<number>/cmdline` line means it is running. (`ps | grep
autosleep` finds nothing on Android 7, because `ps` lists it as `sh`.)

## 4. Settings

| Setting                                         | Value            | Why                                           |
|-------------------------------------------------|------------------|-----------------------------------------------|
| Developer options > Stay awake                  | On               | Screen stays on while powered                 |
| Display > Sleep                                 | 30 seconds       | Fallback timeout                              |
| Security > Screen lock                          | None             | Wakes straight into Android Auto              |
| Location (tablet)                               | Off              | See below                                     |
| Open Headunit location permission               | Revoked          | See below                                     |
| ADB over Wi-Fi                                  | Off              | See below                                     |

Two things stopped the tablet from sleeping:

- **GPS.** Open Headunit requested a GPS fix every second, which held
  the tablet awake permanently. Android Auto uses the phone's GPS, so
  the tablet's is not needed.  Disable this in OpenHeadunit as well.
- **ADB over Wi-Fi.** With it left on (`persist.adb.tcp.port`), the
  tablet woke about every 1.3 seconds: roughly 450 sleep/wake cycles in
  10 minutes, against 4 with it off. Turn it on only when needed, from
  a USB connection, with `adb tcpip 5555`; that lasts until the next reboot.

## Hardware notes

- Power the Y-cable **before** it is connected to the tablet. If the
  tablet sees the accessory first it falls back to slow USB charging.
  In a vehicle this happens naturally.
- Use a supply that can deliver 3 A and a short, thick Y-cable. On a
  1.5 A charger the tablet reported "input limited" with the dongle
  attached and charged at only 0.4 to 0.7 A.
- ElementalX enables double-tap-to-wake. If the battery drops overnight,
  turn it off: `echo 0 > /sys/android_touch/doubletap2wake`.

See [docs/charger-registers.md](docs/charger-registers.md) for how to
read the charger chip and the bench measurements.

## Undo

| To remove           | Do this                                                              |
|---------------------|----------------------------------------------------------------------|
| Kernel              | `fastboot flash boot` the stock `boot.img`                           |
| USB overlay         | Remount `/vendor` read-write, delete `/vendor/overlay`, reboot       |
| Screen-off script   | Delete `/data/adb/service.d/autosleep.sh`, reboot                    |

## Licence and credits

- This repo (notes, scripts, overlay source) is under the
  [MIT licence](LICENSE).

- ElementalX-N9 kernel by flar2 (GPL-2.0). The fork keeps that licence,
  and its source is the `ycable-otg-charging` branch linked above.
- Android Image Kitchen by osm0sis, from its [XDA thread](https://xdaforums.com/t/tool-android-image-kitchen-unpack-repack-kernel-ramdisk-win-android-linux-mac.2073775/).
- Magisk by topjohnwu (GPL-3.0), source at <https://github.com/topjohnwu/Magisk>.
- Open Headunit (formerly Headunit Revived), the Android Auto receiver app.
- Developed with the help of Claude (Anthropic's AI assistant), which wrote much of the code and documentation. Every change was built and tested by me on a real Nexus 9.
