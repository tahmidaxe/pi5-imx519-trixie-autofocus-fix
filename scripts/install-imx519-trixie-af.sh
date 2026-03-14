#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
TUNING_SOURCE="${REPO_ROOT}/files/imx519.json"
DATE_TAG="$(date +%F-%H%M%S)"

if [[ ! -f "${TUNING_SOURCE}" ]]; then
    echo "Missing tuning file: ${TUNING_SOURCE}" >&2
    exit 1
fi

need_sudo() {
    if [[ "${EUID}" -ne 0 ]]; then
        sudo "$@"
    else
        "$@"
    fi
}

CONFIG_FILE="/boot/firmware/config.txt"
if [[ ! -f "${CONFIG_FILE}" && -f /boot/config.txt ]]; then
    CONFIG_FILE="/boot/config.txt"
fi

TUNING_TARGET="/usr/share/libcamera/ipa/rpi/pisp/imx519.json"
if [[ ! -f "${TUNING_TARGET}" ]]; then
    echo "Target tuning file not found: ${TUNING_TARGET}" >&2
    echo "This script is intended for Raspberry Pi OS / Debian Trixie on a Pi 5 using the PiSP pipeline." >&2
    exit 1
fi

echo "Using boot config: ${CONFIG_FILE}"
echo "Using tuning target: ${TUNING_TARGET}"

need_sudo cp "${CONFIG_FILE}" "${CONFIG_FILE}.bak_${DATE_TAG}"
need_sudo cp "${TUNING_TARGET}" "${TUNING_TARGET}.bak_${DATE_TAG}"

if need_sudo grep -q '^dtoverlay=imx519,cam0$' "${CONFIG_FILE}"; then
    echo "Boot config already contains dtoverlay=imx519,cam0"
else
    if need_sudo grep -q '^dtoverlay=imx519' "${CONFIG_FILE}"; then
        need_sudo sed -i 's/^dtoverlay=imx519.*/dtoverlay=imx519,cam0/' "${CONFIG_FILE}"
    else
        printf '\n# IMX519 camera\ndtoverlay=imx519,cam0\n' | need_sudo tee -a "${CONFIG_FILE}" > /dev/null
    fi
    echo "Updated ${CONFIG_FILE} with dtoverlay=imx519,cam0"
fi

need_sudo install -m 0644 "${TUNING_SOURCE}" "${TUNING_TARGET}"
echo "Installed tuned IMX519 profile to ${TUNING_TARGET}"

echo
echo "Backups:"
echo "  ${CONFIG_FILE}.bak_${DATE_TAG}"
echo "  ${TUNING_TARGET}.bak_${DATE_TAG}"
echo
echo "Reboot is required for the overlay change if this is the first time you are enabling the camera."
echo "Run:"
echo "  sudo reboot"
