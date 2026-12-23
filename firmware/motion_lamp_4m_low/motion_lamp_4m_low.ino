/*
 * Motion lamp: YD-RP2040 + DFRobot C4002 mmWave presence sensor + 5 V relay module (CW-025).
 *
 * The lamp is on while the sensor reports presence and off otherwise.
 *
 * Arduino IDE:
 *   Boards Manager URL:
 *     https://github.com/earlephilhower/arduino-pico/releases/download/global/package_rp2040_index.json
 *   Board: "Raspberry Pi Pico/RP2040" -> "VCC-GND YD RP2040"
 *   Library (only if USE_SENSOR_UART is true): DFRobot_C4002
 *     https://github.com/DFRobot/DFRobot_C4002
 *
 * Wiring (numbers = pin labels on the YD-RP2040 board):
 *   C4002 OUT  (yellow) -> 2   (input)
 *   C4002 TX   (blue)   -> 5   (RP2040 UART1 RX)   for sensor settings
 *   C4002 RX   (green)  -> 4   (RP2040 UART1 TX)   for sensor settings
 *   Relay IN   (white)  -> 3   (output)
 *   C4002 VIN  (red) -> Vout (VBUS),  C4002 GND (black) -> GND
 *   Relay DC+ (red) -> Vout (VBUS),  DC- (black) -> GND
 *   Relay COM (red) -> Vout (VBUS),  NO (red) -> lamp +,  lamp - -> GND
 *   Power: board USB-C only. All GND together.
 *
 * RP2040 GPIOs are 3.3 V only. Never connect 5 V to a GPIO pin.
 */

// ---- Pins ----
const int SENSOR_PIN = 2;   // C4002 OUT
const int RELAY_PIN  = 3;   // Relay module IN
const int SENSOR_TX  = 4;   // RP2040 TX -> C4002 RX  (UART1 TX: 4, 8, 20)
const int SENSOR_RX  = 5;   // RP2040 RX <- C4002 TX  (UART1 RX: 5, 9, 21)

// ---- Relay polarity ----
// The CW-025 relay module with its H/L jumper on H switches ON when IN is HIGH -> false.
// Modules that switch ON when IN is LOW (jumper on "L") -> true.
// If the lamp behaves inverted (on when nobody is there), flip this value.
const bool RELAY_ACTIVE_LOW = false;

// ---- Timing ----
// Extra time the lamp stays on after the sensor OUT goes low.
// The C4002 has its own hold time (SENSOR_DISAPPEAR_DELAY_S below).
const unsigned long OFF_DELAY_MS = 0;

// ---- C4002 settings over UART ----
// Set to false if TX/RX are not connected or the library isn't installed:
// the lamp then works from the OUT pin with the sensor's own settings.
#define USE_SENSOR_UART true

// Detection range in cm (0..1100). Lower MAX if the radar sees the next room.
// MIN ignores things right at the sensor (wires, enclosure).
const uint16_t SENSOR_RANGE_MIN_CM = 30;
const uint16_t SENSOR_RANGE_MAX_CM = 400;

// Seconds the sensor keeps OUT high after the person is gone.
const uint16_t SENSOR_DISAPPEAR_DELAY_S = 10;

// Sensitivity: 0 = low, 1 = mid, 2 = high.
// MOTION low: fewer triggers from people passing behind a wall.
// PRESENCE low: same for still people; raise to 1 if the lamp goes off while
// you sit still in the room.
const uint8_t SENSOR_MOTION_SENSITIVITY   = 0;
const uint8_t SENSOR_PRESENCE_SENSITIVITY = 0;

// Environment calibration: teaches the sensor what the empty room looks like
// (fans, curtains, reflections). Set to true, upload, LEAVE THE ROOM within
// 10 s and stay out for ~40 s. Then set back to false and upload again.
const bool SENSOR_RUN_CALIBRATION = false;

// Print state changes to Serial Monitor (USB, 115200 baud).
const bool DEBUG = true;

#if USE_SENSOR_UART
#include "DFRobot_C4002.h"

// The library copies the report into a padded struct, so its distances are wrong
// on 32-bit boards. Read the packed bytes directly (same layout as in DFRobot's
// Python library).
struct SensorReport {
  uint8_t state;              // eNoTarget, ePresence, eMotion
  uint16_t presenceCm, motionCm;
  uint8_t presenceEnergy, motionEnergy;   // 0..99
};

class C4002Radar : public DFRobot_C4002 {
public:
  using DFRobot_C4002::DFRobot_C4002;

  // eResult: report is filled in. eCalibration: countdown is filled in.
  eNoteType_t readNote(SensorReport &report, uint16_t &countdown) {
    sRecvPack_t p = recvPack();
    if (p.resPonCode != eSucceed || p.packType != FRAME_TYPE_NOTIFICATION) return eNoNote;
    const uint8_t *d = p.data;
    if (p.dataHeader.cmd == NOTE_ENVIRNMENT_CALIBRATION_CMD) {
      countdown = d[0] | (d[1] << 8);
      return eCalibration;
    }
    if (p.dataHeader.cmd != NOTE_RESULT_CMD) return eNoNote;
    report.state          = d[0];
    report.presenceCm     = d[9] | (d[10] << 8);
    report.presenceEnergy = d[11];
    report.motionCm       = d[12] | (d[13] << 8);
    report.motionEnergy   = d[16];
    return eResult;
  }
};

C4002Radar c4002(&Serial2, 115200);   // Serial2 = UART1 on arduino-pico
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
  Serial2.setTX(SENSOR_TX);
  Serial2.setRX(SENSOR_RX);

  // Try a few times: the sensor needs a moment after power-up.
  for (int i = 0; i < 5 && !sensorUartOk; i++) {
    sensorUartOk = c4002.begin();  // no outPin: we read SENSOR_PIN ourselves
    if (!sensorUartOk) delay(500);
  }
  if (!sensorUartOk) {
    if (DEBUG) Serial.println("C4002 UART not responding. Check wires (sensor TX->5, RX->4). Using OUT pin with sensor defaults.");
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

// Prints what the sensor sees: every report (1 s) while there is a target, and
// once when it is gone. Use the distance to choose SENSOR_RANGE_MAX_CM.
void printSensorReadings() {
  static int lastState = -1;
  SensorReport r;
  uint16_t countdown = 0;
  eNoteType_t note = c4002.readNote(r, countdown);
  if (note == eCalibration) {
    Serial.print("Calibration countdown: ");
    Serial.print(countdown);
    Serial.println(" s");
    return;
  }
  if (note != eResult) return;
  if (r.state == eNoTarget && lastState == eNoTarget) return;
  lastState = r.state;

  if (r.state == eNoTarget) {
    Serial.println("Sensor: no target");
  } else if (r.state == ePresence || r.state == eMotion) {
    bool motion = r.state == eMotion;
    Serial.print(motion ? "Sensor: motion, " : "Sensor: static presence, ");
    Serial.print(motion ? r.motionCm : r.presenceCm);
    Serial.print(" cm, energy ");
    Serial.println(motion ? r.motionEnergy : r.presenceEnergy);
  } else {
    Serial.print("Sensor: state ");
    Serial.println(r.state);
  }
}
#endif

void setup() {
  pinMode(RELAY_PIN, OUTPUT);
  setRelay(false);   // lamp off while booting

  pinMode(SENSOR_PIN, INPUT_PULLDOWN);

  if (DEBUG) {
    Serial.begin(115200);
    // Wait up to 2 s for Serial Monitor so the first messages aren't lost.
    unsigned long t0 = millis();
    while (!Serial && millis() - t0 < 2000) delay(10);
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
