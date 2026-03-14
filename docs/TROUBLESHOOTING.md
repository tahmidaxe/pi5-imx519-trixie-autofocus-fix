# Troubleshooting

## Symptom: `No cameras available!`

Run:

```bash
rpicam-hello --list-cameras
```

If it says `No cameras available!`, check these in order:

1. Confirm the ribbon cable is fully seated on both the Pi and the camera.
2. Confirm the blue side of the ribbon faces the correct direction for your camera and Pi connector.
3. Confirm your boot config contains:

```ini
dtoverlay=imx519,cam0
```

4. Reboot after changing the overlay:

```bash
sudo reboot
```

5. After reboot, inspect kernel logs:

```bash
dmesg | grep -iE 'imx519|ak7375|csi|rp1-cfe'
```

Good signs include:

- `Device found is imx519`
- `Using sensor imx519`

Bad signs include:

- `failed to read chip id`
- `probe with driver imx519 failed`

Those bad signs usually mean:

- cable orientation is wrong
- cable is not fully inserted
- camera is on the wrong connector for your overlay
- the camera module is faulty

## Symptom: camera works, but autofocus does not

Typical broken output looks like this:

```text
Could not set AF_MODE - no AF algorithm
Could not set AF_TRIGGER - no AF algorithm or not Auto
```

That means the sensor and lens are present, but the tuning file being used by libcamera does not contain a valid autofocus block for IMX519.

Check the tuning file path in the logs:

```bash
rpicam-still -n -t 1500 --autofocus-on-capture -o /tmp/test.jpg
```

You want to see:

```text
Using tuning file /usr/share/libcamera/ipa/rpi/pisp/imx519.json
```

If the file loads but autofocus still fails, reinstall the tuned `imx519.json` from this repo.

## Symptom: autofocus script installed, but focus never changes

Check that the lens driver exists:

```bash
media-ctl -p -d /dev/media1 | sed -n '/ak7375/,+2p'
```

You want to see something like:

```text
ak7375 10-000c
device node name /dev/v4l-subdev3
```

Then inspect the lens control:

```bash
v4l2-ctl -d /dev/v4l-subdev3 --all
```

You want to see:

```text
focus_absolute
```

If the `ak7375` lens node is missing, autofocus cannot work. That is a lower-level problem than tuning.

## Symptom: `--lens-position` or AF commands do nothing

That usually means one of these:

1. You are still using a broken IMX519 tuning file without `rpi.af`
2. Another process has the camera open
3. You are testing on a flat scene with no visible depth difference

Stop any process using the camera, then test again:

```bash
ps -ef | grep -E 'rpicam|libcamera'
```

Then rerun:

```bash
rpicam-still -n -t 1500 --autofocus-on-capture -o /tmp/test.jpg
```

And:

```bash
v4l2-ctl -d /dev/v4l-subdev3 --all
```

If `focus_absolute` changes from `0` to another value after capture, the lens moved.

## Symptom: Pi boots, but the camera broke after using Arducam's installer script

Do not run the stock `install_pivariety_pkgs.sh` blindly on Trixie.

Why:

- older revisions assumed `/boot/config.txt`
- older revisions assumed `raspberrypi-kernel`
- older package links may target older kernels or older libcamera packaging

If you already ran it and capture broke:

1. Restore your last good `/boot/firmware/config.txt`
2. Restore your last good `/usr/share/libcamera/ipa/rpi/pisp/imx519.json`
3. Reboot

If you used this repo's installer, you can run:

```bash
./scripts/restore-stock.sh
sudo reboot
```

## Symptom: `failed to acquire camera`

That means another process already owns the camera.

Common causes:

- a parallel `rpicam-*` command
- a preview window left open
- another app using PipeWire or libcamera

Check:

```bash
ps -ef | grep -E 'rpicam|libcamera|pipewire'
```

Stop the conflicting process and rerun the test.

## Symptom: package manager is broken during setup

If `apt` or `dpkg` are interrupted, fix them first:

```bash
sudo dpkg --configure -a
sudo apt -f install
```

If you hit a conffile prompt and want to keep the current file:

```bash
sudo apt-get -o Dpkg::Options::="--force-confold" -y -f install
```

## Symptom: overlay is wrong for your connector

This fix assumes the working Pi 5 mapping found during validation:

```ini
dtoverlay=imx519,cam0
```

If plain `dtoverlay=imx519` gives probe failures like:

```text
failed to read chip id 519
```

but `dtoverlay=imx519,cam0` works, keep the `cam0` form.

## Good validation sequence

Use this sequence when troubleshooting:

```bash
rpicam-hello --list-cameras
media-ctl -p -d /dev/media1 | sed -n '/imx519 10-001a/,+6p;/ak7375/,+2p'
v4l2-ctl -d /dev/v4l-subdev3 --all
rpicam-still -n -t 1500 --autofocus-on-capture -o /tmp/af.jpg
rpicam-vid -n -t 3000 --autofocus-mode continuous -o /tmp/af.h264
```

If all five succeed, the camera stack is in a good state.
