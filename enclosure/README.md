# Enclosure

Wall-mount enclosure for the YD-RP2040, a CW-025 relay module and the C4002 radar.
A flat back plate is screwed to the wall and carries all the boards. The rounded case
closes over it and is held by four screws in its long sides, so the front has no screws.

![Case](preview_closed.png)
![Back plate with the boards](preview_open.png)

| File | What |
|---|---|
| `back_plate.stl` | Back plate: 2 countersunk wall holes, relay posts, RP2040 holder, radar posts, hot-glue cradle for the lamp cable |
| `case.stl` | Case: USB-C window, slot for the lamp cable, thicker plate in front of the radar |
| `enclosure.3mf` | Both parts laid out for printing, with print settings |
| `enclosure.step` | Editable CAD model of the whole assembly, with simplified boards and screws |

Outer size: **149.3 × 36.8 × 31.5 mm** (31.5 mm is the depth from the wall).
Seen from the room, USB-C is on the **right** and the lamp cable leaves on the **left**.

## What it fits

| Part | Size, mm |
|---|---|
| YD-RP2040 | 53.6 × 23 × 10 with wires soldered on |
| Relay module CW-025 (red board, screw terminals) | 50.1 × 26.2 × 20 including the pins underneath |
| C4002 radar | 26.3 × 22.2 × 8 with wires soldered on |
| Lamp cable | 6 mm diameter |
| USB-C plug | plastic shell up to about 13 × 7 mm (the window is 13.6 × 7.6 mm) |

Other relay modules have different sizes and hole positions, so check yours before printing.
The relay posts are 44.25 × 20.25 mm apart, which suits boards with 44–44.5 × 20–20.5 mm hole spacing.
Power comes in only through USB-C. There is no second cable hole.

## Printing

PETG or PLA, 0.2 mm layers, no supports, about 61 g in total.

- **Back plate:** flat side down, 25% infill.
- **Case:** front face down, **100% infill**, so the plastic in front of the radar is solid.

The `.3mf` carries these settings. With the `.stl` files, set the infill yourself.

## Hardware

- 4 × M3×8 countersunk screws (case to back plate)
- 4 × M2.5×6 screws (relay)
- 2 × countersunk wall screws, up to 4 mm. The holes are 62 mm apart.

## Assembly

1. Screw the back plate to the wall, with the cable cradle on the left.
2. Screw the relay onto its four posts, COM/NO/NC terminals towards the lamp cable.
3. **YD-RP2040:** chips and USB-C facing the plate, USB-C on the right. Slide it in at an angle under the radar posts, press it against the stop and fix it with hot glue.
4. **C4002:** lay it on the four posts above the RP2040, **gold antenna patches facing the room**.
5. Lay the lamp cable in the cradle and fix it with hot glue.
6. Put the case on and tighten the four side screws.

The radar sits 6.2 mm behind a 3.6 mm thick plate, following
[DFRobot's enclosure notes](https://community.dfrobot.com/makelog-318788.html). Keep metal and metallic paint off the front.
