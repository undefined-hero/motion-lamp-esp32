/*
 * Motion lamp: ESP32 + DFRobot C4002 mmWave presence sensor + 5 V relay.
 *
 * The lamp is on while the sensor reports presence and off otherwise.
 *
 * Board: "ESP32 Dev Module" (Arduino IDE, esp32 core by Espressif).
 * Library (only if USE_SENSOR_UART is true): DFRobot_C4002
 *   https://github.com/DFRobot/DFRobot_C4002
 *
 * Wiring:
 *   C4002 OUT  -> GPIO 27 (input)
 *   C4002 TX   -> GPIO 33 (ESP32 RX)   optional, for sensor settings
 *   C4002 RX   -> GPIO 32 (ESP32 TX)   optional, for sensor settings
 *   Relay IN   -> GPIO 26 (output)
 *   C4002 VIN, Relay VCC, Relay COM -> 5V
 *   All GND together.
 *
 * ESP32 GPIOs are 3.3 V only. Never connect 5 V to a GPIO pin.
 */

// ---- Pins ----
const int SENSOR_PIN  = 27;  // C4002 OUT
const int RELAY_PIN   = 26;  // Relay module IN
const int SENSOR_RX   = 33;  // ESP32 RX  <- C4002 TX (any free GPIO works)
const int SENSOR_TX   = 32;  // ESP32 TX  -> C4002 RX (any free GPIO works, not 34-39)

// ---- Relay polarity ----
// Many relay modules (including Songle SRD-05VDC-SL-C boards with an H/L
// jumper set to "L") switch ON when IN is pulled LOW.
//   true  -> LOW turns the relay on  (jumper on L / "low level trigger")
//   false -> HIGH turns the relay on (jumper on H / "high level trigger")
// If the lamp behaves inverted (on when nobody is there), flip this value
// or move the jumper on the relay module.
const bool RELAY_ACTIVE_LOW = true;

// ---- Timing ----
// Extra time the lamp stays on after the sensor stops reporting presence.
// The C4002 has its own hold time too (SENSOR_DISAPPEAR_DELAY_S below);
// set to 0 to rely only on the sensor.
const unsigned long OFF_DELAY_MS = 0;

// ---- C4002 settings over UART ----
// Set to true after wiring sensor TX/RX to GPIO 33/32 and installing the
// DFRobot_C4002 library. The settings are sent to the sensor on every boot.
#define USE_SENSOR_UART true

// Detection range in cm (0..1100). Anything farther than MAX is ignored.
// Reduce MAX so the radar doesn't see the next room or the hallway.
const uint16_t SENSOR_RANGE_MIN_CM = 30;  // ignore things right at the sensor (wires, enclosure)
const uint16_t SENSOR_RANGE_MAX_CM = 400;

// Seconds the sensor keeps OUT high after the person is gone.
const uint16_t SENSOR_DISAPPEAR_DELAY_S = 10;

// Sensitivity: 0 = low, 1 = mid, 2 = high.
const uint8_t SENSOR_MOTION_SENSITIVITY   = 1;
const uint8_t SENSOR_PRESENCE_SENSITIVITY = 1;

// Environment calibration: teaches the sensor what the empty room looks like
// (fans, curtains, reflections). Set to true, upload, LEAVE THE ROOM within
// 10 s and stay out for ~40 s. Then set back to false and upload again.
const bool SENSOR_RUN_CALIBRATION = false;

// Print state changes and sensor readings to Serial Monitor (115200 baud).
const bool DEBUG = true;

#if USE_SENSOR_UART
#include "DFRobot_C4002.h"
DFRobot_C4002 c4002(&Serial2, 115200, SENSOR_RX, SENSOR_TX);
bool sensorUartOk = false;
#endif

bool lampOn = false;
unsigned long lastPresenceMs = 0;

void setRelay(bool on) {
  bool level = RELAY_ACTIVE_LOW ? !on : on;
  digitalWrite(RELAY_PIN, level ? HIGH : LOW);
}

#if USE_SENSOR_UART
void report(const char *name, bool ok) {
  if (!DEBUG) return;
  Serial.print(name);
  Serial.println(ok ? ": OK" : ": FAILED");
}

