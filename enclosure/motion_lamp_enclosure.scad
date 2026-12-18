// Motion lamp enclosure, flat wall-mount version.
// YD-RP2040 + DFRobot C4002 radar + 1-channel 3.3 V relay module.
// Parametric OpenSCAD model. All sizes in mm.
//
// Export STL:
//   openscad -D 'PART="base"' -o base.stl motion_lamp_enclosure.scad
//   openscad -D 'PART="lid"'  -o lid.stl  motion_lamp_enclosure.scad
//
// The BASE is screwed flat to the wall; the LID faces the room.
// All boards lie flat, so the box sticks out of the wall as little as
// possible. Depth is set by the tallest part, the relay module.
//
// Front view (lid removed), as it hangs on the wall:
//
//   +------------------------------------------------+
//   | [ YD-RP2040 ]          o      [ C4002 radar ]  |   radar faces the room
//  =|=USB-C                                         |   through a thin window
//   |        [   relay module   ]         o         |   in the lid
//   +------------------------O-O---------------------+
//                    2 cable holes (bottom wall)
//   o = countersunk screw holes for the wall
//
// Mounting:
//   * Base: 2 countersunk wood/plastic-anchor screws (3-3.5 mm) through the floor.
//   * C4002: sits on 4 corner posts, antennas UP (towards the lid), about 1 mm
//     under the lid. Ribs on the lid press it down.
//   * YD-RP2040: pocket with 2 support bars, USB-C towards the left wall slot.
//     A dab of hot glue keeps it in place.
//   * Relay: pocket with 4 pads, double-sided tape or hot glue.
//   * Lid: 4 x M3 countersunk self-tapping screws.
//
// Print base and lid flat (lid outer face down), PLA or PETG, 0.2 mm, no supports.
// No metal in front of the radar window.

PART = "both";   // "base", "lid", "both"

/* ---------- Boards ---------- */

// YD-RP2040 (measured): 53 x 23, 5 mm tall with components, USB-C on a short side
rp_l = 53;  rp_w = 23;  rp_h = 5;

// DFRobot C4002 (measured): 30 x 25, 3 mm with parts on the back
sen_l = 30;  sen_w = 25;  sen_t = 3;  sen_pcb = 1.6;

// Relay module (Teyleten 3 V). NOT MEASURED YET - estimate!
// rel_h is the tallest point (relay cube) above the bottom of the PCB.
rel_l = 56;  rel_w = 22;  rel_h = 19;

/* ---------- Enclosure ---------- */

wall      = 2.0;
floor_t   = 2.4;
lid_t     = 2.0;
window_t  = 1.2;    // lid thickness over the radar
fit       = 0.6;    // clearance around boards
top_gap   = 1.5;    // free space between the tallest part and the lid
corner_boss = 7;
screw_hole  = 2.5;  // pilot hole for M3 self-tapping
lid_screw   = 3.4;
wall_screw  = 4.0;  // holes for the wall screws
wall_head   = 8.0;  // countersink diameter
cable_d     = 6.0;
usb_w = 13; usb_h = 8;
rp_lift   = 3;      // RP2040 raised on bars: room for solder joints underneath
rel_lift  = 1.5;    // relay pads (solder joints underneath)

$fn = 40;

inner_h = rel_lift + rel_h + top_gap;
edge = corner_boss + 1.5;

RP = [rp_l + 2*fit, rp_w + 2*fit];
SN = [sen_l + 2*fit, sen_w + 2*fit];
RL = [rel_l + 2*fit, rel_w + 2*fit];

// layout: top row RP2040 (left) + radar (right), bottom row relay
inner_l = max(1.5 + RP[0] + 8 + SN[0] + edge, edge + RL[0] + 22 + edge);
inner_w = edge - 4 + RL[1] + 5 + max(RP[1], SN[1]) + edge;

outer_l = inner_l + 2*wall;
outer_w = inner_w + 2*wall;
outer_h = floor_t + inner_h;

rel_pos = [edge, edge - 4];
row2_y  = rel_pos[1] + RL[1] + 5;
rp_pos  = [1.5, row2_y];
sn_pos  = [inner_l - edge - SN[0], row2_y];

// radar: PCB front face 1 mm under the lid
sen_front_z = inner_h - 1;
sen_back_z  = sen_front_z - sen_pcb;      // PCB bottom (parts hang below)

module rounded_box(l, w, h, r=3) {
  hull() for (x=[r, l-r], y=[r, w-r]) translate([x, y, 0]) cylinder(r=r, h=h);
}

module corner_fence(l, w, h, leg=5, t=1.2) {
  for (c = [[0,0,0], [l,0,90], [l,w,180], [0,w,270]])
    translate([c[0], c[1], 0]) rotate([0, 0, c[2]])
      translate([-t, -t, 0]) union() { cube([leg + t, t, h]); cube([t, leg + t, h]); }
}

module rp2040_mount() {
  for (x = [RP[0]*0.25, RP[0]*0.7])
    translate([x - 2, RP[1]/2 - 7, 0]) cube([4, 14, rp_lift]);
  corner_fence(RP[0], RP[1], rp_lift + 2.5);
}

