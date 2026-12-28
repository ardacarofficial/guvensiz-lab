#!/bin/bash
# GUVENSIZ_LAB: sifresiz, 2.4 GHz, kanal 6 Wi-Fi agi acar.
export LC_ALL=C
[ "$EUID" -eq 0 ] || exec sudo bash "$0" "$@"

hata() { echo "HATA: $*" >&2; exit 1; }

command -v nmcli >/dev/null || hata "NetworkManager (nmcli) yok."
nmcli -t general status >/dev/null 2>&1 || hata "NetworkManager calismiyor. Dene: sudo systemctl start NetworkManager"
command -v dnsmasq >/dev/null || [ -x /usr/sbin/dnsmasq ] || hata "dnsmasq yok (DHCP icin gerekli). Kur:
  Ubuntu/Debian/Mint: sudo apt install dnsmasq-base
  Fedora:             sudo dnf install dnsmasq
  Arch/CachyOS:       sudo pacman -S dnsmasq"

command -v rfkill >/dev/null && rfkill unblock wifi
nmcli radio wifi on
sleep 2

# Ag acabilen ilk Wi-Fi kartini bul
KART=""
for k in $(nmcli -t -f DEVICE,TYPE dev | awk -F: '$2=="wifi"{print $1}'); do
  if [ "$(nmcli -g WIFI-PROPERTIES.AP dev show "$k")" = "yes" ]; then KART="$k"; break; fi
done
[ -n "$KART" ] || hata "Ag acabilen (AP destekli) Wi-Fi karti bulunamadi."
echo "Wi-Fi karti: $KART (AP destegi var)"

if nmcli -t -f TYPE,STATE dev | grep -q '^ethernet:connected$'; then
  echo "UYARI: Ethernet bagli. Aga baglananlar internete cikabilir, kabloyu cikarin."
fi

nmcli con delete guvensiz-lab >/dev/null 2>&1
nmcli con add type wifi ifname "$KART" con-name guvensiz-lab autoconnect no \
  ssid GUVENSIZ_LAB 802-11-wireless.mode ap 802-11-wireless.band bg \
  802-11-wireless.channel 6 ipv4.method shared >/dev/null || hata "Ag profili olusturulamadi."

if nmcli con up guvensiz-lab; then
  echo
  echo "TAMAM: GUVENSIZ_LAB acildi (sifresiz, 2.4 GHz, kanal 6)."
  echo "Kapatmak icin: bash durdur.sh"
else
  echo "--- Son NetworkManager kayitlari ---"
  journalctl -u NetworkManager -n 25 --no-pager
  hata "Ag acilamadi. Yukaridaki yazilarin fotografini cekin."
fi
