## Configuration options (Basys 3 / Artix-7)
set_property CONFIG_VOLTAGE 3.3 [current_design]
set_property CFGBVS VCCO [current_design]

## 100 MHz Sistem Saati (Onboard Oscillator)
set_property -dict { PACKAGE_PIN W5 IOSTANDARD LVCMOS33 } [get_ports CLK_100MHz]
create_clock -add -name sys_clk_pin -period 10.00 -waveform {0 5} [get_ports CLK_100MHz]

## Onboard Switchler (Kontrol ve Test Modu)
set_property -dict { PACKAGE_PIN V17 IOSTANDARD LVCMOS33 } [get_ports SW0]
set_property -dict { PACKAGE_PIN V16 IOSTANDARD LVCMOS33 } [get_ports SW1]

## Test Sicakligi Girisleri (SW14 - SW9: 6-bit, 0-63 C)
set_property -dict { PACKAGE_PIN T3 IOSTANDARD LVCMOS33 } [get_ports {SW14_9[0]}]
set_property -dict { PACKAGE_PIN T2 IOSTANDARD LVCMOS33 } [get_ports {SW14_9[1]}]
set_property -dict { PACKAGE_PIN R3 IOSTANDARD LVCMOS33 } [get_ports {SW14_9[2]}]
set_property -dict { PACKAGE_PIN W2 IOSTANDARD LVCMOS33 } [get_ports {SW14_9[3]}]
set_property -dict { PACKAGE_PIN U1 IOSTANDARD LVCMOS33 } [get_ports {SW14_9[4]}]
set_property -dict { PACKAGE_PIN T1 IOSTANDARD LVCMOS33 } [get_ports {SW14_9[5]}]

## Test Modu Aktiflestirme (SW15)
set_property -dict { PACKAGE_PIN R2 IOSTANDARD LVCMOS33 } [get_ports SW15]

## Manuel Reset Butonu (BTNC - Orta Buton)
set_property -dict { PACKAGE_PIN U18 IOSTANDARD LVCMOS33 } [get_ports BTNC]

## PMOD Header JA (Harici Aktuatorler ve DHT11 Sensor)
## JA1: FAN_PWM (L293D EN1,2 girisine)
set_property -dict { PACKAGE_PIN J1 IOSTANDARD LVCMOS33 } [get_ports FAN_PWM]
## JA2: LED_GREEN (220 ohm direnc ile)
set_property -dict { PACKAGE_PIN L2 IOSTANDARD LVCMOS33 } [get_ports LED_GREEN]
## JA3: LED_YELLOW (220 ohm direnc ile)
set_property -dict { PACKAGE_PIN J2 IOSTANDARD LVCMOS33 } [get_ports LED_YELLOW]
## JA4: LED_RED (220 ohm direnc ile)
set_property -dict { PACKAGE_PIN G2 IOSTANDARD LVCMOS33 } [get_ports LED_RED]
## JA7: BUZZER (Aktif Buzzer + ucu)
set_property -dict { PACKAGE_PIN H1 IOSTANDARD LVCMOS33 } [get_ports BUZZER]
## JA8: DHT11_DATA (4.7k-10k pull-up direnci + dahili pull-up)
set_property -dict { PACKAGE_PIN K2 IOSTANDARD LVCMOS33 PULLUP true } [get_ports DHT11_DATA]

## PMOD Header JB (16x2 Paralel LCD Veri Hatlari D0 - D7)
set_property -dict { PACKAGE_PIN A14 IOSTANDARD LVCMOS33 } [get_ports {LCD_DATA[0]}] ;# JB1
set_property -dict { PACKAGE_PIN A16 IOSTANDARD LVCMOS33 } [get_ports {LCD_DATA[1]}] ;# JB2
set_property -dict { PACKAGE_PIN B15 IOSTANDARD LVCMOS33 } [get_ports {LCD_DATA[2]}] ;# JB3
set_property -dict { PACKAGE_PIN B16 IOSTANDARD LVCMOS33 } [get_ports {LCD_DATA[3]}] ;# JB4
set_property -dict { PACKAGE_PIN A15 IOSTANDARD LVCMOS33 } [get_ports {LCD_DATA[4]}] ;# JB7
set_property -dict { PACKAGE_PIN A17 IOSTANDARD LVCMOS33 } [get_ports {LCD_DATA[5]}] ;# JB8
set_property -dict { PACKAGE_PIN C15 IOSTANDARD LVCMOS33 } [get_ports {LCD_DATA[6]}] ;# JB9
set_property -dict { PACKAGE_PIN C16 IOSTANDARD LVCMOS33 } [get_ports {LCD_DATA[7]}] ;# JB10

