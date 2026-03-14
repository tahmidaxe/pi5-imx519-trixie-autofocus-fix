# IMX519 Trixie Autofocus Fix for Raspberry Pi 5

This repository packages a working fix for the Arducam IMX519 autofocus camera on Raspberry Pi 5 running Debian Trixie / Raspberry Pi OS Trixie with the PiSP camera stack.

The fix was validated on:

- Raspberry Pi 5
- Debian GNU/Linux 13 Trixie
- Kernel `6.12.47+rpt-rpi-2712`
- `libcamera v0.6.0+rpt20251202`
- `rpicam-apps v1.10.1`
- Arducam IMX519 autofocus module with AK7375 lens driver

## What problem this fixes

On Trixie, many users can get the IMX519 to enumerate and capture images, but autofocus still fails.

Typical broken behavior looks like this:

```text
Could not set AF_MODE - no AF algorithm
Could not set AF_TRIGGER - no AF algorithm or not Auto
Could not set AF_SPEED - no focus algorithm
Could not set AF_RANGE - no focus algorithm
```

That means:

- the camera sensor is detected
- the lens hardware is present
- the camera can capture
- but the IMX519 tuning profile being loaded by libcamera does not include a usable autofocus algorithm block

This repository provides:

- a known-good `imx519.json` tuning file with autofocus enabled
- an install script that backs up the original files before changing anything
- a verification script
- a restore script
- a safe evaluation script for Arducam's `install_pivariety_pkgs.sh` package metadata without actually installing vendor packages

## Quick start

Clone this repository on the Raspberry Pi:

```bash
git clone https://github.com/tahmidaxe/pi5-imx519-trixie-autofocus-fix.git
cd pi5-imx519-trixie-autofocus-fix
```

Run the installer:

```bash
chmod +x scripts/*.sh
./scripts/install-imx519-trixie-af.sh
sudo reboot
```

After reboot, verify autofocus:

```bash
./scripts/verify-imx519-trixie-af.sh
```

## What the installer changes

The installer does only two functional things:

1. It ensures the boot overlay is set to:

```ini
dtoverlay=imx519,cam0
```

2. It installs the tuned IMX519 camera profile to:

```text
/usr/share/libcamera/ipa/rpi/pisp/imx519.json
```

Before doing that, it creates backups of:

- the boot config
- the original IMX519 tuning file

## Files in this repo

- `files/imx519.json`
  - the working tuned IMX519 PiSP profile with autofocus enabled
- `files/boot-config-snippet.txt`
  - the exact overlay line used during validation
- `scripts/install-imx519-trixie-af.sh`
  - installs the tuned profile and the expected overlay, with backups
- `scripts/verify-imx519-trixie-af.sh`
  - verifies camera detection, autofocus still capture, lens node presence, and continuous AF video capture
- `scripts/restore-stock.sh`
  - restores the latest backups created by the installer
- `scripts/evaluate-pivariety-links.sh`
  - safely inspects Arducam package metadata without installing anything
- `docs/TROUBLESHOOTING.md`
  - expanded troubleshooting notes

## Expected preconditions

This fix assumes:

- you are using a Raspberry Pi 5
- the camera is an Arducam IMX519 autofocus module
- the lens driver is AK7375
- your system already has the Raspberry Pi camera stack installed
- your problem is autofocus on Trixie, not basic camera power or ribbon cable damage

This repo is not a generic camera installer for every Raspberry Pi camera module.

## Full install instructions

### 1. Update the system if needed

If your package manager is in a broken state, fix that first:

```bash
sudo dpkg --configure -a
sudo apt -f install
```

If you hit a conffile prompt and want to keep the current file:

```bash
sudo apt-get -o Dpkg::Options::="--force-confold" -y -f install
```

### 2. Clone the repository

```bash
git clone https://github.com/tahmidaxe/pi5-imx519-trixie-autofocus-fix.git
cd pi5-imx519-trixie-autofocus-fix
```

### 3. Make the scripts executable

```bash
chmod +x scripts/*.sh
```

### 4. Run the installer

```bash
./scripts/install-imx519-trixie-af.sh
```

### 5. Reboot

```bash
sudo reboot
```

### 6. Verify autofocus

After reboot:

```bash
./scripts/verify-imx519-trixie-af.sh
```

If everything is working, you should see:

- `rpicam-hello --list-cameras` detecting the IMX519
- an autofocus still saved to `/tmp/imx519_af_verify.jpg`
- a short continuous AF video saved to `/tmp/imx519_af_verify.h264`
- a valid `focus_absolute` control on the `ak7375` lens subdevice

## Manual verification commands

