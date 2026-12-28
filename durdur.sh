#!/bin/bash
# GUVENSIZ_LAB agini kapatir ve profilini siler.
export LC_ALL=C
[ "$EUID" -eq 0 ] || exec sudo bash "$0" "$@"
if nmcli con delete guvensiz-lab; then
  echo "GUVENSIZ_LAB kapatildi. Normal Wi-Fi'niza yeniden baglanabilirsiniz."
else
  echo "Ag zaten kapali."
fi
