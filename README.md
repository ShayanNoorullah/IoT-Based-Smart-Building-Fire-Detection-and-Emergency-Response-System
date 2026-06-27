# IoT-Based Smart Building Fire Detection and Emergency Response System

An end-to-end Industrial IoT (IIoT) project that detects fire hazards in a smart building using multi-sensor fusion, triggers automated emergency responses, and provides MATLAB-based performance analysis and visualization.

**Author:** 22K-4148 Shayan  
**Institution:** NUCES Karachi 
**License:** [MIT](LICENSE)

---

## Overview

This system simulates a smart-building fire safety platform. Three environmental sensors continuously monitor temperature, smoke/gas, and light (as a flame proxy). A state machine classifies conditions as **SAFE**, **WARNING**, or **FIRE**, and drives actuators accordingly:

| State   | LEDs        | Buzzer        | Sprinkler (motor) | Door (servo) |
|---------|-------------|---------------|-------------------|--------------|
| SAFE    | Green ON    | Off           | Off               | Closed       |
| WARNING | Yellow ON   | Slow beep     | Off               | Closed       |
| FIRE    | Red ON      | Continuous    | On                | Open (90°)   |

A manual push-button override forces **FIRE** state for testing and demonstrations.

---

## Project Structure

```
IoT-Based-Smart-Building-Fire-Detection-and-Emergency-Response-System/
├── README.md                          ← You are here
├── LICENSE
├── Tinkercad Simulation/              ← Circuit design + Arduino firmware
│   ├── README.md
│   ├── IOT PROJECT.brd
│   ├── IOT PROJECT TINKERCAD SIMULATION.png
│   └── IIOT PROJECT ARDUINO CODE/
│       ├── README.md
│       └── IIOT PROJECT ARDUINO CODE.ino
├── MATLAB SIMULATION/                 ← Data analysis & performance charts
│   ├── README.md
│   ├── fire_serial_analysis.m
│   └── fig*.png                       ← Generated output figures
└── Demo, Presentation & Report/       ← Academic deliverables
    ├── README.md
    ├── Demo Video.mp4
    ├── Fire_Detection_Presentation.pptx
    └── IIOT PROJECT Report.docx
```

---

## System Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        SENSOR LAYER                              │
│  TMP36 (Temp)    MQ-2 (Gas/Smoke)    LDR (Flame proxy)          │
│     A0               A1                  A2                      │
└──────────────────────────┬──────────────────────────────────────┘
                           │
┌──────────────────────────▼──────────────────────────────────────┐
│                   ARDUINO UNO (Firmware)                         │
│  • Read sensors every 500 ms                                     │
│  • MQ-2 warm-up period (6 s after boot)                          │
│  • State machine: SAFE → WARNING → FIRE                          │
│  • Serial debug output @ 9600 baud                               │
└──────────────────────────┬──────────────────────────────────────┘
                           │
        ┌──────────────────┼──────────────────┐
        ▼                  ▼                  ▼
┌──────────────┐  ┌──────────────┐  ┌──────────────────┐
│  ACTUATORS   │  │  LCD Display │  │  Serial Monitor  │
│ LEDs/Buzzer  │  │  16×2 status │  │  (Tinkercad/IDE) │
│ Motor/Servo  │  │              │  │                  │
└──────────────┘  └──────────────┘  └────────┬─────────┘
                                              │
┌─────────────────────────────────────────────▼─────────────────┐
│              MATLAB ANALYSIS (fire_serial_analysis.m)          │
│  Simulated data │ CSV import │ Live serial capture             │
│  → Timeline plots, state charts, accuracy & response metrics   │
└────────────────────────────────────────────────────────────────┘
```

---

## Fire Detection Logic

Fire is declared when **any** of these conditions is true:

1. **Manual override** — push button pressed (D2, active LOW)
2. **Flame detected** — LDR ADC ≥ 650 (bright light simulates flame)
3. **Combined hazard** — temperature ≥ 55 °C **and** gas ADC ≥ 600

Warning is declared when temperature ≥ 38 °C **or** gas ADC ≥ 300 (without meeting fire criteria).

> Temperature alone does **not** trigger FIRE — this reduces false alarms from isolated heat sources.

---

## Quick Start

### 1. Run the Tinkercad simulation

1. Open [Tinkercad Circuits](https://www.tinkercad.com/circuits).
2. Import or recreate the circuit from `Tinkercad Simulation/IOT PROJECT.brd`.
3. Copy the Arduino sketch from `IIOT PROJECT ARDUINO CODE/IIOT PROJECT ARDUINO CODE.ino`.
4. Start the simulation and open the Serial Monitor (9600 baud).

**Safe-state demo settings (after 6 s warm-up):**

- TMP36 → ~25 °C  
- MQ-2 potentiometer → far left (minimum)  
- LDR light slider → 0 % (dark)

See [Tinkercad Simulation/README.md](Tinkercad%20Simulation/README.md) for full wiring and pin map.

### 2. Run MATLAB analysis

```matlab
cd('MATLAB SIMULATION')
fire_serial_analysis
```

Section 1 runs without hardware and generates all performance figures. See [MATLAB SIMULATION/README.md](MATLAB%20SIMULATION/README.md) for CSV import and live serial options.

### 3. Review deliverables

Presentation slides, written report, and demo video are in [Demo, Presentation & Report/](Demo%2C%20Presentation%20%26%20Report/README.md).

---

## Hardware / Pin Summary

| Pin  | Component              |
|------|------------------------|
| A0   | TMP36 temperature      |
| A1   | MQ-2 gas (AOUT)        |
| A2   | LDR photoresistor      |
| A3   | LCD D7                 |
| D2   | Push button → GND      |
| D3–D4, D7, D12–D13 | LCD (RS, EN, D4–D7) |
| D5   | Servo (door)           |
| D6   | DC motor (sprinkler)   |
| D8   | Buzzer                 |
| D9   | Green LED              |
| D10  | Yellow LED             |
| D11  | Red LED                |

---

## Threshold Reference

| Parameter      | Warning | Fire  |
|----------------|---------|-------|
| Temperature    | 38 °C   | 55 °C |
| Gas (MQ-2 ADC) | 300     | 600   |
| LDR (flame)    | —       | 650   |

---

## Dependencies

| Component | Requirement |
|-----------|-------------|
| Tinkercad | Free Autodesk account |
| Arduino   | `LiquidCrystal`, `Servo` (built-in libraries) |
| MATLAB    | R2019b+ recommended (`serialport` for live capture) |

---

## Folder Documentation

Each major folder has its own README with detailed instructions:

- [Tinkercad Simulation](Tinkercad%20Simulation/README.md) — circuit, simulation, and firmware overview  
- [IIOT PROJECT ARDUINO CODE](Tinkercad%20Simulation/IIOT%20PROJECT%20ARDUINO%20CODE/README.md) — sketch API, state machine, and debug guide  
- [MATLAB SIMULATION](MATLAB%20SIMULATION/README.md) — analysis script, figures, and data import  
- [Demo, Presentation & Report](Demo%2C%20Presentation%20%26%20Report/README.md) — academic deliverables index  

---

## License

This project is released under the [MIT License](LICENSE). Copyright (c) 2026 Shayan.
