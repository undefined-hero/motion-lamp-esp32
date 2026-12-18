# Enclosure / Корпус

3D-printable enclosure for the YD-RP2040, the 3.3 V relay module and the C4002 radar.

![Preview](preview_base.png)

| File | What |
|---|---|
| `base.stl` | Box: radar rails + thin window in the front wall, RP2040 pocket, relay pocket, USB-C slot (left), 2 cable holes (right), wall-mount keyholes (back) |
| `lid.stl` | Lid, 4 × M3 countersunk self-tapping screws |
| `motion_lamp_enclosure.scad` | Parametric OpenSCAD source |

Outer size: **82 × 69 × 38 mm**. Print flat, PLA/PETG, 0.2 mm layers, no supports.

Assembly:
- **C4002**: slide it down into the rails on the front wall, antennas facing the wall, **pin row on top**. The radar works the same upside down.
- **YD-RP2040**: drop it into its pocket, USB-C towards the slot. A dab of hot glue keeps it in place.
- **Relay**: put it in its pocket on the 4 pads, double-sided tape or hot glue.

⚠️ The relay module size (56 × 22 mm) is an **estimate**. Measure the module when it arrives, change `rel_l` / `rel_w` at the top of the `.scad` file and export again:

```
openscad -D 'PART="base"' -o base.stl motion_lamp_enclosure.scad
openscad -D 'PART="lid"'  -o lid.stl  motion_lamp_enclosure.scad
```

---

Внешний размер **82 × 69 × 38 мм**. Радар вставляется в направляющие на передней стенке антеннами к стенке, **пинами вверх**. RP2040 кладётся в гнездо разъёмом USB-C к прорези, реле ставится на 4 площадки (двусторонний скотч или термоклей). **Размер модуля реле (56 × 22 мм) примерный**: когда он придёт, измерь его, поправь `rel_l` / `rel_w` в начале файла `.scad` и экспортируй STL заново. Металла перед окном радара быть не должно.
