/*
 * ============================================================
 *  IoT Fire Detection System — FINAL WORKING VERSION
 *  22K-4148 Shayan | NUCES Karachi | IoT Section 8-A
 * ============================================================
 *
 * FIRE STATE REQUIRES EITHR:
 * ─────────────────────────────────────
 *    a) Flame (LDR high) OR
 *    b) BOTH temp high AND gas high together
 *
 *  SAFE STATE WHEN:
 *  ─────────────────────────────────────
 *  1. TMP36  → click it → drag slider to 25°C (middle-ish)
 *  2. MQ-2   → click it → drag potentiometer to far LEFT (minimum)
 *  3. LDR    → click it → drag light slider to 0% (dark)
 *  4. Wait 6 seconds for warm-up → LCD shows "STATUS: SAFE"
 *
 *  Open Serial Monitor to see LIVE readings and exact ADC values.
 *  This tells you EXACTLY why the state is what it is.
 * ============================================================
 *
 *  PIN MAP (your actual circuit):
 *  A0  → TMP36 (center pin)
 *  A1  → MQ-2  (AOUT)
 *  A2  → LDR / Photoresistor
 *  D2  → Push Button (to GND)
 *  D5  → Servo Signal
 *  D6  → DC Motor (via transistor)
 *  D8  → Buzzer (+)
 *  D9  → Green LED  (220Ω → GND)
 *  D10 → Yellow LED (220Ω → GND)
 *  D11 → Red LED    (220Ω → GND)
 *  D12 → LCD RS
 *  D13 → LCD EN
 *  D7  → LCD D4
 *  D4  → LCD D5
 *  D3  → LCD D6
 *  A3  → LCD D7 
 * ============================================================
 */

#include <LiquidCrystal.h>
#include <Servo.h>

// ── PINS ──────────────────────────────────────────────────
#define TMP36_PIN      A0
#define GAS_PIN        A1
#define LDR_PIN        A2
#define BUTTON_PIN     2
#define SERVO_PIN      5
#define MOTOR_PIN      6
#define BUZZER_PIN     8
#define LED_GREEN      9
#define LED_YELLOW     10
#define LED_RED        11

// LCD: RS=12, EN=13, D4=7, D5=4, D6=3, D7=A3
LiquidCrystal lcd(12, 13, 7, 4, 3, A3);
Servo doorServo;

// ── THRESHOLDS ─────────────────────────────────────────────
// These are conservative — easy to trigger in Tinkercad demo
// Temp: TMP36 at 25°C = ADC ~154. Slide to 40°C for warning.
#define TEMP_WARN_C     38.0   // warning above this
#define TEMP_FIRE_C     55.0   // fire above this

// Gas: MQ-2 potentiometer all left ≈ ADC 0-50 (safe)
//      Turn pot to middle ≈ 400-500 (warning)
//      Turn pot to right  ≈ 700+ (fire)
#define GAS_WARN        300
#define GAS_FIRE        600

// LDR: completely dark ≈ ADC 0-30 (safe, no flame)
//      bright light    ≈ ADC 700+ (fire simulation)
#define LDR_FIRE        650

// ── STATE CONSTANTS ────────────────────────────────────────
#define SAFE    0
#define WARNING 1
#define FIRE    2

// ── GLOBALS ────────────────────────────────────────────────
int  currentState = SAFE;
bool doorOpen     = false;

// Timing
unsigned long lastReadMs   = 0;
unsigned long lastLcdMs    = 0;
unsigned long bootTime     = 0;
const unsigned long READ_EVERY = 500;   // read sensors every 500ms
const unsigned long LCD_EVERY  = 800;   // refresh LCD every 800ms
const unsigned long WARMUP_MS  = 6000;  // ignore MQ-2 for first 6s

// Warning buzzer pattern
unsigned long buzzToggleMs = 0;
bool          buzzState    = false;

