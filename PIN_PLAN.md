# Basys 3 + Marmara Lab Kartı Pin Planı — EE2003

Kaynak dosya: `thermal_sensor_project.srcs/constrs_1/new/basys3_constraints.xdc`  
Hedef donanım: **Digilent Basys 3** + **Marmara Üniversitesi "STM32 & FPGA" Hazır Lab Kartı**  
Voltaj standardı: **LVCMOS33** (tüm FPGA pinleri 3.3 V) · Toplam FPGA portu: **45 pin**  
Görsel şema için: `pin_plan.html` dosyasını tarayıcıda açabilirsiniz.

---

## 1. Giriş Portları (`IN` — Basys 3 Dahili)

| Port Adı | Yön | FPGA Pini | Kart Yeri | Görev |
| :--- | :---: | :---: | :--- | :--- |
| `CLK_100MHz` | `IN` | `W5` | Osilatör | 100 MHz sistem saati |
| `SW0` | `IN` | `V17` | Switch 0 | Sistem Aç / Kapa (`0` = `IDLE`, `1` = Aktif) |
| `SW1` | `IN` | `V16` | Switch 1 | Ekran Modu (`0` = `TEMP °C`, `1` = `HUM %`) |
| `BTNC` | `IN` | `U18` | Orta Buton | Manuel Reset / `CRITICAL` kilidini açma |
| `SW15` | `IN` | `R2` | Switch 15 | Test Modu (`0` = DHT11 canlı, `1` = `SW14–SW9` manuel) |
| `SW14_9[0]` | `IN` | `T3` | Switch 9 | Test sıcaklığı bit 0 (LSB, 0–63 °C) |
| `SW14_9[1]` | `IN` | `T2` | Switch 10 | Test sıcaklığı bit 1 |
| `SW14_9[2]` | `IN` | `R3` | Switch 11 | Test sıcaklığı bit 2 |
| `SW14_9[3]` | `IN` | `W2` | Switch 12 | Test sıcaklığı bit 3 |
| `SW14_9[4]` | `IN` | `U1` | Switch 13 | Test sıcaklığı bit 4 |
| `SW14_9[5]` | `IN` | `T1` | Switch 14 | Test sıcaklığı bit 5 (MSB) |

---

## 2. PMOD `JA` ↔ Marmara Lab Kartı Headerları