module relay_mount() {
  for (x = [4, RL[0] - 4], y = [4, RL[1] - 4]) translate([x, y, 0]) cylinder(d=5, h=rel_lift);
  corner_fence(RL[0], RL[1], rel_lift + 3);
}

module radar_posts() {
  // 4 corner posts: a 2x2 mm ledge under each PCB corner + an L guide around it
  for (c = [[0,0,0], [SN[0],0,90], [SN[0],SN[1],180], [0,SN[1],270]])
    translate([c[0], c[1], 0]) rotate([0, 0, c[2]]) {
      translate([-1.2, -1.2, 0]) cube([1.2 + 2.6, 1.2 + 2.6, sen_back_z]);   // ledge
      translate([-1.2, -1.2, 0]) cube([5, 1.2, sen_front_z + 0.6]);          // guide
      translate([-1.2, -1.2, 0]) cube([1.2, 5, sen_front_z + 0.6]);
    }
}

module base() {
  difference() {
    rounded_box(outer_l, outer_w, outer_h);
    translate([wall, wall, floor_t]) cube([inner_l, inner_w, inner_h + 1]);

    // USB-C slot, left wall
    translate([-1, wall + rp_pos[1] + RP[1]/2 - usb_w/2, floor_t + rp_lift + 1.6 + 1.6 - usb_h/2])
      cube([wall + 2, usb_w, usb_h]);

    // 2 cable holes in the bottom wall, under the relay
    for (dx = [-6, 6])
      translate([wall + rel_pos[0] + RL[0] + 11 + dx, -1, floor_t + cable_d/2 + 1])
        rotate([-90, 0, 0]) cylinder(d=cable_d, h=wall + 2);

    // 2 countersunk holes for the wall screws (in free spots)
    for (p = wall_holes()) translate([wall + p[0], wall + p[1], -0.01]) {
      cylinder(d=wall_screw, h=floor_t + 1);
      translate([0, 0, floor_t - 2]) cylinder(d1=wall_screw, d2=wall_head, h=2.02);
    }
  }

  translate([wall, wall, floor_t]) {
    translate(rp_pos) rp2040_mount();
    translate(rel_pos) relay_mount();
    translate(sn_pos) radar_posts();
  }

  // corner bosses for the lid screws
  for (p = boss_pos()) translate([p[0], p[1], floor_t]) difference() {
    cylinder(d=corner_boss, h=inner_h);
    translate([0, 0, inner_h - 10]) cylinder(d=screw_hole, h=11);
  }
}

function boss_pos() = [for (x=[wall + corner_boss/2, outer_l - wall - corner_boss/2],
                            y=[wall + corner_boss/2, outer_w - wall - corner_boss/2]) [x, y]];

// free spots: between RP2040 and radar, and right of the relay
function wall_holes() = [
  [rp_pos[0] + RP[0] + 4, row2_y + max(RP[1], SN[1]) / 2],
  [rel_pos[0] + RL[0] + 11, rel_pos[1] + RL[1] / 2 + 3]
];

module lid() {
  difference() {
    union() {
      rounded_box(outer_l, outer_w, lid_t);
      // lip that fits inside the base
      translate([wall + 0.3, wall + 0.3, lid_t]) difference() {
        cube([inner_l - 0.6, inner_w - 0.6, 2.5]);
        translate([1.6, 1.6, -1]) cube([inner_l - 3.8, inner_w - 3.8, 5]);
        for (x=[0, inner_l - 0.6 - corner_boss - 1], y=[0, inner_w - 0.6 - corner_boss - 1])
          translate([x - 0.5, y - 0.5, -1]) cube([corner_boss + 2, corner_boss + 2, 5]);
      }
      // 2 ribs that press the radar onto its posts, along its short sides
      // (away from the pin row)
      for (dx = [1.5, SN[0] - 3.5])
        translate([sn_lid_x() + dx, wall + sn_pos[1] + 4, lid_t])
          cube([2, SN[1] - 8, 1.0]);
    }
    // radar window: thin the lid from the outside
    translate([sn_lid_x() + 1, wall + sn_pos[1] + 1, -0.01])
      cube([SN[0] - 2, SN[1] - 2, lid_t - window_t]);
    // lid screws
    for (p = boss_pos()) translate([lid_x(p[0]), p[1], -1]) {
      cylinder(d=lid_screw, h=lid_t + 5);
      cylinder(d1=6.5, d2=lid_screw, h=1 + 1.8);
    }
  }
}

// The lid is printed outer face down, i.e. mirrored in X relative to the base.
function lid_x(x) = outer_l - x;
function sn_lid_x() = outer_l - (wall + sn_pos[0] + SN[0]);

if (PART == "base") base();
else if (PART == "lid") lid();
else {
  base();
  translate([0, outer_w + 10, 0]) lid();
}

echo(str("Outer size: ", outer_l, " x ", outer_w, " x ", outer_h + lid_t,
         " mm (depth from the wall: ", outer_h + lid_t, " mm)"));
