// Motion lamp enclosure (ESP32 + DFRobot C4002 + 1-channel relay)
// Parametric OpenSCAD model. All sizes in mm.
//
// !!! The board sizes below are ESTIMATES. Measure your boards with a caliper
// !!! and update the "Boards" section before printing.
//
// Render: set PART to "base", "lid" or "both", then F6 and File -> Export -> STL.
// Command line:
//   openscad -D 'PART="base"' -o base.stl motion_lamp_enclosure.scad
//   openscad -D 'PART="lid"'  -o lid.stl  motion_lamp_enclosure.scad
//
// Layout (top view, lid removed):
//
//   +------------------------------------------------+
//   |  [ ESP32 adapter ]          [ Relay ]          |  <- back wall (keyholes for wall mount)
//   |                                                |
//   |  ================ C4002 (on front wall) ====== |  <- front wall with thin radar window
//   +------------------------------------------------+
//   left wall: USB slot      right wall: 2 cable holes (power in, lamp out)
//
// Print: base and lid flat, PLA or PETG, 0.2 mm layers, no supports.
// Do NOT add metal parts (screws, foil) in front of the radar window.

PART = "both";   // "base", "lid", "both"

/* ---------- Boards (measure and correct!) ---------- */

// ESP32 screw-terminal adapter (Lonely Binary)
esp_l = 70;   esp_w = 55;          // board outline
esp_holes = [[3.5, 3.5], [66.5, 3.5], [3.5, 51.5], [66.5, 51.5]]; // hole centres from board corner
esp_usb_y = 27.5;                  // USB connector centre along the board width (esp_w side)
esp_usb_z = 4;                     // USB centre height above the board's top surface... approx

// Relay module (Songle SRD-05VDC-SL-C, 1 channel, optocoupler)
rel_l = 50;   rel_w = 26;
rel_holes = [[3, 3], [47, 3], [3, 23], [47, 23]];
rel_h = 19;                        // tallest part (relay cube) above the board

// DFRobot C4002 radar
sen_l = 30;   sen_w = 30;          // board outline (l = along front wall, w = height)
sen_holes = [[2.5, 2.5], [27.5, 2.5]]; // the two mounting holes at the pin edge
sen_t = 1.6;                       // PCB thickness

/* ---------- Enclosure ---------- */

wall      = 2.4;    // side walls
floor_t   = 2.4;    // base floor
lid_t     = 2.4;    // lid plate
window_t  = 1.2;    // thinned front wall in front of the radar (plastic only!)
gap       = 4;      // clearance between boards and walls
inner_h   = 34;     // inner height (relay 19 + standoff 5 + wires)
standoff_h = 5;
standoff_d = 6;
screw_hole = 2.5;   // for M3 self-tapping screws (or M2.5 screws)
corner_boss = 8;    // lid screw bosses in corners
lid_screw   = 3.4;  // clearance hole in lid for M3
cable_d    = 6.5;   // cable holes (2x0.5 mm2 cable ~5-6 mm)
usb_w = 13; usb_h = 8;   // USB slot
keyhole_big = 8; keyhole_small = 4; keyhole_len = 8;

$fn = 40;

// Inner footprint: ESP32 + relay side by side, radar along the front wall.
edge = corner_boss + 1;   // keep boards clear of the corner bosses
inner_l = edge + esp_l + gap + rel_l + edge;
sen_zone = 12;   // depth reserved behind the front wall for the radar + its wires
inner_w = sen_zone + gap + max(esp_w, rel_w) + edge;

outer_l = inner_l + 2*wall;
outer_w = inner_w + 2*wall;
outer_h = floor_t + inner_h;

module rounded_box(l, w, h, r=3) {
  hull() for (x=[r, l-r], y=[r, w-r]) translate([x, y, 0]) cylinder(r=r, h=h);
}

module standoffs(holes, h) {
  for (p = holes) translate([p[0], p[1], 0]) difference() {
    cylinder(d=standoff_d, h=h);
    translate([0, 0, 0.6]) cylinder(d=screw_hole, h=h);
  }
}

// Board positions (inside coordinates, origin = inner corner at front-left, on the floor)
esp_pos = [edge, sen_zone + gap];
rel_pos = [edge + esp_l + gap, sen_zone + gap];
sen_x   = (inner_l - sen_l) / 2;           // radar centred along the front wall
sen_z   = (inner_h - sen_w) / 2 + 2;       // radar centred vertically

