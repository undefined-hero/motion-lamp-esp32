# Motion Lamp

A lamp that turns on when someone is in the room and turns off when nobody is there.

Presence is detected by a **DFRobot C4002** mmWave radar. Unlike a regular PIR sensor, it also detects a person who is sitting still (for example, at a desk), so the lamp stays on while you are in the room. A **YD-RP2040** board (Raspberry Pi RP2040) reads the sensor and switches a 5 V LED lamp through a **relay**.

> The project started on an ESP32 (hence the repository name). It now uses the RP2040; the ESP32 version is in the git history.

![Wiring diagram](docs/wiring.svg)

## Bill of materials

| Part | Description |
|---|---|
| Controller | VCC-GND Studio **YD-RP2040** (53 × 23 mm, USB-C) |
| Sensor | DFRobot C4002 mmWave presence radar (SEN0691), 26.3 × 22.2 mm |
| Relay | 1-channel **5 V** relay module **CW-025** (red board, Songle SRD-05VDC-SL-C, optocoupler, screw terminals, H/L trigger jumper set to **H**), 50.1 × 26.2 mm |
| Power | 5 V USB-C power adapter into the board's USB-C (the only power input) |
| Lamp | 2 LED strips (18 white LEDs, 150 Ω resistors), ~200 mA at 5 V |
| Lamp cable | 400 cm, 2×0.5 mm² (20 AWG), stranded, red/black |
| Enclosure | 3D-printed, see [`enclosure/`](enclosure/) |

No separate power supply or step-down converter is needed: everything runs from the 5 V of the board's USB-C (VBUS).

## Wiring

Pin numbers are the labels printed on the YD-RP2040 (GP2 = "2", and so on).

Everything is powered from the board's USB-C. 5 V is taken from the **Vout (VBUS)** pin, which is the USB 5 V.

### Relay module (CW-025)

| Relay terminal | Wire colour | Goes to |
|---|---|---|
| **DC+** | red | RP2040 **Vout (VBUS)** |
| **DC−** | black | RP2040 **GND** |
| **IN** | white | RP2040 **3** |
| **COM** | red | RP2040 **Vout (VBUS)** |
| **NO** | red | Lamp **+** |
| **NC** | — | not used |

Lamp **−** goes straight to **GND** (it does not pass through the relay).

The H/L jumper on the relay must be on **H**: the relay switches on when IN is HIGH, which matches `RELAY_ACTIVE_LOW = false` in the firmware.

> ⚠️ **3.3 V trigger.** The RP2040 drives IN with 3.3 V. This works with the CW-025 used here, but listings for similar modules ask for at least 4.5 V on IN for a HIGH trigger, so another module of this type may not switch reliably. If the relay doesn't click, use a 3 V relay module or a logic-level MOSFET instead.

### Radar (C4002)

| C4002 pin | Wire colour | YD-RP2040 |
|---|---|---|
| **VIN** | red | **Vout (VBUS)** |
| **GND** | black | GND |
| **RX** | green | **4** (UART1 TX) |
| **TX** | blue | **5** (UART1 RX) |
| **OUT** | yellow | **2** |

All grounds are connected together (common ground). Don't feed 5 V into Vin (VSYS): the board has a diode from VBUS to VSYS, so 5 V on VSYS would not reach VBUS, the radar and the relay.

## Installing Arduino IDE and RP2040 support

