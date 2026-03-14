#!/usr/bin/env bash
set -euo pipefail

WORKDIR="${HOME}/pivariety_eval"
BASE="https://github.com/ArduCAM/Arducam-Pivariety-V4L2-Driver/releases/download/install_script"
mkdir -p "${WORKDIR}"
cd "${WORKDIR}"

curl -fsSLo packages.txt "${BASE}/packages.txt"
. ./packages.txt

for key in libcamera_trixie libcamera_apps_trixie imx519_kernel_driver_low_speed; do
    echo "=== ${key}"
    links_file="${package_cfg_names[$key]}"
    url="${package_cfg_download_links[$key]}"
    echo "${url}"
    curl -fsSL "${url}" | tail -n 10
    echo "---"
done
