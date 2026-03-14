#!/usr/bin/env bash
set -euo pipefail

echo "=== Camera list"
rpicam-hello --list-cameras

echo
echo "=== Lens node"
media-ctl -p -d /dev/media1 | sed -n '/ak7375/,+2p'

echo
echo "=== Autofocus still"
rpicam-still -n -t 1500 --autofocus-on-capture -o /tmp/imx519_af_verify.jpg
ls -lh /tmp/imx519_af_verify.jpg

echo
echo "=== Lens value after AF"
v4l2-ctl -d /dev/v4l-subdev3 --all | sed -n '1,80p'

echo
echo "=== Continuous AF sample video"
rpicam-vid -n -t 3000 --autofocus-mode continuous -o /tmp/imx519_af_verify.h264
ls -lh /tmp/imx519_af_verify.h264
