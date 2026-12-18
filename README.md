# Motion Lamp ESP32

[Русская версия](README.ru.md)

A lamp that turns on when someone is in the room and turns off when nobody is there.

Presence is detected by a **DFRobot C4002** mmWave radar. Unlike a regular PIR sensor, it also detects a person who is sitting still (for example, at a desk), so the lamp stays on while you are in the room. An **ESP32** reads the sensor output and switches a 5 V LED lamp through a **relay**.

![Wiring diagram](docs/wiring.svg)

## Bill of materials

| Part | Description |
|---|---|
| Controller | Lonely Binary ESP32 (ESP-32U module, external antenna, screw terminals) |
| Sensor | DFRobot C4002 mmWave presence radar (SEN0691) |
| Relay | 1-channel **3 V / 3.3 V** relay module, Songle SRD-03VDC-SL-C, optocoupler, high-level trigger: [Teyleten Robot, pack of 5 (Amazon)](https://www.amazon.com/dp/B07XGZSYJV). VCC goes to **3V3**, not 5V |
| Power supply | 5 V, 2 A |
| Lamp | 2 LED strips (18 white LEDs, 150 Ω resistors), ~200 mA at 5 V |
| Power cable | 200 cm, 2×0.5 mm² |
| Lamp cable | 400 cm, 2×0.5 mm² (20 AWG), stranded, red/black |
| Enclosure | One shared enclosure for the sensor, ESP32 and relay |

No step-down converter is needed: everything runs from a single 5 V supply.

## Wiring

| From | To |
|---|---|
| PSU +5V | ESP32 **5V** |
| PSU GND | ESP32 **GND** |
| C4002 **VIN** | +5V |
| C4002 **GND** | GND |
| C4002 **OUT** | ESP32 **GPIO 27** |
| C4002 **TX** | ESP32 **GPIO 33**, for sensor settings |
| C4002 **RX** | ESP32 **GPIO 32**, for sensor settings |
| Relay **VCC** | +5V |
| Relay **GND** | GND |
| Relay **IN** | ESP32 **GPIO 26** |
| Relay **COM** | +5V |
| Relay **NO** | Lamp **L+** (red wire) |
| Lamp **L−** (black wire) | GND |

All grounds are connected together (common ground).

> ⚠️ Check the pin labels on your C4002 against the [DFRobot wiki (SEN0691)](https://wiki.dfrobot.com/). The pin order on the board may differ from this table.

## Installing Arduino IDE and ESP32 support

1. Install [Arduino IDE 2](https://www.arduino.cc/en/software).
2. Open **File → Preferences** (on macOS: **Arduino IDE → Settings**).
3. In **Additional boards manager URLs**, add:
   ```
   https://espressif.github.io/arduino-esp32/package_esp32_index.json
   ```
4. Open **Tools → Board → Boards Manager**, search for **esp32** (by Espressif Systems) and click **Install**.
5. Select the board: **Tools → Board → esp32 → ESP32 Dev Module**.
6. Connect the ESP32 over USB and select its port in **Tools → Port**.
   If no port shows up, install the USB-UART driver (CP210x or CH340, depending on the chip on your board).

## Installing the C4002 library

The firmware sends settings to the sensor over UART, so it needs the DFRobot_C4002 library:

1. Open **Sketch → Include Library → Manage Libraries**, search for **DFRobot_C4002** and install it.
2. If it isn't listed, download the ZIP from [github.com/DFRobot/DFRobot_C4002](https://github.com/DFRobot/DFRobot_C4002) (**Code → Download ZIP**) and add it with **Sketch → Include Library → Add .ZIP Library**.

If you don't connect TX/RX, set `USE_SENSOR_UART` to `false`: the lamp will still work from the OUT pin with the sensor's default settings.

## Flashing

1. Open `firmware/motion_lamp/motion_lamp.ino` in Arduino IDE.
2. Click **Upload** (right arrow).
3. If the upload fails with an error like `Failed to connect to ESP32` / `Timed out waiting for packet header`, hold the **BOOT** button on the board when `Connecting...` appears in the output window, and release it once writing starts.
4. Open **Tools → Serial Monitor** (115200 baud) to see `lamp ON` / `lamp OFF` messages.

## Firmware settings

| Constant | Default | What it does |
|---|---|---|
| `SENSOR_PIN` | `27` | Input from the sensor OUT pin |
| `RELAY_PIN` | `26` | Output to the relay IN pin |
| `RELAY_ACTIVE_LOW` | `true` | Relay polarity (see below) |
| `OFF_DELAY_MS` | `0` | Extra milliseconds the lamp stays on after the sensor OUT goes low |
| `USE_SENSOR_UART` | `true` | Send the settings below to the sensor on every boot (needs TX/RX wires) |
| `SENSOR_RANGE_MAX_CM` | `400` | Farthest detection distance, cm (up to 1100). Lower it if the lamp never turns off |
| `SENSOR_DISAPPEAR_DELAY_S` | `10` | Seconds the sensor keeps OUT high after the person leaves |
| `SENSOR_MOTION_SENSITIVITY` / `SENSOR_PRESENCE_SENSITIVITY` | `1` | 0 = low, 1 = mid, 2 = high |
| `SENSOR_RUN_CALIBRATION` | `false` | Teach the sensor what the empty room looks like (see below) |

### About `RELAY_ACTIVE_LOW`

Many relay modules switch on when the IN pin is pulled **LOW**. On a module with an H/L jumper:

- jumper on **L** → keep `RELAY_ACTIVE_LOW = true`;
- jumper on **H** → set `RELAY_ACTIVE_LOW = false`.

If the lamp behaves inverted (on when nobody is there), flip the constant or move the jumper.

> An optocoupled 5 V relay module usually triggers reliably from the ESP32's 3.3 V signal. If the relay clicks unreliably, try moving the jumper and changing `RELAY_ACTIVE_LOW`.

### The lamp never turns off

The C4002 is very sensitive: it detects breathing up to ~10 m away and sees through plastic and thin walls.

1. Mount the sensor firmly. If it hangs on its wires and sways, the radar sees the whole room moving.
2. Point it away from where you sit while testing, then leave the room for 1–2 minutes.
3. Lower `SENSOR_RANGE_MAX_CM` to the size of the room.
4. Lower the sensitivity to `0`.
5. Run the environment calibration: set `SENSOR_RUN_CALIBRATION = true`, upload, leave the room within 10 s and stay out for ~40 s. Then set it back to `false` and upload again.

With `DEBUG` on, Serial Monitor prints the sensor state whenever it changes, for example `Sensor: static presence` or `Sensor: no target`.

## Notes

- **ESP32 logic is 3.3 V.** Never put 5 V on a GPIO pin. Check on the DFRobot wiki that the C4002 OUT level is no higher than 3.3 V. If it is 5 V, add a voltage divider (for example 10 kΩ + 20 kΩ) between OUT and GPIO 27.
- Pin choice: GPIO 26 and 27 are safe. Avoid:
  - 34–39 for outputs (input only);
  - 6–11 (used by the flash memory);
  - 0, 2, 12, 15 (strapping pins, they affect boot).
- **C4002 sensor:** supply 3.6–5.5 V, motion up to ~11 m, static presence up to ~10 m, 120°×120° field of view.
  - It sees through plastic, so it can sit inside a plastic enclosure.
  - Keep metal out of its view (metal enclosure, foil, lid).
  - Point the sensor at the part of the room where people usually are.
- **Current:** lamp ~200 mA, ESP32 up to ~250 mA with Wi-Fi active, sensor and relay about 100 mA together. A 5 V 2 A supply has plenty of headroom.
- **Wires:** 0.5 mm² is enough for both the 200 cm power cable and the 400 cm lamp cable. The voltage drop at 200 mA over 4 m of cable is about 0.03 V.
- The relay here switches only 5 V DC. If you ever want to control a 230 V lamp, you need proper isolation and careful assembly; that is a different design.

## Repository layout

```
firmware/motion_lamp/motion_lamp.ino   Arduino IDE firmware
enclosure/                             3D-printable enclosure (STL + OpenSCAD)
docs/wiring.svg                        wiring diagram
README.md                              this file (English)
README.ru.md                           Russian version
LICENSE                                MIT license
```

## License

This project is released under the [MIT License](LICENSE). You are free to use, modify and share it.
