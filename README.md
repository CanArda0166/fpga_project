# Temperature Sensor Application — EE2003 Digital Design

Autonomous FPGA-based temperature monitoring and active cooling system written in pure VHDL for the **Digilent Basys 3 (Artix-7 XC7A35T-1CPG236C)** board and **Marmara University STM32 & FPGA Lab Board**.

## Repository Structure

```text
fpga_project/
├── src/                         # Synthesizable VHDL design modules (8 files)
│   ├── top_thermal_system.vhd   # Top-level structural integration + 7-seg backup display
│   ├── input_sync.vhd           # 2-stage D flip-flop input synchronizers
│   ├── dht11_fsm.vhd            # 1-Wire DHT11 protocol FSM (glitch filter, checksum, watchdog)
│   ├── temp_mux.vhd             # 2-to-1 8-bit temperature source MUX (live vs. SW15 test mode)
│   ├── thermal_ctrl_fsm.vhd     # 5-state Moore FSM (1 °C hysteresis + CRITICAL latch)
│   ├── fan_pwm_ctrl.vhd         # 1 kHz L293D PWM generator (0% / 65% / 100%)
│   ├── led_buzzer_ctrl.vhd      # 1 Hz / 4 Hz LED timers + Active-LOW buzzer logic
│   └── lcd_controller.vhd       # HD44780 16×2 parallel LCD FSM + Double Dabble BCD/ASCII
├── constraints/
│   └── basys3.xdc               # Verified Basys 3 pin & clock constraints (44 I/O pins)
├── sim/                         # VHDL simulation testbenches & waveform config
│   ├── tb_thermal_system.vhd    # Core system integration testbench (13 phases)
│   ├── tb_dht11_fsm.vhd         # DHT11 unit testbench (valid, bad checksum, timeout)
│   ├── tb_lcd_controller.vhd    # LCD unit testbench (init, TEMP/HUM, invalid "--", states)
│   └── tb_thermal_system_behav.wcfg
├── vivado/thermal_system_vhdl/  # Executable Vivado project archive (.xpr + .srcs)
├── docs/
│   ├── PIN_PLAN.md              # Complete 44-pin Basys 3 & lab board wiring table
│   └── reports/                 # Vivado utilization, timing, DRC & power reports
└── report/
    └── EE2003_Final_Report.tex  # Overleaf-ready final LaTeX report (11 pages, TikZ diagrams)
```

## System Behavior Summary

| State | Code | Temp Threshold | Fan (`motor_in1`) | LEDs | Buzzer (Active-LOW) | LCD Line 2 |
| :--- | :---: | :--- | :---: | :--- | :--- | :--- |
| **IDLE** | `000` | `sw_en = 0` or `btn_rst = 1` | 0% | All OFF | Silent (`1`) | `FAN: OFF (IDLE)` |
| **SAFE** | `001` | ≤ 30 °C (down ≤ 29 °C) | 0% | Green steady | Silent (`1`) | `FAN: OFF` |
| **WARM** | `010` | 31–34 °C (down ≤ 34 °C) | 65% (1 kHz) | Yellow 1 Hz | Silent (`1`) | `FAN: SLOW` |
| **HOT** | `011` | 35–44 °C | 100% | Red 4 Hz | Continuous (`0`) | `FAN: FAST` |
| **CRITICAL** | `100` | ≥ 45 °C *(latched)* | 0% | All OFF | 0.5 s beep (`not clk_1hz`) | `SHUTDOWN!` |

## Key Hardware Highlights

- **Single Clock Domain:** All synchronous logic runs on `100 MHz` (`W5`) with zero gated clocks and zero latches.
- **L293D-Compatible PWM:** `1 kHz` switching frequency (`65%` duty in `WARM` for reliable startup torque), `motor_in2` driven to `'0'` from FPGA.
- **Active-LOW Buzzer:** Output defaults to `'1'` (silent) and pulls to `'0'` to sound.
- **DHT11 Reliability:** 2-stage synchronizer + `1 µs` glitch filter, `20 ms` start pulse, `8-bit` mod-256 checksum holding registers, and `10 ms` watchdog timeout.
- **16×2 Parallel LCD + Backup 7-Segment:** Shows `TEMP: XX C` / `HUM:  XX %` (or `--` until first valid reading). Backup Basys 3 7-segment displays `XX-S` (temp + state code) or `XXrH` (humidity).
- **Faulty Lab-Board Switch Workaround:** `sw_en` mapped to `SW2 (W16)` and `sw_mode` mapped to `SW4 (W15)` (restore to `V17` / `V16` on a healthy Basys 3).
- **Power & Voltage Safety:** External `12 V` battery with a `5 V` voltage regulator powers the L293D motor driver and LCD (with common `GND` tied to Basys 3); DHT11 is powered at `3.3 V` and LCD `RW` is tied to `GND`.

## Team Members (EE2003 — Group 3)

| Name | Student ID | Role |
| :--- | :---: | :--- |
| Muhammed Ali Akyol | 150724033 | Datapath & Logic Module Designer |
| Vahip Kutay Bulut | 150724071 | Hardware Implementation & Integration Lead |
| Can Arda Ceylan | 150724044 | Simulation & Verification Engineer |
| Mehmet Ali Şimşek | 150724034 | Control Unit & FSM Designer |
| Ömer Arda Sevim | 150724068 | Project Lead & System Architect |

See [`docs/PIN_PLAN.md`](docs/PIN_PLAN.md) for the complete 44-pin wiring reference.