// ─────────────────────────────────────────────────────────
void setup() {
  Serial.begin(9600);
  delay(100);

  // Print header for Serial Monitor
  Serial.println();
  Serial.println(F("========================================"));
  Serial.println(F(" IoT Fire Detection — DEBUG OUTPUT"));
  Serial.println(F("========================================"));
  Serial.println(F("Format: Temp(C) | Gas(ADC) | LDR(ADC) | State"));
  Serial.println(F("Safe: Temp<38 AND Gas<300 AND LDR<650"));
  Serial.println(F("========================================"));

  // Pin modes
  pinMode(BUTTON_PIN, INPUT_PULLUP);
  pinMode(BUZZER_PIN, OUTPUT);
  pinMode(LED_GREEN,  OUTPUT);
  pinMode(LED_YELLOW, OUTPUT);
  pinMode(LED_RED,    OUTPUT);
  pinMode(MOTOR_PIN,  OUTPUT);

  // Start everything OFF
  allOff();

  // Servo
  doorServo.attach(SERVO_PIN);
  doorServo.write(0);  // closed

  // LCD
  lcd.begin(16, 2);
  lcd.clear();
  lcd.setCursor(0, 0); lcd.print("  Fire System   ");
  lcd.setCursor(0, 1); lcd.print("  Starting...   ");
  delay(1500);

  bootTime = millis();
  runSelfTest();
}

// ─────────────────────────────────────────────────────────
void loop() {
  unsigned long now = millis();

  // ── Read sensors every READ_EVERY ms ──
  if (now - lastReadMs >= READ_EVERY) {
    lastReadMs = now;

    // Read raw values
    float tempC  = readTMP36();
    int   gasADC = analogRead(GAS_PIN);
    int   ldrADC = analogRead(LDR_PIN);
    bool  btnPressed = (digitalRead(BUTTON_PIN) == LOW);

    // During warm-up: zero out gas so MQ-2 spike doesn't trigger
    bool  warmedUp = (now - bootTime) > WARMUP_MS;
    int   gasEff   = warmedUp ? gasADC : 0;

    // ── Serial debug — print EVERYTHING ──
    Serial.print(F("Temp: "));
    Serial.print(tempC, 1);
    Serial.print(F("C  Gas: "));
    Serial.print(gasADC);
    if (!warmedUp) Serial.print(F("(warmup)"));
    Serial.print(F("  LDR: "));
    Serial.print(ldrADC);
    Serial.print(F("  Btn: "));
    Serial.print(btnPressed ? F("YES") : F("no"));
    Serial.print(F("  → "));

    // ── Determine state ──
    int newState = getState(tempC, gasEff, ldrADC, btnPressed);
    currentState = newState;

    // Print state name
    if      (newState == SAFE)    Serial.println(F("SAFE"));
    else if (newState == WARNING) Serial.println(F("WARNING"));
    else                          Serial.println(F("FIRE"));

    // ── Apply response ──
    applyResponse(currentState, tempC, gasADC, ldrADC);
  }
}

// ─────────────────────────────────────────────────────────
// STATE LOGIC — THE CRITICAL FIX
// ─────────────────────────────────────────────────────────
/*
 * SAFE STATE requires ALL of these to be true simultaneously:
 *   - Temperature < TEMP_WARN_C  (below 38°C)
 *   - Gas ADC     < GAS_WARN     (below 500)
 *   - LDR ADC     < LDR_FIRE     (below 650, i.e. not bright)
 *   - Button not pressed
 *
 * WARNING: any one sensor in warning range (but not fire level)
 *
 * FIRE: button pressed, OR LDR bright, OR
 *       (BOTH temp AND gas above fire thresholds)
 *       NOTE: temp alone does NOT trigger fire
 */
int getState(float temp, int gas, int ldr, bool btn) {

  // Manual override → always FIRE
  if (btn) return FIRE;

  // LDR bright = simulated flame → FIRE
  bool flameSeen = (ldr >= LDR_FIRE);
  if (flameSeen) return FIRE;

  // Both temp AND gas high → FIRE
  bool tempFire = (temp >= TEMP_FIRE_C);
  bool gasFire  = (gas  >= GAS_FIRE);
  if (tempFire && gasFire) return FIRE;

  // Any single sensor in warning range → WARNING
  bool tempWarn = (temp >= TEMP_WARN_C);
  bool gasWarn  = (gas  >= GAS_WARN);
  if (tempWarn || gasWarn) return WARNING;

  // Everything normal → SAFE
  return SAFE;
}

