#!/bin/bash
# GUVENSIZ_LAB agini kapatir, normal Wi-Fi'yi geri getirir.
export LC_ALL=C
[ "$EUID" -eq 0 ] || exec sudo bash "$0" "$@"
D=/run/guvensiz-lab
nmcli con delete guvensiz-lab >/dev/null 2>&1

if [ -d $D ]; then
  for p in hostapd dnsmasq; do
    [ -f $D/$p.pid ] && kill "$(cat $D/$p.pid)" 2>/dev/null
  done
  sleep 1
  if [ -f $D/wl-vardi ]; then
    modprobe -r brcmsmac; modprobe -r bcma; modprobe wl
    sleep 3
  fi
  for y in /sys/class/net/*/phy80211; do
    [ -e "$y" ] && nmcli dev set "$(basename "$(dirname "$y")")" managed yes
  done
  rm -rf $D
fi
echo "GUVENSIZ_LAB kapatildi. Wi-Fi birkac saniyede baglanmazsa laptopu yeniden baslatin."
