## 100 MHz Sistem Saati (Onboard Oscillator)
set_property PACKAGE_PIN W5 [get_ports CLK_100MHz]
set_property IOSTANDARD LVCMOS33 [get_ports CLK_100MHz]
create_clock -add -name sys_clk_pin -period 10.00 -waveform {0 5} [get_ports CLK_100MHz]

## Onboard Switchler (Kontrol ve Test Modu)
set_property PACKAGE_PIN V17 [get_ports SW0]
set_property IOSTANDARD LVCMOS33 [get_ports SW0]
set_property PACKAGE_PIN V16 [get_ports SW1]
set_property IOSTANDARD LVCMOS33 [get_ports SW1]

## Test Sýcaklýðý Giriþleri (SW14 - SW9: 6-bit, 0-63 C)
set_property PACKAGE_PIN T3 [get_ports {SW14_9[0]}]
set_property IOSTANDARD LVCMOS33 [get_ports {SW14_9[0]}]
set_property PACKAGE_PIN T2 [get_ports {SW14_9[1]}]
set_property IOSTANDARD LVCMOS33 [get_ports {SW14_9[1]}]
set_property PACKAGE_PIN R3 [get_ports {SW14_9[2]}]
set_property IOSTANDARD LVCMOS33 [get_ports {SW14_9[2]}]
set_property PACKAGE_PIN W2 [get_ports {SW14_9[3]}]
set_property IOSTANDARD LVCMOS33 [get_ports {SW14_9[3]}]
set_property PACKAGE_PIN U1 [get_ports {SW14_9[4]}]
set_property IOSTANDARD LVCMOS33 [get_ports {SW14_9[4]}]
set_property PACKAGE_PIN T1 [get_ports {SW14_9[5]}]
set_property IOSTANDARD LVCMOS33 [get_ports {SW14_9[5]}]

## Test Modu Aktifleþtirme (SW15)
set_property PACKAGE_PIN R2 [get_ports SW15]
set_property IOSTANDARD LVCMOS33 [get_ports SW15]

## Manuel Reset Butonu (BTNC - Orta Buton)
set_property PACKAGE_PIN U18 [get_ports BTNC]
set_property IOSTANDARD LVCMOS33 [get_ports BTNC]

## PMOD Header JA (Harici Aktüatörler ve Sensör)
## JA1: FAN_PWM (L298N / MOSFET Sürücüye)
set_property PACKAGE_PIN J1 [get_ports FAN_PWM]
set_property IOSTANDARD LVCMOS33 [get_ports FAN_PWM]
## JA2: LED_GREEN
set_property PACKAGE_PIN L2 [get_ports LED_GREEN]
set_property IOSTANDARD LVCMOS33 [get_ports LED_GREEN]
## JA3: LED_YELLOW
set_property PACKAGE_PIN J2 [get_ports LED_YELLOW]
set_property IOSTANDARD LVCMOS33 [get_ports LED_YELLOW]
## JA4: LED_RED
set_property PACKAGE_PIN G2 [get_ports LED_RED]
set_property IOSTANDARD LVCMOS33 [get_ports LED_RED]
## JA7: BUZZER
set_property PACKAGE_PIN H1 [get_ports BUZZER]
set_property IOSTANDARD LVCMOS33 [get_ports BUZZER]
## JA8: DHT11_DATA (Week 11'de aktif kullanýlacak)
set_property PACKAGE_PIN K2 [get_ports DHT11_DATA]
set_property IOSTANDARD LVCMOS33 [get_ports DHT11_DATA]