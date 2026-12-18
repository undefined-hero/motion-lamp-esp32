# Enclosure / Корпус

3D-printable enclosure for the ESP32 adapter, relay and C4002 radar.

| File | What |
|---|---|
| `base.stl` | Box with standoffs, radar window, USB slot, 2 cable holes, wall-mount keyholes |
| `lid.stl` | Lid, 4 × M3 countersunk screws |
| `motion_lamp_enclosure.scad` | Parametric OpenSCAD source |

Outer size: ~147 × 85 × 39 mm. Print flat, PLA/PETG, 0.2 mm layers, no supports.

**Board sizes in the model are estimates.** Measure your boards and fix the values at the top of the `.scad` file, then export again:

```
openscad -D 'PART="base"' -o base.stl motion_lamp_enclosure.scad
openscad -D 'PART="lid"'  -o lid.stl  motion_lamp_enclosure.scad
```

The radar sits behind a 1.2 mm plastic window in the front wall. Keep metal away from it.

---

**Размеры плат в модели примерные.** Измерь свои платы и поправь значения в начале файла `.scad`, затем снова экспортируй STL (команды выше). Радар стоит за пластиковым окном 1,2 мм в передней стенке, металла перед ним быть не должно.