| Port Adı | Yön | FPGA Pini | PMOD Pini | Lab Kartı Header Bağlantısı |
| :--- | :---: | :---: | :---: | :--- |
| `FAN_PWM` | `OUT` | `J1` | `JA1` | **L293D 4-Pin Header → `IN1A`** (`~1.53 kHz` PWM) |
| `LED_GREEN` | `OUT` | `L2` | `JA2` | **LED Header → Yeşil LED pini** *(direnç PCB'de hazır)* |
| `LED_YELLOW` | `OUT` | `J2` | `JA3` | **LED Header → Sarı LED pini** *(WARM, 1 Hz)* |
| `LED_RED` | `OUT` | `G2` | `JA4` | **LED Header → Kırmızı LED pini** *(HOT, 4 Hz)* |
| `BUZZER` | `OUT` | `H1` | `JA7` | **Buzzer Header → `BUZZ+`** (`BUZZ-` → `GND`) |
| `DHT11_DATA` | `INOUT` | `K2` | `JA8` | **DHT11 Header → `DATA`** (`+ 4.7–10 kΩ` pull-up `3.3 V`'a) |
| — | PWR | — | `JA5 / JA11` | `GND` (Ortak `GND` hattına — tüm lab kartı `GND`'leri ile birleşir) |
| — | PWR | — | `JA6 / JA12` | `3.3 V` (**DHT11 Header'da `+5V` yazan pine `3.3 V` ver!**) |

---

## 3. PMOD `JB` & `JC` ↔ Lab Kartı 16×2 LCD Soketi (`AFFICHAGE LIGNE 1/2`)

| Port Adı | Yön | FPGA Pini | PMOD Pini | LCD Pini |
| :--- | :---: | :---: | :---: | :--- |
| `LCD_DATA[0]` | `OUT` | `A14` | `JB1` | Pin 7 (`D0`) |
| `LCD_DATA[1]` | `OUT` | `A16` | `JB2` | Pin 8 (`D1`) |
| `LCD_DATA[2]` | `OUT` | `B15` | `JB3` | Pin 9 (`D2`) |
| `LCD_DATA[3]` | `OUT` | `B16` | `JB4` | Pin 10 (`D3`) |
| `LCD_DATA[4]` | `OUT` | `A15` | `JB7` | Pin 11 (`D4`) |
| `LCD_DATA[5]` | `OUT` | `A17` | `JB8` | Pin 12 (`D5`) |
| `LCD_DATA[6]` | `OUT` | `C15` | `JB9` | Pin 13 (`D6`) |
| `LCD_DATA[7]` | `OUT` | `C16` | `JB10` | Pin 14 (`D7`) |
| `LCD_RS` | `OUT` | `K17` | `JC1` | Pin 4 (`RS`: `0` = Komut, `1` = Veri) |
| `LCD_E` | `OUT` | `M18` | `JC2` | Pin 6 (`E`: Enable tetikleme) |

---

## 4. Basys 3 Dahili Çıkışlar (7-Segment + Durum LED'leri)

### 7-Segment Yedek Ekran (Active-LOW)
| Port Adı | Yön | FPGA Pini | Ekran Pini | Görev |
| :--- | :---: | :---: | :--- | :--- |
| `SEG[0..6]` | `OUT` | `W7, W6, U8, V8, U5, V5, U7` | `CA..CG` | 7-segment çizgileri |
| `AN[0]` | `OUT` | `U2` | `AN0` (En sağ) | `C` (`SW1=0`) veya `H` (`SW1=1`) |
| `AN[1]` | `OUT` | `U4` | `AN1` | Derece `°` (`SW1=0`) veya boş (`SW1=1`) |
| `AN[2]` | `OUT` | `V4` | `AN2` | Birler basamağı |
| `AN[3]` | `OUT` | `W4` | `AN3` (En sol) | Onlar basamağı |

### Dahili Durum LED'leri
| Port Adı | Yön | FPGA Pini | Kart LED | Görev |
| :--- | :---: | :---: | :---: | :--- |
| `OB_LED_STATE[0]` | `OUT` | `U16` | `LD0` | `IDLE` |
| `OB_LED_STATE[1]` | `OUT` | `E19` | `LD1` | `SAFE` |
| `OB_LED_STATE[2]` | `OUT` | `U19` | `LD2` | `WARM` |
| `OB_LED_STATE[3]` | `OUT` | `V19` | `LD3` | `HOT` |
| `OB_LED_STATE[4]` | `OUT` | `W18` | `LD4` | `CRITICAL` (kilitli) |
| `OB_LED_VALID` | `OUT` | `P1` | `LD14` | DHT11 geçerli checksum |
| `OB_LED_ERR` | `OUT` | `L1` | `LD15` | DHT11 checksum / timeout hatası |

---

## 5. Marmara Lab Kartı Header Bağlantı Özeti

### L293D + DC Motor (4-Pin Header)
| Header Pini | Bağlanacağı Yer |
| :--- | :--- |
| `IN1A` | Basys 3 `JA1` (`J1` — `FAN_PWM`, `~1.53 kHz`) |
| `IN2A` | **`GND`** *(tek yön; ters yön için `IN1A ↔ IN2A` yer değiştir)* |
| `VCC` | Harici `+5 V` |
| `GND` | Ortak `GND` (harici `5 V` `GND` + Basys 3 `JA5/JA11`) |

### DHT11 Header (`+5V / DATA / NC / GND`)
| Header Pini | Bağlanacağı Yer |
| :--- | :--- |
| `+5V` *(etiket)* | **`3.3 V`** (`JA6 / JA12` — Basys 3 pinlerini korumak için!) |
| `DATA` | `JA8` (`K2`) + `3.3 V` arasına `4.7–10 kΩ` pull-up direnci |
| `NC` | Boş |
| `GND` | Ortak `GND` |

### Hazır Potansiyometre (`+5V / POT / GND`) & 16×2 LCD Güç Pinleri
| Pin | Bağlanacağı Yer |
| :--- | :--- |
| Pot `+5V` / `GND` | `5 V` / Ortak `GND` |
| Pot `POT` | LCD Pin 3 (`V0` — kontrast) |
| LCD Pin 1 (`VSS`) / Pin 16 (`K`) | Ortak `GND` |
| LCD Pin 2 (`VDD`) | `5 V` |
| LCD Pin 5 (`RW`) | **`GND`** *(5 V geri beslemesini önlemek için sabit `GND`!)* |
| LCD Pin 15 (`A`) | `5 V` (`220 Ω` seri direnç ile) |

### LED Header & Buzzer Header (`BUZZ+ / BUZZ-`)
| Header Pini | Bağlanacağı Yer |
| :--- | :--- |
| Yeşil / Sarı / Kırmızı LED | `JA2` / `JA3` / `JA4` *(dirençler kartta lehimli)* |
| LED `GND` | Ortak `GND` |
| `BUZZ+` / `BUZZ-` | `JA7` (`H1`) / Ortak `GND` |

---

## 6. Güç Vermeden Önce Kontrol Listesi
- [ ] Basys 3 `JA5/JA11` (`GND`), harici `5 V` `GND` ve lab kartındaki tüm `GND` pinleri birleştirildi.
- [ ] DHT11 header'ındaki `+5V` yazılı pine **`3.3 V`** verildi (`+ 4.7–10 kΩ` pull-up).
- [ ] LCD Pin 5 (`RW`) sabit `GND`'ye bağlandı.
- [ ] L293D header: `IN1A ← JA1`, `IN2A → GND`, `VCC → Harici 5 V`, `GND → Ortak GND`.
- [ ] `BUZZ+ ← JA7`, `BUZZ- → GND`, LED `GND → GND`.
- [ ] Potansiyometre: `+5V → 5 V`, `GND → GND`, `POT → LCD Pin 3 (V0)`.