void configureSensor() {
  // Try a few times: the sensor needs a moment after power-up.
  for (int i = 0; i < 5 && !sensorUartOk; i++) {
    sensorUartOk = c4002.begin();  // no outPin: we read GPIO 27 ourselves
    if (!sensorUartOk) delay(500);
  }
  if (!sensorUartOk) {
    if (DEBUG) Serial.println("C4002 UART not responding. Check TX/RX wires (sensor TX->33, RX->32). Using OUT pin with sensor defaults.");
    return;
  }
  if (DEBUG) Serial.println("C4002 UART connected");

  report("Out pin mode (motion or presence)", c4002.setOutPinMode(eOutpinMode3));
  delay(50);
  report("Detect range", c4002.setDetectRange(SENSOR_RANGE_MIN_CM, SENSOR_RANGE_MAX_CM));
  delay(50);
  report("Disappear delay", c4002.setTargetDisappearDelay(SENSOR_DISAPPEAR_DELAY_S));
  delay(50);
  report("Motion sensitivity", c4002.setSensitivity(eMotionDistGate, (eThreshGroup_t)SENSOR_MOTION_SENSITIVITY));
  delay(50);
  report("Presence sensitivity", c4002.setSensitivity(ePresenceDistGate, (eThreshGroup_t)SENSOR_PRESENCE_SENSITIVITY));
  delay(50);
  report("Report period 1 s", c4002.setReportPeriod(10));
  delay(50);

  if (SENSOR_RUN_CALIBRATION) {
    if (DEBUG) Serial.println("Calibration starts in 10 s and lasts 30 s. LEAVE THE ROOM NOW.");
    c4002.startEnvCalibration(10, 30);
  }

  if (DEBUG) {
    sConfigParams_t cfg = c4002.getAllConfigParams();
    Serial.print("Range: ");
    Serial.print(cfg.curDetectRange.closest);
    Serial.print("..");
    Serial.print(cfg.curDetectRange.farthest);
    Serial.print(" cm, disappear delay: ");
    Serial.print(cfg.curTargetDisappearDelayTime);
    Serial.println(" s");
  }
}

// Prints the sensor state reported over UART, only when it changes.
// (Distances from the library are not printed: on ESP32 they come out wrong.)
void printSensorReadings() {
  static int lastState = -1;
  sRetResult_t r = c4002.getNoteInfo();
  if (r.noteType == eCalibration) {
    Serial.print("Calibration countdown: ");
    Serial.print(r.calibCountdown);
    Serial.println(" s");
    return;
  }
  if (r.noteType != eResult) return;

  int st = (int)c4002.getTargetState();
  if (st == lastState) return;
  lastState = st;

  Serial.print("Sensor: ");
  if (st == eNoTarget) Serial.println("no target");
  else if (st == ePresence) Serial.println("static presence");
  else if (st == eMotion) Serial.println("motion");
  else Serial.println(st);
}
#endif

void setup() {
  // Set the "off" level before switching the pin to output,
  // so the lamp doesn't flash on boot.
  digitalWrite(RELAY_PIN, RELAY_ACTIVE_LOW ? HIGH : LOW);
  pinMode(RELAY_PIN, OUTPUT);
  setRelay(false);

  pinMode(SENSOR_PIN, INPUT_PULLDOWN);

  if (DEBUG) {
    Serial.begin(115200);
    delay(200);
    Serial.println("Motion lamp started");
  }

#if USE_SENSOR_UART
  configureSensor();
#endif
}

void loop() {
  bool presence = digitalRead(SENSOR_PIN) == HIGH;
  unsigned long now = millis();

  if (presence) {
    lastPresenceMs = now;
  }

  bool shouldBeOn = presence || (lastPresenceMs != 0 && now - lastPresenceMs < OFF_DELAY_MS);

  if (shouldBeOn != lampOn) {
    lampOn = shouldBeOn;
    setRelay(lampOn);
    if (DEBUG) {
      Serial.println(lampOn ? "Presence -> lamp ON" : "No presence -> lamp OFF");
    }
  }

#if USE_SENSOR_UART
  if (DEBUG && sensorUartOk) {
    printSensorReadings();
  }
#endif

  delay(50);
}
