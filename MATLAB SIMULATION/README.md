# MATLAB SIMULATION

MATLAB analysis and visualization suite for the IoT Fire Detection System. The main script generates sensor timelines, state classification charts, detection accuracy metrics, response-time analysis, and a performance dashboard — either from **simulated data** (no hardware required) or from **real Arduino/Tinkercad serial output**.

**Main script:** `fire_serial_analysis.m`  
**Author:** 22K-4148 Shayan | NUCES Karachi | IoT Section 8-A

---

## Contents

| File | Description |
|------|-------------|
| `fire_serial_analysis.m` | Primary analysis script (3 operational sections) |
| `fig1_sensor_readings.png` | Sensor timeline output (archived run) |
| `fig2_system_states.png` | System state over time (archived run) |
| `fig3_detection_accuracy.png` | Per-scenario accuracy bar chart (archived run) |
| `fig4_response_time.png` | Component response times (archived run) |
| `fig5_sensor_sensitivity.png` | Sensor sensitivity analysis (archived run) |
| `fig6_reliability.png` | Reliability metrics (archived run) |

> Running the current script saves figures with updated names (`fig_sensor_timeline.png`, `fig_state_timeline.png`, etc.) in the working directory.

---

## Requirements

- **MATLAB** R2019b or later (recommended for `serialport` API in Section 3)
- No additional toolboxes required for Section 1 (simulation)
- Write permissions in this folder (figures are saved as PNG)

---

## Quick Start

```matlab
cd('MATLAB SIMULATION')   % adjust path to this folder
fire_serial_analysis
```

Section 1 runs automatically and prints a performance summary to the Command Window. Seven figures are generated and saved as PNG files.

---

## Script Sections

### Section 1 — Simulated Data (default, no hardware)

Generates a 120-second synthetic scenario:

| Time window | Scenario |
|-------------|----------|
| 0–20 s | SAFE — normal room conditions |
| 20–50 s | WARNING — temperature rising |
| 50–80 s | FIRE — all sensors elevated |
| 80–100 s | Recovery toward WARNING |
| 100–120 s | SAFE again |

**Outputs:**

| Figure file | Content |
|-------------|---------|
| `fig_sensor_timeline.png` | TMP36, MQ-2, and LDR plots with threshold lines |
| `fig_state_timeline.png` | SAFE / WARNING / FIRE state bands over time |
| `fig_state_distribution.png` | Pie chart of time spent in each state |
| `fig_detection_accuracy.png` | Accuracy per test scenario (bar chart) |
| `fig_response_time.png` | Mean ± std response time per component |
| `fig_sensor_correlation.png` | Gas vs temperature scatter, colored by state |
| `fig_dashboard.png` | KPI summary: accuracy, reliability, response times |

**Console summary** includes overall detection accuracy, per-component response times, and time-in-state statistics.

---

### Section 2 — Load Tinkercad / Arduino CSV Data

For analyzing real simulation or hardware logs:

1. Run the Arduino sketch in Tinkercad with Serial Monitor open.
2. Copy serial output into a file named `serial_data.csv` in this folder.
3. Expected CSV columns: `timestamp_ms, temp_C, gas_ADC, flame_ADC, state`
4. Uncomment the Section 2 block in `fire_serial_analysis.m` and re-run.

If `serial_data.csv` is missing, the script reports an error and continues with simulation-only results.

---

### Section 3 — Live Arduino Serial Capture

For physical Arduino Uno connected via USB:

1. Uncomment the Section 3 block in `fire_serial_analysis.m`.
2. Set `ARDUINO_PORT` (e.g. `'COM3'` on Windows, `'/dev/ttyACM0'` on Linux).
3. Set `BAUD_RATE = 9600` and `DURATION_S` (recording length).
4. Run the script — data is saved to `arduino_live_data.csv`.

> Close the Arduino IDE Serial Monitor before connecting — only one application can use the COM port at a time.

---

## Threshold Alignment

The script defines thresholds near the top. They should match the Arduino firmware for consistent analysis:

| Parameter | MATLAB (`fire_serial_analysis.m`) | Arduino (`.ino`) |
|-----------|-----------------------------------|------------------|
| Temp warning | 35 °C | 38 °C |
| Temp fire | 50 °C | 55 °C |
| Gas warning | 350 | 300 |
| Gas fire | 650 | 600 |
| LDR flame | 700 | 650 |

> Minor differences exist between MATLAB simulation thresholds and live firmware values. When comparing real serial data, update the MATLAB constants to match the `.ino` defines.

---

## Helper Function

```matlab
function states = classifyState(temp, gas, ldr, tw, tf, gw, gf, fl)
```

Classifies each sample as:

- **0** — SAFE  
- **1** — WARNING  
- **2** — FIRE  

Logic mirrors the firmware: flame (LDR ≥ threshold) or combined temp+gas fire, with warning on single-sensor elevation.

---

## Test Scenarios (Figure 4)

The accuracy analysis evaluates five labeled scenarios:

| Scenario | Description |
|----------|-------------|
| Normal | All sensors in safe range |
| Smoke Only | Elevated gas, moderate temp |
| High Temp | Temperature rise without full fire |
| Flame Only | LDR spike (bright light) |
| Combined Fire | Temperature + gas both high |

---

## Response Time Components (Figure 5)

| Component | Typical mean (simulated) |
|-----------|------------------------|
| Temperature detection | ~0.97 s |
| Gas detection | ~1.45 s |
| Flame (LDR) detection | ~0.59 s |
| Alarm activation | ~0.10 s |
| Sprinkler activation | ~0.21 s |
| Door unlock (servo) | ~0.50 s |

Values are generated with controlled randomness (`rng(7)`) for reproducible demo charts.

---

## Workflow Diagram

```
┌─────────────────┐     ┌──────────────────┐     ┌─────────────────┐
│  Section 1      │     │  Section 2       │     │  Section 3      │
│  Simulated data │     │  serial_data.csv │     │  Live COM port  │
└────────┬────────┘     └────────┬─────────┘     └────────┬────────┘
         │                       │                          │
         └───────────────────────┼──────────────────────────┘
                                 ▼
                    ┌────────────────────────┐
                    │  classifyState()       │
                    │  Plot & save figures   │
                    │  Print summary table   │
                    └────────────────────────┘
```

---

## Related Documentation

- [Arduino firmware](../Tinkercad%20Simulation/IIOT%20PROJECT%20ARDUINO%20CODE/README.md) — sensor thresholds and serial format  
- [Tinkercad Simulation](../Tinkercad%20Simulation/README.md) — how to generate serial data for Section 2  
- [Project root README](../README.md) — full system overview  