If you want to check each layer manually, use these.

### Confirm the camera is detected

```bash
rpicam-hello --list-cameras
```

Expected:

```text
0 : imx519 [4656x3496 10-bit RGGB]
```

### Confirm the tuning file is the IMX519 PiSP profile

```bash
rpicam-still -n -t 1500 --autofocus-on-capture -o /tmp/test.jpg
```

Look for:

```text
Using tuning file /usr/share/libcamera/ipa/rpi/pisp/imx519.json
```

### Confirm the lens driver exists

```bash
media-ctl -p -d /dev/media1 | sed -n '/ak7375/,+2p'
```

Expected:

```text
ak7375 ... device node name /dev/v4l-subdev3
```

### Confirm the lens control exists

```bash
v4l2-ctl -d /dev/v4l-subdev3 --all
```

Expected:

```text
focus_absolute
```

### Verify autofocus on still capture

```bash
rpicam-still -n -t 1500 --autofocus-on-capture -o /tmp/af.jpg
```

### Verify autofocus on video

```bash
rpicam-vid -n -t 3000 --autofocus-mode continuous -o /tmp/af.h264
```

### Verify autofocus windowing

```bash
rpicam-still -n -t 1500 --autofocus-mode auto --autofocus-window 0.25,0.25,0.5,0.5 -o /tmp/af_window.jpg
```

## How this fix was derived

The working system already had:

- the IMX519 sensor detected
- the AK7375 lens node present in the media graph
- still capture working
- video capture working

The actual failure was in the active `imx519.json` tuning file, which lacked an `rpi.af` algorithm block while other autofocus-capable sensors in the same PiSP stack, such as `imx708` and `ov64a40`, already had one.

The fix used here:

- preserved the Raspberry Pi Trixie PiSP camera stack
- kept the working overlay mapping `dtoverlay=imx519,cam0`
- inserted a valid `rpi.af` block into the IMX519 tuning profile
- validated the result through still autofocus, autofocus-window capture, continuous autofocus video, and reboot persistence

## Why this repo does not run Arducam's installer script directly

Arducam's package metadata is useful, but running the stock `install_pivariety_pkgs.sh` directly on Trixie is not the lowest-risk path.

Reasons:

- older script logic assumes `/boot/config.txt`
- older script logic assumes `raspberrypi-kernel`
- older package links include kernel-specific driver bundles for old kernel families
- replacing working libcamera packages is riskier than fixing the IMX519 tuning file directly

This repo includes `scripts/evaluate-pivariety-links.sh` so you can inspect the currently published Trixie package metadata without installing vendor packages.

Run it with:

```bash
./scripts/evaluate-pivariety-links.sh
```

## Backups and rollback

Every install creates backup files with a timestamp suffix.

To restore the most recent backups:

```bash
./scripts/restore-stock.sh
sudo reboot
```

## Known-good behavior after the fix

On the validated Pi 5 system, the following all worked after the fix:

- `rpicam-hello --list-cameras`
- `rpicam-still --autofocus-on-capture`
- `rpicam-still --autofocus-mode auto --autofocus-window 0.25,0.25,0.5,0.5`
- `rpicam-vid --autofocus-mode continuous`
- `v4l2-ctl -d /dev/v4l-subdev3 --all`

The tuning file loaded after reboot without any extra command-line override.

## Common failure modes

### 1. `No cameras available!`

This is usually:

- ribbon cable orientation
- ribbon cable seating
- wrong CSI connector mapping
- wrong overlay
- a dead camera module

### 2. `failed to read chip id 519`

This usually means:

- the camera is wired but not responding on the bus
- the overlay is probing the wrong connector
- the ribbon cable is not fully inserted

### 3. `no AF algorithm`

This means:

- the camera is visible
- the lens exists
- but the loaded IMX519 tuning file does not contain autofocus support

This repository specifically addresses that case.

### 4. `failed to acquire camera`

This means another process already has the camera open.

Check:

```bash
ps -ef | grep -E 'rpicam|libcamera|pipewire'
```

## Detailed troubleshooting

See:

- [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)

## Notes for maintainers

If a future Trixie or later PiSP package refresh changes the IMX519 tuning schema, the bundled `files/imx519.json` may need to be regenerated from the current system version plus the `rpi.af` block.

The safest maintenance pattern is:

1. start from the current distro-provided `imx519.json`
2. add a known-good autofocus block
3. validate on real hardware
4. only then publish the updated file

## Credit

This repo was assembled from direct validation on a working Raspberry Pi 5 Trixie system with an Arducam IMX519 autofocus camera, plus safe inspection of Arducam's published package metadata.
