# GUVENSIZ_LAB

Ödev için Linux laptoptan şifresiz bir Wi-Fi ağı açar. ESP32 dedektörü bu ağı tarayıp bulur.

Ağ: `GUVENSIZ_LAB`, şifresiz, 2.4 GHz, kanal 6, DHCP açık.

## Kullanım

```bash
bash baslat.sh   # ağı aç
bash durdur.sh   # ağı kapat
```

Broadcom kartta (`wl` sürücüsü) `baslat.sh` çalışmazsa, internete bağlıyken: `bash broadcom-baslat.sh`

- Ethernet kablosunu çıkarın. Ağ açıkken laptopun Wi-Fi interneti kesilir, `durdur.sh` sonrası normale döner.
- Ağ şifresizdir, yakındaki herkes bağlanabilir. İşiniz bitince kapatın.
- NetworkManager ve `dnsmasq` gerekir. Eksikse script ne kurulacağını yazar.

## ESP32

Kod: [ESP32_KODU/ESP32_KODU.ino](ESP32_KODU/ESP32_KODU.ino). Karta zaten yüklüyse yeniden yüklemek gerekmez, USB'ye takmak yeterli.

Seri çıktıyı görmek için (çıkış: Ctrl+C):

```bash
sudo stty -F /dev/ttyUSB0 115200 raw && sudo cat /dev/ttyUSB0
```

ESP32 ayrıca kendi test ağını (`OKUL_TEST_ACIK`) açar. Laptopun ağı `GUVENSIZ_LAB`'dır.
