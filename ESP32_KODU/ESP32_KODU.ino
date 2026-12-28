#include <Arduino.h>
#include <WiFi.h>
#include <Wire.h>
#include <LiquidCrystal_I2C.h>

const int SDA_PIN = 21;
const int SCL_PIN = 22;

const int LED_KIRMIZI = 32;
const int LED_MAVI_26 = 26;
const int LED_MAVI_25 = 25;

const char *TEST_AP_ADI = "OKUL_TEST_ACIK";
const int TEST_AP_KANAL = 6;

LiquidCrystal_I2C *lcd = nullptr;
int maviMod = 0;
bool kirmiziAktifLow = false;
bool maviAcikDurum = false;
bool maviFaz = false;

void maviPinleriKapat() {
  digitalWrite(LED_MAVI_26, LOW);
  digitalWrite(LED_MAVI_25, LOW);
}

void kirmiziUygula(bool acik) {
  int seviye = (acik != kirmiziAktifLow) ? HIGH : LOW;
  digitalWrite(LED_KIRMIZI, seviye);
}

void maviUygula(bool acik) {
  maviAcikDurum = acik;
  if (!acik) {
    maviPinleriKapat();
    return;
  }
  if (maviMod == 1) {
    digitalWrite(LED_MAVI_26, HIGH);
    digitalWrite(LED_MAVI_25, LOW);
  } else if (maviMod == 2) {
    digitalWrite(LED_MAVI_26, LOW);
    digitalWrite(LED_MAVI_25, HIGH);
  } else {
    maviFaz = !maviFaz;
    digitalWrite(LED_MAVI_26, maviFaz ? HIGH : LOW);
    digitalWrite(LED_MAVI_25, maviFaz ? LOW : HIGH);
  }
}

void ledler(bool kirmiziAcik, bool maviAcik) {
  kirmiziUygula(kirmiziAcik);
  maviUygula(maviAcik);
}

void ekran(const String &ust, const String &alt) {
  Serial.printf("[LCD] %s | %s\n", ust.c_str(), alt.c_str());
  if (!lcd) return;

  bool oncekiMavi = maviAcikDurum;
  if (oncekiMavi && maviMod == 0) maviPinleriKapat();

  String u = ust.substring(0, 16);
  String a = alt.substring(0, 16);
  while (u.length() < 16) u += ' ';
  while (a.length() < 16) a += ' ';

  lcd->setCursor(0, 0);
  lcd->print(u);
  lcd->setCursor(0, 1);
  lcd->print(a);

  if (oncekiMavi && maviMod == 0) maviUygula(true);
}

bool lcdBaslat() {
  Wire.begin(SDA_PIN, SCL_PIN);
  Wire.setClock(100000);

  uint8_t adres = 0;
  for (uint8_t i = 1; i < 127; i++) {
    Wire.beginTransmission(i);
    if (Wire.endTransmission() == 0) {
      adres = i;
      break;
    }
  }
  if (adres == 0) return false;

  lcd = new LiquidCrystal_I2C(adres, 16, 2);
  lcd->init();
  lcd->init();
  lcd->backlight();
  lcd->clear();
  return true;
}

void bekle(unsigned long sureMs) {
  unsigned long baslangic = millis();
  unsigned long sonDegisim = baslangic;
  while (millis() - baslangic < sureMs) {
    unsigned long simdi = millis();
    if (maviAcikDurum && maviMod == 0 && (simdi - sonDegisim >= 5)) {
      sonDegisim = simdi;
      maviFaz = !maviFaz;
      digitalWrite(LED_MAVI_26, maviFaz ? HIGH : LOW);
      digitalWrite(LED_MAVI_25, maviFaz ? LOW : HIGH);
    }
    delay(1);
  }
}

void setup() {
  Serial.begin(115200);
  delay(250);

  pinMode(LED_KIRMIZI, OUTPUT);
  pinMode(LED_MAVI_26, OUTPUT);
  pinMode(LED_MAVI_25, OUTPUT);
  ledler(false, false);

  lcdBaslat();
  ekran("ACIK AP + TARAMA", TEST_AP_ADI);

  WiFi.mode(WIFI_AP_STA);
  // Ders/sunum testi icin tek kartta gecici sifresiz AP
  WiFi.softAP(TEST_AP_ADI, nullptr, TEST_AP_KANAL, 0, 4);
  delay(400);
}

void loop() {
  ledler(false, false);
  ekran("WIFI TARANIYOR", "AP aktif: K.6");

  // show_hidden=false, passive=false, max_ms_per_chan=200
  int adet = WiFi.scanNetworks(false, false, false, 200);

  if (adet <= 0) {
    ekran("AG BULUNAMADI", "Tekrar deneniyor");
    bekle(1500);
    return;
  }

  bool acikBulundu = false;

  for (int i = 0; i < adet; i++) {
    String ad = WiFi.SSID(i);
    wifi_auth_mode_t enc = WiFi.encryptionType(i);
    bool acik = (enc == WIFI_AUTH_OPEN);
    bool gizli = (ad.length() == 0);

    if (!acik && !gizli) continue;

    acikBulundu = true;
    String baslik = gizli ? "[Gizli Ag]" : ad;
    const char *durum = acik ? "ACIK AG UYARISI" : "GIZLI SSID";

    ledler(false, false);
    delay(100);
    ekran(baslik, durum);
    ledler(true, false); // GPIO 32 kirmizi
    Serial.printf("SSID=%s | Auth=%d | RSSI=%d\n", baslik.c_str(), (int)enc, (int)WiFi.RSSI(i));
    bekle(2200);
  }

  if (!acikBulundu) {
    ekran("ACIK AG YOK", "Korumali tarama");
    ledler(false, true);
    bekle(1500);
  }

  ledler(false, false);
  WiFi.scanDelete();
  delay(1000);
}