1. Install [Arduino IDE](https://www.arduino.cc/en/software).
2. Open **File → Preferences**.
3. In **Additional boards manager URLs**, add:
   ```
   https://github.com/earlephilhower/arduino-pico/releases/download/global/package_rp2040_index.json
   ```
4. Open **Tools → Board → Boards Manager**, search for **pico** and install **Raspberry Pi Pico/RP2040/RP2350** by Earle F. Philhower.
5. Select the board: **Tools → Board → Raspberry Pi Pico/RP2040 → VCC-GND YD RP2040**.

## Installing the C4002 library

The firmware sends settings to the sensor over UART, so it needs the DFRobot_C4002 library. On Linux the quickest way is:

```
mkdir -p ~/Arduino/libraries && cd ~/Arduino/libraries
git clone https://github.com/DFRobot/DFRobot_C4002
```

Or download the ZIP from [github.com/DFRobot/DFRobot_C4002](https://github.com/DFRobot/DFRobot_C4002) and add it with **Sketch → Include Library → Add .ZIP Library**. Restart Arduino IDE afterwards.

If you don't connect TX/RX, set `USE_SENSOR_UART` to `false`: the lamp still works from the OUT pin with the sensor's own settings.

## Flashing

**Quickest way (no Arduino IDE):** hold **BOOT**, plug in USB, release BOOT. The board shows up as a USB drive **RPI-RP2**. Copy [`firmware/motion_lamp.uf2`](firmware/motion_lamp.uf2) onto it. The board restarts with the firmware (default settings from this README). Works on Windows, macOS and Linux.

To change settings, build it yourself in Arduino IDE:


1. **First upload only:** hold the **BOOT** button on the board, plug in USB, release BOOT. The board shows up as a USB drive (RPI-RP2). After that, Arduino IDE uploads by itself.
2. Open `firmware/motion_lamp/motion_lamp.ino` and click **Upload**. On the very first upload choose the **UF2 Board** port; afterwards a normal serial port (`/dev/ttyACM0` on Linux) appears.
3. Open **Tools → Serial Monitor** (115200 baud) to see `lamp ON` / `lamp OFF` and `Sensor: ...` messages.

On Linux, if the port can't be opened, add yourself to the `dialout` group: `sudo usermod -a -G dialout $USER`, then log out and back in.

## Firmware settings

| Constant | Default | What it does |
|---|---|---|
| `SENSOR_PIN` | `2` | Input from the sensor OUT pin |
| `RELAY_PIN` | `3` | Output to the relay IN pin |
| `SENSOR_TX` / `SENSOR_RX` | `4` / `5` | UART1 pins to the sensor (other UART1 options: 8/9, 20/21) |
| `RELAY_ACTIVE_LOW` | `false` | Relay polarity. The CW-025 with its jumper on H switches on HIGH. Flip it if the lamp is inverted |
| `OFF_DELAY_MS` | `0` | Extra milliseconds the lamp stays on after the sensor OUT goes low |
| `USE_SENSOR_UART` | `true` | Send the settings below to the sensor on every boot (needs TX/RX wires) |
| `SENSOR_RANGE_MIN_CM` / `SENSOR_RANGE_MAX_CM` | `30` / `400` | Detection range, cm (up to 1100) |
| `SENSOR_DISAPPEAR_DELAY_S` | `10` | Seconds the sensor keeps OUT high after the person leaves |
| `SENSOR_MOTION_SENSITIVITY` / `SENSOR_PRESENCE_SENSITIVITY` | `1` | 0 = low, 1 = mid, 2 = high |
| `SENSOR_RUN_CALIBRATION` | `false` | Teach the sensor what the empty room looks like (see below) |

### The lamp never turns off

The C4002 is very sensitive: it detects breathing up to ~10 m away and sees through plastic and thin walls.

1. Mount the sensor firmly. If it hangs on its wires and sways, the radar sees the whole room moving.
2. Point it away from where you sit while testing, then leave the room for 1–2 minutes.
3. Lower `SENSOR_RANGE_MAX_CM` to the size of the room.
4. Lower the sensitivity to `0`.
5. Run the environment calibration: set `SENSOR_RUN_CALIBRATION = true`, upload, leave the room within 10 s and stay out for ~40 s. Then set it back to `false` and upload again.

If the lamp reacts to people behind a wall, try the low-sensitivity version in [`firmware/motion_lamp_4m_low/`](firmware/motion_lamp_4m_low/).

With `DEBUG` on, Serial Monitor prints the sensor state whenever it changes, for example `Sensor: static presence` or `Sensor: no target`.

## Notes

- **RP2040 logic is 3.3 V.** Never put 5 V on a GPIO pin.
- **C4002 sensor:** supply 3.6–5.5 V, motion up to ~11 m, static presence up to ~10 m, 120°×120° field of view.
  - It sees through plastic, so it can sit inside a plastic enclosure.
  - Keep metal out of its view (metal enclosure, foil, lid).
  - Point the sensor at the part of the room where people usually are.
  - The distances reported by the DFRobot library are wrong on 32-bit boards, so the firmware only prints the state (motion / presence / no target).
- **Current:** lamp ~200 mA, RP2040 ~30 mA, sensor ~100 mA, relay coil ~70 mA, all from USB 5 V: about 400 mA in total. Use a USB power adapter rated 1 A or more; a computer's USB 2.0 port gives only 500 mA.
- **Wires:** 0.5 mm² is enough for both the 200 cm power cable and the 400 cm lamp cable. The voltage drop at 200 mA over 4 m of cable is about 0.03 V.
- The relay here switches only 5 V DC. If you ever want to control a 230 V lamp, you need proper isolation and careful assembly; that is a different design.

## Repository layout

```
firmware/motion_lamp/motion_lamp.ino   Arduino IDE firmware
firmware/motion_lamp.uf2               ready-built firmware for YD-RP2040 (drag and drop)
firmware/motion_lamp_4m_low/            4 m, low-sensitivity version (code + UF2)
enclosure/                             3D-printable enclosure (STL, 3MF, STEP)
docs/wiring.svg                        wiring diagram
README.md                              this file
LICENSE                                MIT license
```

## License

This project is released under the [MIT License](LICENSE). You are free to use, modify and share it.
