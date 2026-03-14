#!/usr/bin/env bash
set -euo pipefail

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

LATEST_CONFIG_BACKUP="$(ls -1t "${CONFIG_FILE}".bak_* 2>/dev/null | head -n 1 || true)"
LATEST_TUNING_BACKUP="$(ls -1t "${TUNING_TARGET}".bak_* 2>/dev/null | head -n 1 || true)"

if [[ -z "${LATEST_CONFIG_BACKUP}" || -z "${LATEST_TUNING_BACKUP}" ]]; then
    echo "Could not find backup files to restore." >&2
    exit 1
fi

need_sudo cp "${LATEST_CONFIG_BACKUP}" "${CONFIG_FILE}"
need_sudo cp "${LATEST_TUNING_BACKUP}" "${TUNING_TARGET}"

echo "Restored:"
echo "  ${LATEST_CONFIG_BACKUP} -> ${CONFIG_FILE}"
echo "  ${LATEST_TUNING_BACKUP} -> ${TUNING_TARGET}"
echo
echo "Reboot the Pi to return to the restored state."
