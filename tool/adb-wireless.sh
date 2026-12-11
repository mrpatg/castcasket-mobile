#!/usr/bin/env bash
# Connects adb to an Android 11+ phone over Wi-Fi without a USB cable.
#
# First time only:   ./tool/adb-wireless.sh pair
# Every session:     ./tool/adb-wireless.sh            (auto-discovers via mDNS)
#               or   ./tool/adb-wireless.sh 192.168.1.50:41235
set -euo pipefail

if ! command -v adb >/dev/null; then
  echo "adb not found. Add \$ANDROID_HOME/platform-tools to PATH (see docs/SETUP.md)." >&2
  exit 1
fi

if [[ "${1:-}" == "pair" ]]; then
  echo "On the phone: Settings > Developer options > Wireless debugging >"
  echo "'Pair device with pairing code'. Enter what it shows."
  read -rp "Pairing IP:port (e.g. 192.168.1.50:37099): " addr
  read -rp "Six-digit code: " code
  adb pair "$addr" "$code"
  echo "Paired. Now run: ./tool/adb-wireless.sh"
  exit 0
fi

if [[ -n "${1:-}" ]]; then
  adb connect "$1"
else
  # Paired phones advertise _adb-tls-connect._tcp; pick the first one.
  target=$(adb mdns services 2>/dev/null | awk '/_adb-tls-connect/ {print $NF; exit}')
  if [[ -z "$target" ]]; then
    echo "No phone found via mDNS. Pass the IP:port shown under 'Wireless debugging'," >&2
    echo "e.g. ./tool/adb-wireless.sh 192.168.1.50:41235" >&2
    exit 1
  fi
  adb connect "$target"
fi
adb devices -l
