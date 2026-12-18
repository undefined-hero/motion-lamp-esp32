// Motion lamp enclosure: YD-RP2040 + DFRobot C4002 radar + 1-channel 3.3 V relay module
// Parametric OpenSCAD model. All sizes in mm.
//
// Export STL:
//   openscad -D 'PART="base"' -o base.stl motion_lamp_enclosure.scad
//   openscad -D 'PART="lid"'  -o lid.stl  motion_lamp_enclosure.scad
//
// Layout (top view, lid removed):
//
//          back wall (keyholes for wall mounting)
//   +----------------------------------------+
//   |     [ relay module, pocket       ]     |
//   |                                        | -> right wall: 2 cable holes
//   |[ YD-RP2040, pocket ]                   |    (power in, lamp out)
//   |      [=== C4002 in slide rails ===]    |
//   +----------------------------------------+
//    ^ left wall: USB-C slot   front wall: thin radar window
//
// Mounting, no screws on the boards:
//   * C4002 slides down into two rails on the front wall, antennas facing the
//     wall, pin row ON TOP (the radar works the same upside down).
//   * YD-RP2040 drops into a pocket on two support bars (wires are soldered
//     from the top; nothing under the pin rows). A dab of hot glue holds it.
//   * Relay module sits in a pocket on 4 small pads. Double-sided tape or glue.
//
// Print base and lid flat, PLA or PETG, 0.2 mm layers, no supports.
// Keep metal (screws, foil) away from the radar window.

PART = "both";   // "base", "lid", "both"

/* ---------- Boards (measured by Mike unless marked) ---------- */

// YD-RP2040: 53 x 23, 5 mm tall with components, USB-C on a short side
rp_l = 53;  rp_w = 23;  rp_h = 5;

// DFRobot C4002: 30 x 25 x 3 (3 = PCB + parts on the back)
sen_l = 30;  sen_h = 25;  sen_t = 3;  sen_pcb = 1.6;

// Relay module (Teyleten 3 V, SRD-03VDC-SL-C). NOT MEASURED YET - estimate!
rel_l = 56;  rel_w = 22;  rel_h = 19;

/* ---------- Enclosure ---------- */

wall      = 2.4;
floor_t   = 2.0;
lid_t     = 2.0;
window_t  = 1.2;    // front wall thickness in front of the radar (plastic only!)
fit       = 0.6;    // clearance around boards in pockets
inner_h   = 34;     // radar 25 + stop 2 + room for wires on its top pins
corner_boss = 8;    // lid screw bosses (M3 self-tapping, 2.5 mm pilot hole)
screw_hole  = 2.5;
lid_screw   = 3.4;
cable_d     = 6.5;  // 2 x 0.5 mm2 cable, ~5-6 mm
usb_w = 13; usb_h = 8;
keyhole_big = 8; keyhole_small = 4; keyhole_len = 8;
rp_lift   = 4;      // RP2040 board raised on bars so solder joints/wires clear the floor
rel_lift  = 3;      // relay module pads

$fn = 40;

edge     = corner_boss + 2;          // keep pockets clear of the corner bosses
sen_zone = 8;                        // radar + rails depth behind the front wall

inner_l = max(edge + rel_l + fit*2 + edge, 2 + rp_l + fit*2 + 20, sen_l + 30);
inner_w = sen_zone + 2 + (rp_w + fit*2) + 4 + (rel_w + fit*2) + 3;

outer_l = inner_l + 2*wall;
outer_w = inner_w + 2*wall;
outer_h = floor_t + inner_h;

// positions inside the cavity (origin = inner front-left corner on the floor)
sen_x = (inner_l - sen_l) / 2;
rp_pos  = [1.5, sen_zone + 2];                                   // USB end against the left wall
rel_pos = [(inner_l - rel_l - fit*2) / 2, rp_pos[1] + rp_w + fit*2 + 4];

module rounded_box(l, w, h, r=3) {
  hull() for (x=[r, l-r], y=[r, w-r]) translate([x, y, 0]) cylinder(r=r, h=h);
}

// low fence around a pocket (corners only, so wires can leave anywhere)
module corner_fence(l, w, h, leg=6, t=1.2) {
  for (c = [[0,0,0], [l,0,90], [l,w,180], [0,w,270]])
    translate([c[0], c[1], 0]) rotate([0, 0, c[2]])
      translate([-t, -t, 0]) union() { cube([leg + t, t, h]); cube([t, leg + t, h]); }
}

