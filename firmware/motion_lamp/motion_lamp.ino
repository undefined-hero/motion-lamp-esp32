/*
 * Motion lamp: ESP32 + DFRobot C4002 mmWave presence sensor + 5 V relay.
 *
 * The lamp is on while the sensor reports presence and off otherwise.
 *
 * Board: "ESP32 Dev Module" (Arduino IDE, esp32 core by Espressif).
 *
 * Wiring:
 *   C4002 OUT  -> GPIO 27 (input)
 *   Relay IN   -> GPIO 26 (output)
 *   C4002 VIN, Relay VCC, Relay COM -> 5V
 *   All GND together.
 *
 * ESP32 GPIOs are 3.3 V only. Never connect 5 V to a GPIO pin.
 */

// ---- Pins ----
const int SENSOR_PIN = 27;  // C4002 OUT
const int RELAY_PIN  = 26;  // Relay module IN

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
// The C4002 has its own hold time too; set to 0 to rely only on the sensor.
const unsigned long OFF_DELAY_MS = 5000;

// Print state changes to Serial Monitor (115200 baud).
const bool DEBUG = true;

bool lampOn = false;
unsigned long lastPresenceMs = 0;

void setRelay(bool on) {
  bool level = RELAY_ACTIVE_LOW ? !on : on;
  digitalWrite(RELAY_PIN, level ? HIGH : LOW);
}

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
}

void loop() {
  bool presence = digitalRead(SENSOR_PIN) == HIGH;
  unsigned long now = millis();

  if (presence) {
    lastPresenceMs = now;
  }

  bool shouldBeOn = presence || (now - lastPresenceMs < OFF_DELAY_MS && lastPresenceMs != 0);

  if (shouldBeOn != lampOn) {
    lampOn = shouldBeOn;
    setRelay(lampOn);
    if (DEBUG) {
      Serial.println(lampOn ? "Presence -> lamp ON" : "No presence -> lamp OFF");
    }
  }

  delay(50);
}