module base() {
  difference() {
    rounded_box(outer_l, outer_w, outer_h);

    // cavity
    translate([wall, wall, floor_t]) cube([inner_l, inner_w, inner_h + 1]);

    // radar window: thin the front wall to window_t
    translate([wall + sen_x - 2, window_t, floor_t + sen_z - 2])
      cube([sen_l + 4, wall, sen_w + 4]);

    // USB slot on the left wall, in line with the ESP32 USB connector
    translate([-1, wall + esp_pos[1] + esp_usb_y - usb_w/2, floor_t + standoff_h + esp_usb_z - usb_h/2])
      cube([wall + 2, usb_w, usb_h]);

    // two cable holes on the right wall (power in, lamp out)
    for (dy = [-9, 9])
      translate([outer_l - wall - 1, wall + sen_zone + gap + rel_w/2 + 10 + dy, floor_t + 10])
        rotate([0, 90, 0]) cylinder(d=cable_d, h=wall + 2);

    // keyholes in the back for wall mounting
    for (x = [outer_l*0.25, outer_l*0.75])
      translate([x, outer_w - wall - 0.01, outer_h*0.6]) rotate([-90, 0, 0]) keyhole();
  }

  // ESP32 standoffs
  translate([wall + esp_pos[0], wall + esp_pos[1], floor_t]) standoffs(esp_holes, standoff_h);
  // relay standoffs
  translate([wall + rel_pos[0], wall + rel_pos[1], floor_t]) standoffs(rel_holes, standoff_h);

  // radar: two screw bosses sticking out of the front wall, board faces the window
  for (p = sen_holes)
    translate([wall + sen_x + p[0], wall, floor_t + sen_z + p[1]])
      rotate([-90, 0, 0]) difference() {
        cylinder(d=standoff_d, h=3);
        translate([0, 0, -0.1]) cylinder(d=screw_hole - 0.5, h=4);
      }
  // radar: top ledge that holds the upper edge of the board against the wall
  translate([wall + sen_x, wall, floor_t + sen_z + sen_w + 0.4])
    difference() {
      cube([sen_l, 3 + sen_t + 2, 2]);
      translate([-1, 3, -1]) cube([sen_l + 2, sen_t + 0.4, 4]);
    }

  // corner bosses for lid screws
  for (x=[wall + corner_boss/2, outer_l - wall - corner_boss/2],
       y=[wall + corner_boss/2, outer_w - wall - corner_boss/2])
    translate([x, y, floor_t]) difference() {
      cylinder(d=corner_boss, h=inner_h);
      translate([0, 0, inner_h - 12]) cylinder(d=screw_hole, h=13);
    }
}

module keyhole() {
  // cut through the back wall: round head entry + slot above it
  cylinder(d=keyhole_big, h=wall + 1);
  translate([0, -keyhole_len, 0]) cylinder(d=keyhole_small, h=wall + 1);
  translate([-keyhole_small/2, -keyhole_len, 0]) cube([keyhole_small, keyhole_len, wall + 1]);
}

module lid() {
  difference() {
    union() {
      rounded_box(outer_l, outer_w, lid_t);
      // lip that fits inside the base
      translate([wall + 0.3, wall + 0.3, lid_t])
        difference() {
          cube([inner_l - 0.6, inner_w - 0.6, 3]);
          translate([1.6, 1.6, -1]) cube([inner_l - 0.6 - 3.2, inner_w - 0.6 - 3.2, 5]);
          // cut lip around corner bosses
          for (x=[0, inner_l - 0.6 - corner_boss - 1], y=[0, inner_w - 0.6 - corner_boss - 1])
            translate([x - 0.5, y - 0.5, -1]) cube([corner_boss + 2, corner_boss + 2, 5]);
        }
    }
    for (x=[wall + corner_boss/2, outer_l - wall - corner_boss/2],
         y=[wall + corner_boss/2, outer_w - wall - corner_boss/2])
      translate([x, y, -1]) {
        cylinder(d=lid_screw, h=lid_t + 5);
        cylinder(d1=6.5, d2=lid_screw, h=1 + 1.8);   // countersink
      }
  }
}

if (PART == "base") base();
else if (PART == "lid") lid();
else {
  base();
  translate([0, outer_w + 10, 0]) lid();
}

echo(str("Outer size: ", outer_l, " x ", outer_w, " x ", outer_h + lid_t, " mm"));
