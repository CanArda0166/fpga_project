# Basys 3 Pin Plan — Final Working Hardware (`constraints/basys3.xdc`)

Source constraints: `constraints/basys3.xdc`  
Target board: **Digilent Basys 3 (Artix-7 XC7A35T-1CPG236C)** + **Marmara University STM32 & FPGA Lab Board**  
I/O Standard: **LVCMOS33** (3.3 V) · Total FPGA I/O ports: **44 pins**  
Configuration voltage properties: `CONFIG_VOLTAGE 3.3`, `CFGBVS VCCO`

---

## 1. Onboard Inputs (`IN` — Basys 3)

| Port | Dir | FPGA Pin | Board Location | Function |
| :--- | :---: | :---: | :--- | :--- |
| `clk` | `IN` | `W5` | 100 MHz Osc. | Global 100 MHz system clock |
| `sw_en` | `IN` | `W16` | `SW2` *(note)* | System enable (`0` = `IDLE`, `1` = Active) |
| `sw_mode` | `IN` | `W15` | `SW4` *(note)* | Display mode (`0` = TEMP °C, `1` = HUM %) |
| `btn_rst` | `IN` | `U18` | `BTNC` | Synchronous manual reset & LCD re-init |
| `sw_test_en` | `IN` | `R2` | `SW15` | Temp source MUX (`0` = DHT11, `1` = manual) |
| `sw_test_t[0]` | `IN` | `T3` | `SW9` | Manual test temperature bit 0 (LSB) |
| `sw_test_t[1]` | `IN` | `T2` | `SW10` | Manual test temperature bit 1 |
| `sw_test_t[2]` | `IN` | `R3` | `SW11` | Manual test temperature bit 2 |
| `sw_test_t[3]` | `IN` | `W2` | `SW12` | Manual test temperature bit 3 |
| `sw_test_t[4]` | `IN` | `U1` | `SW13` | Manual test temperature bit 4 |
| `sw_test_t[5]` | `IN` | `T1` | `SW14` | Manual test temperature bit 5 (MSB, 0–63 °C) |

> **Note:** On the specific lab Basys 3 unit used for hardware validation, `SW0`, `SW1`, and `SW3` were physically faulty, so `sw_en` was temporarily mapped to `SW2 (W16)` and `sw_mode` to `SW4 (W15)`. On a healthy board, remap them to `V17` and `V16`.

---

## 2. PMOD `JA` (DHT11, Status LEDs, Active-LOW Buzzer)

| Port | Dir | FPGA Pin | PMOD Pin | Lab Board Connection |
| :--- | :---: | :---: | :---: | :--- |
| `dht_data` | `INOUT` | `J1` | `JA1` | DHT11 `DATA` (`PULLUP true` + external 4.7–10 kΩ to 3.3 V) |
| `led_green` | `OUT` | `L2` | `JA2` | Green LED (`SAFE`, steady ON) |
| `led_yellow` | `OUT` | `J2` | `JA3` | Yellow LED (`WARM`, 1 Hz flash) |
| `led_red` | `OUT` | `G2` | `JA4` | Red LED (`HOT`, 4 Hz flash) |
| `buzzer` | `OUT` | `H1` | `JA7` | Active-LOW Buzzer (`0` = sound, `1` = silent) |

---

## 3. PMOD `JB` (16×2 Parallel LCD Data Bus `D0–D7`)

| Port | Dir | FPGA Pin | PMOD Pin | LCD Pin |
| :--- | :---: | :---: | :---: | :--- |
| `lcd_data[0]` | `OUT` | `A14` | `JB1` | Pin 7 (`D0`) |
| `lcd_data[1]` | `OUT` | `A16` | `JB2` | Pin 8 (`D1`) |
| `lcd_data[2]` | `OUT` | `B15` | `JB3` | Pin 9 (`D2`) |
| `lcd_data[3]` | `OUT` | `B16` | `JB4` | Pin 10 (`D3`) |
| `lcd_data[4]` | `OUT` | `A15` | `JB7` | Pin 11 (`D4`) |
| `lcd_data[5]` | `OUT` | `A17` | `JB8` | Pin 12 (`D5`) |
| `lcd_data[6]` | `OUT` | `C15` | `JB9` | Pin 13 (`D6`) |
| `lcd_data[7]` | `OUT` | `C16` | `JB10` | Pin 14 (`D7`) |

---

## 4. PMOD `JC` (LCD Control & L293D DC Motor Driver)

| Port | Dir | FPGA Pin | PMOD Pin | Lab Board Connection |
| :--- | :---: | :---: | :---: | :--- |
| `lcd_rs` | `OUT` | `K17` | `JC1` | LCD Pin 4 (`RS`: `0` = command, `1` = data) |
| `lcd_e` | `OUT` | `M18` | `JC2` | LCD Pin 6 (`E`: enable strobe, 50 µs) |
| `motor_in1` | `OUT` | `N17` | `JC3` | L293D `IN1A` (`1 kHz` PWM: 0% / 65% / 100%) |
| `motor_in2` | `OUT` | `P18` | `JC4` | L293D `IN2A` (fixed `'0'` for unidirectional rotation) |

---

## 5. Onboard Outputs (`OUT` — Basys 3 LEDs & 7-Segment Display)

| Port | Dir | FPGA Pin(s) | Board Location | Function |
| :--- | :---: | :--- | :--- | :--- |
| `led[0..2]` | `OUT` | `U16, E19, U19` | `LD0..LD2` | 3-bit FSM state code (`000..100`) |
| `led_valid` | `OUT` | `V19` | `LD3` | DHT11 last checksum valid (`1` = OK) |
| `seg[0..6]` | `OUT` | `W7, W6, U8, V8, U5, V5, U7` | `CA..CG` | Active-LOW 7-segment cathodes |
| `dp` | `OUT` | `V7` | `DP` | Decimal point (always `'1'`, OFF) |
| `an[0..3]` | `OUT` | `U2, U4, V4, W4` | `AN0..AN3` | Active-LOW anodes (`XX-S` or `XXrH`) |

---

## 6. Lab Board Power & Support Connections

- **Common Ground:** Basys 3 `GND` (`JA` Pin 5/11) tied to external `5 V` supply `GND` and all lab-board `GND` headers.
- **DHT11 Supply:** Connect to **`3.3 V`** (`JA` Pin 6/12) to keep `dht_data` within Basys 3 3.3 V I/O limits.
- **L293D Supply:** `VCC` connected to external `+5 V` supply; `GND` connected to common `GND`.
- **16×2 LCD Support:** `VSS/K` → `GND`, `VDD` → `5 V`, `RW` → **`GND`** (write-only, protects FPGA from 5 V), `V0` → potentiometer wiper, `A` → `5 V` (via `220 Ω`).
