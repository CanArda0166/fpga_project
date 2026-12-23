# Basys 3 Pin Planı — EE2003 Temperature Sensor Application

Kaynak dosya: `thermal_sensor_project.srcs/constrs_1/new/basys3_constraints.xdc`  
Voltaj standardı: **LVCMOS33** (tüm pinler 3.3 V) · Toplam FPGA portu: **45 pin**  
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

## 2. PMOD `JA` (Motor, LED'ler, Aktif Buzzer, 4-Pin DHT11)

| Port Adı | Yön | FPGA Pini | PMOD Pini | Bağlantı |
| :--- | :---: | :---: | :---: | :--- |
| `FAN_PWM` | `OUT` | `J1` | `JA1` | L293D Pin 1 (`EN1,2`) — ~1.53 kHz PWM (`%0 / %50 / %100`) |
| `LED_GREEN` | `OUT` | `L2` | `JA2` | Yeşil LED `+` (**220 Ω** seri direnç) → `-` GND (`SAFE`) |
| `LED_YELLOW` | `OUT` | `J2` | `JA3` | Sarı LED `+` (**220 Ω** seri direnç) → `-` GND (`WARM`, 1 Hz) |
| `LED_RED` | `OUT` | `G2` | `JA4` | Kırmızı LED `+` (**220 Ω** seri direnç) → `-` GND (`HOT`, 4 Hz) |
| `BUZZER` | `OUT` | `H1` | `JA7` | Aktif Buzzer `+` → `-` GND (`HOT` sürekli, `CRITICAL` bip) |
| `DHT11_DATA` | `INOUT` | `K2` | `JA8` | 4-pin DHT11 Pin 2 (`DATA`) + `3.3 V` arasına **4.7–10 kΩ** direnç (`PULLUP true`) |
| — | PWR | — | `JA5 / JA11` | `GND` (Breadboard ortak `GND` hattına) |
| — | PWR | — | `JA6 / JA12` | `3.3 V` (DHT11 Pin 1 `VCC`) |

---

## 3. PMOD `JB` (16×2 Paralel LCD Veri Hatları `D0–D7`)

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

---

## 4. PMOD `JC` (16×2 Paralel LCD Kontrol Pinleri)

| Port Adı | Yön | FPGA Pini | PMOD Pini | LCD Pini |
| :--- | :---: | :---: | :---: | :--- |
| `LCD_RS` | `OUT` | `K17` | `JC1` | Pin 4 (`RS`: `0` = Komut, `1` = Veri) |
| `LCD_E` | `OUT` | `M18` | `JC2` | Pin 6 (`E`: Enable tetikleme) |

---

## 5. Basys 3 Dahili Çıkışlar (7-Segment + Durum LED'leri)

### 7-Segment Yedek Ekran (Active-LOW)
| Port Adı | Yön | FPGA Pini | Ekran Pini | Görev |
| :--- | :---: | :---: | :--- | :--- |
| `SEG[0..6]` | `OUT` | `W7, W6, U8, V8, U5, V5, U7` | `CA..CG` | 7-segment çizgileri (Active-LOW) |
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

## 6. Harici Bileşen Pin Tabloları

### L293D Motor Sürücü (16-Pin DIP)
| L293D Pini | Adı | Bağlanacağı Yer |
| :---: | :--- | :--- |
| `1` | `EN1,2` | Basys 3 `JA1` (`J1` — `FAN_PWM`, ~1.53 kHz) |
| `2` | `IN1` | Sabit `5 V` (tek yön dönüş) |
| `3` & `6` | `OUT1, OUT2` | DC Fan uçları *(opsiyonel: paralel ters `1N4007` diyot)* |
| `4, 5, 12, 13` | `GND` | Ortak `GND` (Basys 3 `GND` + harici `5 V` `GND`) |
| `7` | `IN2` | Sabit `GND` |
| `8` | `VCC2` | Harici `5 V` (motor gücü) |
| `16` | `VCC1` | `5 V` (entegre lojik gücü) |

### 16×2 Paralel LCD (HD44780 — 16 Pin)
| LCD Pini | Adı | Bağlanacağı Yer |
| :---: | :--- | :--- |
| `1` | `VSS` | `GND` |
| `2` | `VDD` | `5 V` |
| `3` | `V0` (Kontrast) | **10 kΩ potansiyometre** orta ucu (yan uçlar `5 V` ve `GND`) |
| `4` | `RS` | Basys 3 `JC1` (`K17`) |
| `5` | `RW` | **`GND`** *(5 V geri beslemesini önlemek için sabit `GND`!)* |
| `6` | `E` | Basys 3 `JC2` (`M18`) |
| `7–14` | `D0–D7` | Basys 3 `JB1–JB4`, `JB7–JB10` |
| `15` | `A` (Arka ışık `+`) | `5 V` (**220 Ω** seri direnç ile) |
| `16` | `K` (Arka ışık `-`) | `GND` |

### DHT11 (4-Pin Çıplak Mavi — Ön yüz ızgara size bakarken soldan sağa)
| DHT11 Pini | Adı | Bağlanacağı Yer |
| :---: | :--- | :--- |
| `1` | `VCC` | `3.3 V` (`JA` Pin 6/12) |
| `2` | `DATA` | `JA8` (`K2`) + Pin 1 (`3.3 V`) arasına **4.7–10 kΩ** pull-up direnci |
| `3` | `NC` | Boş bırakılır |
| `4` | `GND` | Ortak `GND` |

---

## 7. Güç Vermeden Önce Kontrol Listesi
- [ ] Basys 3 `GND` ile harici `5 V` kaynağın `GND`'si birleştirildi.
- [ ] LCD Pin 5 (`RW`) doğrudan `GND`'ye bağlandı.
- [ ] DHT11 `3.3 V` ile beslendi ve Pin 1–2 arasına `4.7–10 kΩ` direnç takıldı.
- [ ] LCD Pin 3 (`V0`) `10 kΩ` potansiyometrenin orta ucuna bağlandı.
- [ ] 3 harici LED ve LCD Pin 15 için `220 Ω` seri direnç takıldı.
- [ ] L293D `IN1 = 5 V`, `IN2 = GND`, `EN1,2 = JA1`.
