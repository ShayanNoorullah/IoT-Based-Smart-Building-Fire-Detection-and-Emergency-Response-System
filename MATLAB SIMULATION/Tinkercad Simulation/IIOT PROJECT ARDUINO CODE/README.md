# IIOT PROJECT ARDUINO CODE

Arduino firmware for the IoT Smart Building Fire Detection and Emergency Response System. This sketch reads three environmental sensors, classifies the building state, and drives all emergency actuators and the status LCD.

**File:** `IIOT PROJECT ARDUINO CODE.ino`  
**Target:** Arduino Uno (Tinkercad or physical hardware)  
**Baud rate:** 9600  
**Author:** 22K-4148 Shayan | NUCES Karachi | IoT Section 8-A

---

## Purpose

This firmware implements a real-time fire monitoring loop that:

1. Samples TMP36, MQ-2, and LDR every **500 ms**
2. Applies a **6-second MQ-2 warm-up** to ignore startup spikes
3. Classifies system state as **SAFE (0)**, **WARNING (1)**, or **FIRE (2)**
4. Activates LEDs, buzzer, sprinkler motor, and door servo per state
5. Refreshes a 16×2 LCD every **800 ms**
6. Prints debug lines to Serial for Tinkercad demos and MATLAB data capture

---

## State Machine

```
                    ┌──────────────┐
                    │ Button LOW?  │──yes──► FIRE
                    └──────┬───────┘
                           │ no
                    ┌──────▼───────┐
                    │ LDR ≥ 650?   │──yes──► FIRE
                    └──────┬───────┘
                           │ no
              ┌────────────▼────────────┐
              │ Temp ≥ 55 AND Gas ≥ 600?│──yes──► FIRE
              └────────────┬────────────┘
                           │ no
              ┌────────────▼────────────┐
              │ Temp ≥ 38 OR Gas ≥ 300? │──yes──► WARNING
              └────────────┬────────────┘
                           │ no
                      ┌────▼────┐
                      │  SAFE   │
                      └─────────┘
```

> **Design note:** Temperature alone cannot trigger FIRE. Fire requires flame (LDR), manual override, or simultaneous high temperature **and** high gas — reducing false alarms.

---

## Threshold Constants

Defined at the top of the sketch:

| Constant | Value | Meaning |
|----------|-------|---------|
| `TEMP_WARN_C` | 38.0 | Warning temperature (°C) |
| `TEMP_FIRE_C` | 55.0 | Fire temperature threshold (°C) |
| `GAS_WARN` | 300 | MQ-2 ADC warning level |
| `GAS_FIRE` | 600 | MQ-2 ADC fire level |
| `LDR_FIRE` | 650 | LDR ADC flame threshold |

---

## Pin Definitions

```cpp
#define TMP36_PIN   A0
#define GAS_PIN     A1
#define LDR_PIN     A2
#define BUTTON_PIN  2
#define SERVO_PIN   5
#define MOTOR_PIN   6
#define BUZZER_PIN  8
#define LED_GREEN   9
#define LED_YELLOW  10
#define LED_RED     11

LiquidCrystal lcd(12, 13, 7, 4, 3, A3);  // RS, EN, D4, D5, D6, D7
```

---

## Function Reference

| Function | Description |
|----------|-------------|
| `setup()` | Initializes Serial, pins, servo, LCD; runs `runSelfTest()`; records `bootTime` |
| `loop()` | Main timing loop — reads sensors, computes state, calls `applyResponse()` |
| `getState(temp, gas, ldr, btn)` | Returns `SAFE`, `WARNING`, or `FIRE` based on sensor values |
| `applyResponse(state, ...)` | Drives LEDs, buzzer, motor, servo, and LCD for the current state |
| `readTMP36()` | Converts A0 ADC to °C: `((raw * 5.0/1023.0) - 0.5) * 100.0` |
| `allOff()` | Disables all outputs (buzzer, LEDs, motor) |
| `runSelfTest()` | Startup hardware check — LED cycle, tone, servo sweep, motor pulse |

---

## Response Behavior by State

### SAFE (`currentState == 0`)

- Green LED ON; all other outputs OFF
- Servo returns to 0° (door closed)
- LCD: `STATUS: SAFE` + live temp/gas on line 2

### WARNING (`currentState == 1`)

- Yellow LED ON
- Slow buzzer: 300 ms ON, 1200 ms OFF at 1000 Hz
- Motor and sprinkler OFF; door stays closed
- LCD: `** WARNING! **`

### FIRE (`currentState == 2`)

- Red LED ON
- Continuous buzzer at 2500 Hz
- Motor ON (sprinkler)
- Servo to 90° (door open)
- LCD: `!!! FIRE ALERT !` / `EVACUATE NOW!!`

---

## Timing Constants

| Constant | Value | Purpose |
|----------|-------|---------|
| `READ_EVERY` | 500 ms | Sensor polling interval |
| `LCD_EVERY` | 800 ms | LCD refresh rate |
| `WARMUP_MS` | 6000 ms | MQ-2 stabilization period |

During warm-up, `gasEff` is forced to 0 so elevated MQ-2 readings do not false-trigger.

---

## Serial Debug Format

```
Temp: 25.0C  Gas: 45  LDR: 12  Btn: no  → SAFE
Temp: 42.1C  Gas: 320  LDR: 90  Btn: no  → WARNING
Temp: 58.0C  Gas: 720  LDR: 850  Btn: no  → FIRE
```

During warm-up, gas field shows `(warmup)` suffix.

---

## Upload Instructions

### Tinkercad

1. Open the circuit in Tinkercad.
2. Click the **Code** panel → switch to text mode.
3. Paste the full `.ino` contents.
4. Start simulation; open Serial Monitor at 9600 baud.

### Physical Arduino Uno

1. Open `IIOT PROJECT ARDUINO CODE.ino` in Arduino IDE.
2. Select **Tools → Board → Arduino Uno**.
3. Select the correct COM port.
4. Click **Upload**.
5. Open Serial Monitor at 9600 baud.

---

## Troubleshooting

| Symptom | Likely cause | Fix |
|---------|--------------|-----|
| Stuck in WARNING at boot | MQ-2 not warmed up | Wait 6 s; set MQ-2 pot to minimum |
| Never reaches SAFE | LDR too bright or gas too high | Set LDR to 0 %; MQ-2 pot far left |
| FIRE on high temp only | Old firmware logic | Ensure this version — temp alone must not trigger FIRE |
| LCD garbled | Wrong pin wiring | Verify `lcd(12, 13, 7, 4, 3, A3)` matches circuit |
| No serial output | Wrong baud rate | Set monitor to **9600** |

---

## Related Files

- [Tinkercad Simulation folder README](../README.md) — full circuit and demo guide  
- [MATLAB SIMULATION](../../MATLAB%20SIMULATION/README.md) — analyze serial output  
