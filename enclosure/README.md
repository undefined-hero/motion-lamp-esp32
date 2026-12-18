# Enclosure / Корпус

Flat wall-mount enclosure for the YD-RP2040, the 3.3 V relay module and the C4002 radar.
The base is screwed to the wall, the lid faces the room, and all boards lie flat,
so the box sticks out only **~26 mm** from the wall.

![Base](preview_base.png)

| File | What |
|---|---|
| `base.stl` | Base: 2 countersunk holes for the wall, RP2040 pocket, relay pocket, radar posts, USB-C slot (left), 2 cable holes (bottom) |
| `lid.stl` | Lid: 1.2 mm radar window, 2 ribs that hold the radar, 4 × M3 countersunk self-tapping screws |
| `motion_lamp_enclosure.scad` | Parametric OpenSCAD source |

Outer size: **107 × 71 × 26 mm**. Print flat (lid with its outer face down), PLA/PETG, 0.2 mm layers, no supports.

Assembly:
1. Screw the base to the wall with 2 countersunk screws (3–3.5 mm), cable holes pointing down.
2. **C4002**: put it on the 4 corner posts, **antennas facing the lid** (towards the room). The lid ribs hold it.
3. **YD-RP2040**: into its pocket, USB-C towards the slot in the left wall. A dab of hot glue.
4. **Relay**: into its pocket, double-sided tape or hot glue.
5. Lid on, 4 × M3 screws.

⚠️ The relay module size (56 × 22 × 19 mm) is an **estimate**, and its height sets the depth of the box. Measure the module when it arrives, change `rel_l` / `rel_w` / `rel_h` at the top of the `.scad` file and export again:

```
openscad -D 'PART="base"' -o base.stl motion_lamp_enclosure.scad
openscad -D 'PART="lid"'  -o lid.stl  motion_lamp_enclosure.scad
```

---

Плоский настенный корпус **107 × 71 × 26 мм**: основание прикручивается к стене двумя винтами с потайной головкой, крышка смотрит в комнату, все платы лежат плашмя. Радар ставится на 4 стойки **антеннами к крышке**, его прижимают рёбра на крышке. RP2040 кладётся в гнездо разъёмом USB-C к прорези слева, реле крепится на двусторонний скотч. Кабели выходят снизу. **Размер реле (56 × 22 × 19 мм) примерный**, и от его высоты зависит толщина корпуса: когда реле придёт, измерь его, поправь `rel_l` / `rel_w` / `rel_h` в начале файла `.scad` и экспортируй STL заново.