module rp2040_mount() {
  pl = rp_l + fit*2; pw = rp_w + fit*2;
  // two bars across the middle of the board (pin rows stay free)
  for (x = [pl*0.25, pl*0.7])
    translate([x - 2, pw/2 - 7, 0]) cube([4, 14, rp_lift]);
  corner_fence(pl, pw, rp_lift + 2.5);
}

module relay_mount() {
  pl = rel_l + fit*2; pw = rel_w + fit*2;
  for (x = [4, pl - 4], y = [4, pw - 4]) translate([x, y, 0]) cylinder(d=5, h=rel_lift);
  corner_fence(pl, pw, rel_lift + 3);
}

module radar_rails() {
  // two vertical rails with a groove for the PCB; antenna face ~1 mm from the window
  g0 = 0.8;                  // gap between inner wall face and PCB front
  g1 = g0 + sen_pcb + 0.4;   // groove back face
  for (side = [0, 1]) {
    x = side == 0 ? sen_x - 3 : sen_x + sen_l - 2;
    translate([x, 0, 0]) difference() {
      cube([5, g1 + 2, sen_h + 2]);
      // groove (2 mm into the board edge)
      translate([side == 0 ? 3 - 0.3 : -0.3, g0, 2]) cube([2.6, sen_pcb + 0.4, sen_h + 5]);
      // clearance for parts on the back of the PCB
      translate([side == 0 ? 4 : -1, g1 - 0.01, 2]) cube([2, 3, sen_h + 5]);
    }
  }
  // bottom stop the board rests on
  translate([sen_x - 3, 0, 0]) cube([sen_l + 6, g0 + sen_pcb + 0.4, 2]);
}

module keyhole() {
  cylinder(d=keyhole_big, h=wall + 1);
  translate([0, -keyhole_len, 0]) cylinder(d=keyhole_small, h=wall + 1);
  translate([-keyhole_small/2, -keyhole_len, 0]) cube([keyhole_small, keyhole_len, wall + 1]);
}

module base() {
  difference() {
    rounded_box(outer_l, outer_w, outer_h);
    translate([wall, wall, floor_t]) cube([inner_l, inner_w, inner_h + 1]);

    // radar window: front wall thinned to window_t
    translate([wall + sen_x, window_t, floor_t + 2])
      cube([sen_l, wall, sen_h]);

    // USB-C slot, left wall, in line with the RP2040
    translate([-1, wall + rp_pos[1] + fit + rp_w/2 - usb_w/2,
               floor_t + rp_lift + 1.6 + 1.6 - usb_h/2])
      cube([wall + 2, usb_w, usb_h]);

    // two cable holes, right wall, at the relay
    for (dy = [-7, 7])
      translate([outer_l - wall - 1, wall + rel_pos[1] + (rel_w + fit*2)/2 + dy, floor_t + rel_lift + 8])
        rotate([0, 90, 0]) cylinder(d=cable_d, h=wall + 2);

    // keyholes in the back wall
    for (x = [outer_l*0.3, outer_l*0.7])
      translate([x, outer_w - wall - 0.01, outer_h*0.6]) rotate([-90, 0, 0]) keyhole();
  }

  translate([wall, wall, floor_t]) {
    radar_rails();
    translate([rp_pos[0], rp_pos[1], 0]) rp2040_mount();
    translate([rel_pos[0], rel_pos[1], 0]) relay_mount();
  }

  // corner bosses for the lid screws
  for (x=[wall + corner_boss/2, outer_l - wall - corner_boss/2],
       y=[wall + corner_boss/2, outer_w - wall - corner_boss/2])
    translate([x, y, floor_t]) difference() {
      cylinder(d=corner_boss, h=inner_h);
      translate([0, 0, inner_h - 12]) cylinder(d=screw_hole, h=13);
    }
}

module lid() {
  difference() {
    union() {
      rounded_box(outer_l, outer_w, lid_t);
      // lip that fits inside the base
      translate([wall + 0.3, wall + 0.3, lid_t]) difference() {
        cube([inner_l - 0.6, inner_w - 0.6, 3]);
        translate([1.6, 1.6, -1]) cube([inner_l - 3.8, inner_w - 3.8, 5]);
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