// ─────────────────────────────────────────────────────────
// RESPONSE
// ─────────────────────────────────────────────────────────
void applyResponse(int state, float temp, int gas, int ldr) {
  unsigned long now = millis();

  if (state == SAFE) {
    // ── Turn EVERYTHING off first ──
    allOff();
    // Then only green LED on
    digitalWrite(LED_GREEN, HIGH);

    // Door back to closed
    if (doorOpen) { doorServo.write(0); doorOpen = false; }

    // LCD
    if (now - lastLcdMs > LCD_EVERY) {
      lastLcdMs = now;
      lcd.clear();
      lcd.setCursor(0, 0); lcd.print("  STATUS: SAFE  ");
      lcd.setCursor(0, 1);
      lcd.print("T:"); lcd.print((int)temp);
      lcd.print("C G:"); lcd.print(gas);
      lcd.print("      ");
    }
  }

  else if (state == WARNING) {
    // Green off, Red off, Yellow on
    digitalWrite(LED_GREEN,  LOW);
    digitalWrite(LED_RED,    LOW);
    digitalWrite(LED_YELLOW, HIGH);
    // Motor off in warning
    digitalWrite(MOTOR_PIN,  LOW);
    // Door closed
    if (doorOpen) { doorServo.write(0); doorOpen = false; }

    // Slow beep: on 300ms, off 1200ms
    if (!buzzState && (now - buzzToggleMs > 1200)) {
      tone(BUZZER_PIN, 1000);
      buzzState = true;
      buzzToggleMs = now;
    } else if (buzzState && (now - buzzToggleMs > 300)) {
      noTone(BUZZER_PIN);
      digitalWrite(BUZZER_PIN, LOW);
      buzzState = false;
      buzzToggleMs = now;
    }

    // LCD
    if (now - lastLcdMs > LCD_EVERY) {
      lastLcdMs = now;
      lcd.clear();
      lcd.setCursor(0, 0); lcd.print("** WARNING!  ** ");
      lcd.setCursor(0, 1);
      lcd.print("T:"); lcd.print((int)temp);
      lcd.print("C G:"); lcd.print(gas);
      lcd.print("      ");
    }
  }

  else {  // FIRE
    // Green off, Yellow off, Red on
    digitalWrite(LED_GREEN,  LOW);
    digitalWrite(LED_YELLOW, LOW);
    digitalWrite(LED_RED,    HIGH);
    // Continuous loud alarm
    tone(BUZZER_PIN, 2500);
    // Sprinkler ON
    digitalWrite(MOTOR_PIN, HIGH);
    // Door open
    if (!doorOpen) { doorServo.write(90); doorOpen = true; }

    // LCD
    if (now - lastLcdMs > LCD_EVERY) {
      lastLcdMs = now;
      lcd.clear();
      lcd.setCursor(0, 0); lcd.print("!!! FIRE ALERT !");
      lcd.setCursor(0, 1); lcd.print(" EVACUATE NOW!! ");
    }
  }
}

// ─────────────────────────────────────────────────────────
// HELPERS
// ─────────────────────────────────────────────────────────

// TMP36: Vout = ADC * 5.0/1023.0, Temp = (Vout - 0.5) * 100
float readTMP36() {
  int   raw  = analogRead(TMP36_PIN);
  float volt = raw * (5.0 / 1023.0);
  return (volt - 0.5) * 100.0;
}

// Turn off every output pin completely
void allOff() {
  noTone(BUZZER_PIN);
  digitalWrite(BUZZER_PIN, LOW);
  digitalWrite(LED_GREEN,  LOW);
  digitalWrite(LED_YELLOW, LOW);
  digitalWrite(LED_RED,    LOW);
  digitalWrite(MOTOR_PIN,  LOW);
  buzzState = false;
}

// Quick self-test at startup — ends with allOff()
void runSelfTest() {
  Serial.println(F("Running self-test..."));
  lcd.clear();
  lcd.setCursor(0, 0); lcd.print("  Self Test...  ");

  digitalWrite(LED_GREEN,  HIGH); delay(350); digitalWrite(LED_GREEN,  LOW);
  digitalWrite(LED_YELLOW, HIGH); delay(350); digitalWrite(LED_YELLOW, LOW);
  digitalWrite(LED_RED,    HIGH); delay(350); digitalWrite(LED_RED,    LOW);

  tone(BUZZER_PIN, 1500, 250); delay(350);
  noTone(BUZZER_PIN); digitalWrite(BUZZER_PIN, LOW);

  doorServo.write(60); delay(500);
  doorServo.write(0);  delay(500);

  digitalWrite(MOTOR_PIN, HIGH); delay(400);
  digitalWrite(MOTOR_PIN, LOW);

  // IMPORTANT: leave everything off
  allOff();

  lcd.clear();
  lcd.setCursor(0, 0); lcd.print("  Test DONE!    ");
  lcd.setCursor(0, 1); lcd.print("Warming up 6s...");
  Serial.println(F("Self-test done. Warming up MQ-2 (6 seconds)..."));
  delay(1000);
  lcd.clear();
}
