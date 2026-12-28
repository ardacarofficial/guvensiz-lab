#!/bin/bash
# Broadcom BCM4313 gibi "wl" suruculu kartlar icin GUVENSIZ_LAB agini hostapd ile acar.
# Surucu degisikligi gecicidir: durdur.sh ya da yeniden baslatma eski haline dondurur.
export LC_ALL=C
[ "$EUID" -eq 0 ] || exec sudo bash "$0" "$@"
KLASOR="$(cd "$(dirname "$0")" && pwd)"
D=/run/guvensiz-lab

hata() { echo "HATA: $*" >&2; exit 1; }

# 1) Eksik programlar (internet gerekir, surucu degismeden once)
EKSIK=""
command -v hostapd >/dev/null || EKSIK="$EKSIK hostapd"
command -v iw >/dev/null || EKSIK="$EKSIK iw"
command -v dnsmasq >/dev/null || EKSIK="$EKSIK dnsmasq-base"
if [ -n "$EKSIK" ]; then
  echo "Kuruluyor:$EKSIK"
  apt-get update; apt-get install -y $EKSIK || hata "Kurulamadi. Internet bagli mi?"
fi
systemctl stop hostapd 2>/dev/null
modinfo brcmsmac >/dev/null 2>&1 || hata "brcmsmac surucusu yok."

# 2) Onceki denemeyi temizle, surucuyu degistir
nmcli con delete guvensiz-lab >/dev/null 2>&1
[ -f $D/hostapd.pid ] && kill "$(cat $D/hostapd.pid)" 2>/dev/null
[ -f $D/dnsmasq.pid ] && kill "$(cat $D/dnsmasq.pid)" 2>/dev/null
mkdir -p $D
rm -f $D/*.pid
modinfo wl >/dev/null 2>&1 && touch $D/wl-vardi
if lsmod | grep -q '^wl '; then
  echo "Surucu degistiriliyor (internet kesilecek)..."
  modprobe -r wl || hata "wl surucusu kaldirilamadi."
fi
modprobe bcma; modprobe brcmsmac
sleep 5

KART=""
for y in /sys/class/net/*/phy80211; do
  [ -e "$y" ] && KART="$(basename "$(dirname "$y")")" && break
done

basarisiz() {
  echo "--- hostapd ---"; cat $D/hostapd.log 2>/dev/null
  echo "--- cekirdek ---"; dmesg | grep -i -E 'brcm|bcma|wlp|wlan' | tail -20
  echo "--- kart ---"; iw list | grep -A 10 'Supported interface modes'; iw list | grep -E '24(12|37|62)'
  echo "Eski Wi-Fi geri getiriliyor..."
  bash "$KLASOR/durdur.sh"
  hata "$1 Bu ciktinin tamamini gonderin."
}
[ -n "$KART" ] || basarisiz "Wi-Fi karti gorunmuyor."
echo "Wi-Fi karti: $KART"

# 3) Karti NetworkManager'dan al, agi ac
nmcli radio wifi on
nmcli dev set "$KART" managed no
command -v rfkill >/dev/null && rfkill unblock wifi
sleep 2
ip addr flush dev "$KART"

cat > $D/hostapd.conf <<CONF
interface=$KART
driver=nl80211
ssid=GUVENSIZ_LAB
hw_mode=g
channel=6
auth_algs=1
wpa=0
ignore_broadcast_ssid=0
macaddr_acl=0
ap_isolate=0
CONF

setsid stdbuf -oL hostapd $D/hostapd.conf >$D/hostapd.log 2>&1 </dev/null &
PID=$!
echo $PID >$D/hostapd.pid
for _ in $(seq 20); do
  grep -q 'AP-ENABLED' $D/hostapd.log && break
  kill -0 $PID 2>/dev/null || break
  sleep 1
done
grep -q 'AP-ENABLED' $D/hostapd.log && kill -0 $PID 2>/dev/null || basarisiz "Ag acilamadi."

# 4) DHCP (yonlendirme yok, yani internet yok)
ip addr add 10.42.0.1/24 dev "$KART"
dnsmasq --conf-file=/dev/null --port=0 --interface="$KART" --bind-interfaces \
  --dhcp-range=10.42.0.10,10.42.0.100,1h --dhcp-option=3 --dhcp-option=6 \
  --dhcp-leasefile=$D/dnsmasq.leases --pid-file=$D/dnsmasq.pid \
  || echo "UYARI: DHCP baslamadi. Ag yine de yayinda, ESP32 gorebilir."

echo
echo "TAMAM: GUVENSIZ_LAB acildi (sifresiz, 2.4 GHz, kanal 6)."
echo "Kapatmak icin: bash durdur.sh"
