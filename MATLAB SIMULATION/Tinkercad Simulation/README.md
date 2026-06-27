# Tinkercad Simulation

This folder contains the complete hardware simulation of the IoT Fire Detection System: the circuit schematic, a visual reference screenshot, and the Arduino firmware that drives all sensors and actuators.

---

## Contents

| File / Folder | Description |
|---------------|-------------|
| `IOT PROJECT.brd` | Tinkercad circuit board export — breadboard layout and component wiring |
| `IOT PROJECT TINKERCAD SIMULATION.png` | Screenshot of the assembled Tinkercad circuit for quick reference |
| `IIOT PROJECT ARDUINO CODE/` | Arduino sketch (`.ino`) — see [nested README](IIOT%20PROJECT%20ARDUINO%20CODE/README.md) |

---

## Circuit Overview

The simulation models a smart-building fire safety node built around an **Arduino Uno** with three analog sensors, a 16×2 LCD, status LEDs, a buzzer, a servo (emergency door), and a DC motor (sprinkler pump).

```
                    ┌─────────────┐
   TMP36 ──────────►│ A0          │
   MQ-2  ──────────►│ A1          │
   LDR   ──────────►│ A2          │     Arduino Uno
   Button ─────────►│ D2          │──────────────► Serial @ 9600
   Servo ──────────►│ D5          │
   Motor ──────────►│ D6          │
   Buzzer ─────────►│ D8          │
   LEDs ───────────►│ D9, D10, D11 │
   LCD ────────────►│ D3,D4,D7,D12,D13,A3 │
                    └─────────────┘
```

---

## How to Open in Tinkercad

1. Go to [https://www.tinkercad.com/circuits](https://www.tinkercad.com/circuits) and sign in.
2. Click **Create** → **Circuit**.
3. Either:
   - **Import** the `IOT PROJECT.brd` file if your Tinkercad version supports board import, or
   - Use `IOT PROJECT TINKERCAD SIMULATION.png` as a visual guide to place components manually.
4. Add an **Arduino Uno** and wire components per the pin map below.
5. Open the code editor, paste the contents of `IIOT PROJECT ARDUINO CODE/IIOT PROJECT ARDUINO CODE.ino`, and click **Start Simulation**.

---

## Pin Map

| Arduino Pin | Connected To | Notes |
|-------------|--------------|-------|
| **A0** | TMP36 center pin | Temperature sensor (analog) |
| **A1** | MQ-2 AOUT | Gas/smoke sensor (analog) |
| **A2** | LDR / photoresistor | Flame substitute — bright = fire |
| **A3** | LCD D7 | Data line (unusual but matches this build) |
| **D2** | Push button | One leg to D2, other to GND; `INPUT_PULLUP` |
| **D3** | LCD D6 | |
| **D4** | LCD D5 | |
| **D5** | Servo signal | Door: 0° = closed, 90° = open |
| **D6** | DC motor (via transistor) | Sprinkler simulation |
| **D7** | LCD D4 | |
| **D8** | Buzzer (+) | Active during WARNING and FIRE |
| **D9** | Green LED + 220 Ω → GND | SAFE indicator |
| **D10** | Yellow LED + 220 Ω → GND | WARNING indicator |
| **D11** | Red LED + 220 Ω → GND | FIRE indicator |
| **D12** | LCD RS | |
| **D13** | LCD EN | |

**Power:** TMP36, MQ-2, LDR, and LCD use 5 V and GND as appropriate. MQ-2 may need a warm-up period (handled in firmware — 6 seconds after boot).

---

## Simulation Demo Guide

### Achieving SAFE state

After the 6-second MQ-2 warm-up and self-test:

1. **TMP36** — click the sensor, set temperature slider to ~25 °C.
2. **MQ-2** — click the sensor, drag the onboard potentiometer to the **far left** (minimum reading).
3. **LDR** — click the photoresistor, set light slider to **0 %** (dark).
4. LCD should display `STATUS: SAFE` with green LED on.

### Triggering WARNING

Raise **only** temperature above 38 °C, **or** turn the MQ-2 potentiometer toward the middle (ADC ~300+). Yellow LED and slow buzzer activate.

### Triggering FIRE

Any of:

- Press the **push button** (instant FIRE override).
- Set **LDR** light to maximum (simulates visible flame).
- Set **both** TMP36 above 55 °C **and** MQ-2 potentiometer far right (ADC 600+).

Red LED, continuous buzzer, sprinkler motor ON, and servo opens the door to 90°.

---

## Serial Monitor

Open the Serial Monitor at **9600 baud** while simulating. Each line prints:

```
Temp: 25.0C  Gas: 45  LDR: 12  Btn: no  → SAFE
```

During the first 6 seconds, gas reads as `(warmup)` and is ignored for state decisions.

---

## Self-Test Sequence

On boot, the firmware runs a brief self-test:

1. Cycles green → yellow → red LEDs  
2. Short buzzer tone  
3. Servo sweeps open then closes  
4. Motor pulses once  
5. LCD shows "Warming up 6s..."

All outputs are turned off before normal operation begins.

---

## Libraries Required

| Library | Purpose |
|---------|---------|
| `LiquidCrystal` | 16×2 LCD display (built into Arduino IDE) |
| `Servo` | Door servo control (built into Arduino IDE) |

No external library installation is needed for Tinkercad or standard Arduino IDE.

---

## Related Documentation

- [Arduino sketch details](IIOT%20PROJECT%20ARDUINO%20CODE/README.md) — state machine, thresholds, and function reference  
- [MATLAB analysis](../MATLAB%20SIMULATION/README.md) — process serial output for charts and metrics  
- [Project root README](../README.md) — full system overview  
