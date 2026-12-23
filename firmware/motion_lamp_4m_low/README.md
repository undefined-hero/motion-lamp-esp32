# Motion lamp firmware: 4 m, low sensitivity

Use this version if the lamp reacts to people behind a wall.

Differences from [`../motion_lamp`](../motion_lamp):

- Motion and presence sensitivity are low (`0`) instead of mid (`1`).
- Serial Monitor (115200 baud) prints the distance and energy of the target, for example `Sensor: motion, 340 cm, energy 45`.

The detection range is the same: 30 to 400 cm. Wiring is the same too.

**Flash:** hold **BOOT**, plug in USB, release BOOT, then copy `motion_lamp_4m_low.uf2` onto the **RPI-RP2** drive. To change settings, open `motion_lamp_4m_low.ino` in Arduino IDE.

If the lamp goes off while you sit still, set `SENSOR_PRESENCE_SENSITIVITY` to `1`.