## PMOD Header JC (16x2 Paralel LCD Kontrol Pinleri: RS, E; RW -> GND)
set_property -dict { PACKAGE_PIN K17 IOSTANDARD LVCMOS33 } [get_ports LCD_RS] ;# JC1
set_property -dict { PACKAGE_PIN M18 IOSTANDARD LVCMOS33 } [get_ports LCD_E]  ;# JC2

## Basys 3 Dahili 7-Segment Display (Yedek Sicaklik / Nem Gostergesi)
set_property -dict { PACKAGE_PIN W7 IOSTANDARD LVCMOS33 } [get_ports {SEG[0]}] ;# CA
set_property -dict { PACKAGE_PIN W6 IOSTANDARD LVCMOS33 } [get_ports {SEG[1]}] ;# CB
set_property -dict { PACKAGE_PIN U8 IOSTANDARD LVCMOS33 } [get_ports {SEG[2]}] ;# CC
set_property -dict { PACKAGE_PIN V8 IOSTANDARD LVCMOS33 } [get_ports {SEG[3]}] ;# CD
set_property -dict { PACKAGE_PIN U5 IOSTANDARD LVCMOS33 } [get_ports {SEG[4]}] ;# CE
set_property -dict { PACKAGE_PIN V5 IOSTANDARD LVCMOS33 } [get_ports {SEG[5]}] ;# CF
set_property -dict { PACKAGE_PIN U7 IOSTANDARD LVCMOS33 } [get_ports {SEG[6]}] ;# CG

set_property -dict { PACKAGE_PIN U2 IOSTANDARD LVCMOS33 } [get_ports {AN[0]}]  ;# Sag hane (C/H)
set_property -dict { PACKAGE_PIN U4 IOSTANDARD LVCMOS33 } [get_ports {AN[1]}]  ;# Derece / bos
set_property -dict { PACKAGE_PIN V4 IOSTANDARD LVCMOS33 } [get_ports {AN[2]}]  ;# Birler
set_property -dict { PACKAGE_PIN W4 IOSTANDARD LVCMOS33 } [get_ports {AN[3]}]  ;# En sol hane (Onlar)

## Basys 3 Dahili Durum LED'leri (Canli Debug / Sunum Yardimcisi)
set_property -dict { PACKAGE_PIN U16 IOSTANDARD LVCMOS33 } [get_ports {OB_LED_STATE[0]}] ;# LD0: IDLE
set_property -dict { PACKAGE_PIN E19 IOSTANDARD LVCMOS33 } [get_ports {OB_LED_STATE[1]}] ;# LD1: SAFE
set_property -dict { PACKAGE_PIN U19 IOSTANDARD LVCMOS33 } [get_ports {OB_LED_STATE[2]}] ;# LD2: WARM
set_property -dict { PACKAGE_PIN V19 IOSTANDARD LVCMOS33 } [get_ports {OB_LED_STATE[3]}] ;# LD3: HOT
set_property -dict { PACKAGE_PIN W18 IOSTANDARD LVCMOS33 } [get_ports {OB_LED_STATE[4]}] ;# LD4: CRITICAL
set_property -dict { PACKAGE_PIN P1  IOSTANDARD LVCMOS33 } [get_ports OB_LED_VALID]    ;# LD14: DHT11 Valid
set_property -dict { PACKAGE_PIN L1  IOSTANDARD LVCMOS33 } [get_ports OB_LED_ERR]      ;# LD15: DHT11 Error