import 'dart:typed_data';
import 'dart:ui';

import 'pictures_more.dart';

/// All pictures are drawn in a 1000 x 800 coordinate space and scaled to fit.
const double kPicW = 1000;
const double kPicH = 800;

/// A colouring page: closed regions that can be filled with a tap,
/// plus optional detail lines (mouth, door line ...) that are only outlined.
///
/// Regions are listed back-to-front: later regions cover earlier ones.
class LinePicture {
  LinePicture(this.name, this.regions, {this.details = const []});

  final String name;
  final List<Path> regions;
  final List<Path> details;

  /// For each region, the area where its outline is visible
  /// (everything except the regions that are drawn on top of it).
  late final List<Path> outlineClips = _buildClips();

  List<Path> _buildClips() {
    final all = Path()..addRect(const Rect.fromLTWH(-200, -200, kPicW + 400, kPicH + 400));
    final clips = List<Path>.filled(regions.length, all);
    Path above = Path();
    for (int i = regions.length - 1; i >= 0; i--) {
      clips[i] = Path.combine(PathOperation.difference, all, above);
      above = Path.combine(PathOperation.union, above, regions[i]);
    }
    return clips;
  }

  /// Top-most region under [p], or -1 for the background.
  int hitTest(Offset p) {
    for (int i = regions.length - 1; i >= 0; i--) {
      if (regions[i].contains(p)) return i;
    }
    return -1;
  }
}

// ---------------------------------------------------------------------------
// Shape helpers
// ---------------------------------------------------------------------------

Path circle(double x, double y, double r) =>
    Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r));

Path rect(double l, double t, double r, double b) =>
    Path()..addRect(Rect.fromLTRB(l, t, r, b));

Path rrect(double l, double t, double r, double b, double radius) => Path()
  ..addRRect(RRect.fromLTRBR(l, t, r, b, Radius.circular(radius)));

List<Offset> _pts(List<double> xy) =>
    [for (int i = 0; i < xy.length; i += 2) Offset(xy[i], xy[i + 1])];

/// Straight-edged closed shape.
Path poly(List<double> xy) => Path()..addPolygon(_pts(xy), true);

/// Open line (for details like a mouth).
Path line(List<double> xy) => Path()..addPolygon(_pts(xy), false);

/// Smooth closed shape through the given points (Catmull-Rom spline).
Path blob(List<double> xy) {
  final p = _pts(xy);
  final n = p.length;
  final path = Path()..moveTo(p[0].dx, p[0].dy);
  for (int i = 0; i < n; i++) {
    final p0 = p[(i - 1 + n) % n];
    final p1 = p[i];
    final p2 = p[(i + 1) % n];
    final p3 = p[(i + 2) % n];
    final c1 = p1 + (p2 - p0) / 6;
    final c2 = p2 - (p3 - p1) / 6;
    path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
  }
  return path..close();
}

Path ground(double top) => rect(0, top, kPicW, kPicH);

// ---------------------------------------------------------------------------
// Dinosaurs
// ---------------------------------------------------------------------------

final tRex = LinePicture('T-Rex', [
  ground(750),
  circle(130, 130, 70), // sun
  blob([330, 560, 410, 560, 420, 700, 460, 730, 450, 750, 350, 750, 350, 700]),
  blob([60, 560, 200, 500, 380, 410, 520, 370, 610, 350, 670, 420, 650, 540, 580, 610, 450, 630, 300, 610, 180, 590]),
  blob([430, 520, 540, 540, 550, 690, 600, 720, 590, 750, 470, 750, 470, 690]),
  blob([630, 450, 700, 470, 720, 505, 700, 520, 640, 500]),
  blob([600, 330, 670, 250, 800, 240, 890, 290, 895, 370, 800, 400, 700, 410, 630, 420]),
  circle(790, 295, 20), // eye
], details: [
  line([890, 355, 760, 372]),
]);

final longNeck = LinePicture('Long neck', [
  ground(750),
  circle(130, 130, 70),
  rrect(330, 560, 390, 750, 25),
  rrect(600, 560, 660, 750, 25),
  blob([250, 500, 120, 560, 30, 650, 70, 660, 170, 610, 260, 590]),
  blob([200, 540, 260, 420, 420, 370, 580, 390, 670, 470, 640, 590, 430, 630, 250, 610]),
  blob([560, 440, 630, 300, 690, 170, 760, 140, 790, 190, 730, 320, 680, 470]),
  blob([690, 170, 730, 115, 830, 100, 890, 135, 880, 185, 800, 200, 730, 205]),
  rrect(270, 570, 340, 752, 28),
  rrect(540, 570, 610, 752, 28),
  circle(820, 140, 14),
], details: [
  line([878, 172, 835, 180]),
]);

final triceratops = LinePicture('Triceratops', [
  ground(750),
  circle(130, 130, 70),
  rrect(300, 560, 370, 750, 25),
  rrect(570, 560, 640, 750, 25),
  blob([60, 580, 160, 490, 330, 400, 520, 390, 640, 450, 650, 560, 540, 620, 330, 630, 170, 610]),
  circle(630, 420, 150), // frill
  rrect(230, 570, 310, 752, 28),
  rrect(500, 570, 580, 752, 28),
  blob([600, 400, 700, 370, 830, 420, 900, 490, 850, 530, 720, 540, 620, 500]),
  poly([660, 395, 700, 385, 740, 240]),
  poly([720, 395, 760, 398, 840, 260]),
  poly([830, 432, 865, 452, 905, 370]),
  circle(760, 440, 15),
], details: [
  line([893, 500, 830, 512]),
]);

final stegosaurus = LinePicture('Stegosaurus', [
  ground(750),
  circle(130, 130, 70),
  poly([220, 500, 260, 360, 330, 460]),
  poly([310, 440, 360, 290, 430, 420]),
  poly([410, 420, 470, 260, 540, 420]),
  poly([510, 420, 575, 290, 630, 450]),
  poly([600, 450, 650, 350, 700, 500]),
  poly([110, 580, 70, 480, 160, 560]),
  poly([170, 560, 150, 450, 230, 540]),
  rrect(300, 560, 370, 750, 25),
  rrect(590, 560, 660, 750, 25),
  blob([60, 610, 200, 520, 350, 420, 500, 400, 650, 450, 730, 530, 700, 600, 500, 630, 300, 625, 150, 625]),
  rrect(240, 570, 320, 752, 28),
  rrect(530, 570, 610, 752, 28),
  blob([690, 520, 780, 500, 870, 530, 885, 575, 800, 595, 700, 595]),
  circle(820, 535, 13),
]);

// ---------------------------------------------------------------------------
// Vehicles
// ---------------------------------------------------------------------------

final car = LinePicture('Car', [
  ground(690),
  circle(860, 120, 70),
  poly([270, 430, 360, 270, 650, 270, 760, 430]),
  rrect(110, 420, 890, 610, 60),
  poly([330, 420, 385, 310, 490, 310, 490, 420]),
  poly([520, 420, 520, 310, 625, 310, 690, 420]),
  circle(858, 480, 24),
  rrect(114, 450, 150, 500, 10),
  circle(300, 610, 90),
  circle(300, 610, 35),
  circle(700, 610, 90),
  circle(700, 610, 35),
], details: [
  line([505, 440, 505, 590]),
  line([420, 470, 465, 470]),
]);

final fireTruck = LinePicture('Fire truck', [
  ground(720),
  rect(150, 270, 170, 310),
  rect(490, 270, 510, 310),
  rrect(80, 300, 600, 620, 20),
  rect(100, 230, 560, 270), // ladder
  poly([600, 620, 600, 330, 790, 330, 910, 470, 910, 620]),
  poly([635, 360, 770, 360, 860, 465, 635, 465]),
  rrect(660, 290, 730, 330, 12), // light
  rrect(60, 600, 930, 650, 20),
  circle(230, 660, 75),
  circle(230, 660, 28),
  circle(500, 660, 75),
  circle(500, 660, 28),
  circle(790, 660, 75),
  circle(790, 660, 28),
], details: [
  for (double x = 160; x < 560; x += 60) line([x, 230, x, 270]),
  line([650, 500, 700, 500]),
]);

final train = LinePicture('Train', [
  ground(710),
  circle(720, 130, 40),
  circle(810, 80, 55),
  circle(915, 55, 40),
  circle(500, 355, 50), // dome
  rect(670, 240, 730, 360),
  rrect(645, 205, 755, 245, 12),
  rect(100, 250, 330, 580),
  rrect(80, 220, 350, 265, 15),
  rrect(150, 300, 280, 410, 12),
  rrect(320, 350, 830, 580, 50),
  circle(830, 420, 28), // lamp
  poly([830, 500, 925, 630, 830, 630]),
  rrect(80, 575, 860, 625, 15),
  circle(200, 650, 60),
  circle(200, 650, 20),
  circle(400, 650, 60),
  circle(400, 650, 20),
  circle(600, 650, 60),
  circle(600, 650, 20),
  circle(770, 665, 45),
]);

final tractor = LinePicture('Tractor', [
  ground(720),
  circle(860, 120, 70),
  rect(720, 260, 750, 405), // exhaust pipe
  rect(200, 170, 470, 430),
  rect(235, 205, 435, 395), // window
  rrect(380, 400, 880, 560, 30),
  rrect(840, 420, 900, 540, 15),
  circle(300, 560, 165),
  circle(300, 560, 60),
  circle(760, 625, 95),
  circle(760, 625, 35),
]);

Path cloud(double x, double y, double s) => Path.combine(
      PathOperation.union,
      Path.combine(PathOperation.union, circle(x - 55 * s, y + 10 * s, 40 * s),
          circle(x, y - 10 * s, 55 * s)),
      circle(x + 55 * s, y + 12 * s, 38 * s),
    );

final Path _rocketBody = Path()
  ..moveTo(500, 60)
  ..quadraticBezierTo(610, 170, 600, 330)
  ..lineTo(600, 650)
  ..lineTo(400, 650)
  ..lineTo(400, 330)
  ..quadraticBezierTo(390, 170, 500, 60)
  ..close();

final rocket = LinePicture('Rocket', [
  circle(150, 150, 22),
  circle(850, 200, 26),
  circle(200, 600, 18),
  circle(830, 620, 22),
  poly([400, 520, 290, 660, 290, 720, 420, 640]),
  poly([600, 520, 710, 660, 710, 720, 580, 640]),
  blob([430, 640, 570, 640, 560, 720, 500, 790, 440, 720]), // flame
  _rocketBody,
  Path.combine(PathOperation.intersect, _rocketBody, rect(0, 0, 1000, 200)), // nose
  Path.combine(PathOperation.intersect, _rocketBody, rect(0, 580, 1000, 800)), // band
  circle(500, 320, 55),
  circle(500, 460, 35),
]);

final airplane = LinePicture('Airplane', [
  cloud(180, 150, 1),
  cloud(800, 660, 1.1),
  poly([450, 390, 560, 390, 470, 260, 400, 260]), // far wing
  poly([120, 420, 80, 220, 170, 220, 270, 420]), // tail fin
  rrect(100, 380, 880, 500, 60),
  blob([760, 395, 830, 400, 865, 432, 790, 438]), // cockpit
  for (double x = 350; x <= 630; x += 70) circle(x, 432, 18),
  poly([130, 445, 250, 445, 180, 525, 115, 525]), // tail wing
  poly([430, 455, 600, 455, 470, 650, 380, 650]), // near wing
]);

final digger = LinePicture('Digger', [
  ground(720),
  circle(860, 110, 65),
  rect(220, 350, 248, 440), // exhaust
  rrect(150, 430, 560, 605, 20),
  rect(380, 250, 560, 440), // cab
  rect(410, 280, 530, 405), // window
  poly([530, 470, 590, 440, 790, 240, 840, 290, 620, 520]), // boom
  poly([795, 250, 850, 270, 905, 520, 860, 530]), // stick
  poly([830, 500, 950, 500, 925, 625, 830, 600]), // bucket
  circle(820, 265, 26),
  rrect(120, 600, 620, 720, 60), // tracks
  for (double x = 190; x <= 560; x += 120) circle(x, 660, 35),
]);

Path seaPath(double top) {
  final p = Path()..moveTo(0, top);
  for (double x = 0; x < 1000; x += 125) {
    p.quadraticBezierTo(x + 31, top - 30, x + 62.5, top);
    p.quadraticBezierTo(x + 94, top + 30, x + 125, top);
  }
  return p
    ..lineTo(1000, 800)
    ..lineTo(0, 800)
    ..close();
}

final boat = LinePicture('Boat', [
  circle(140, 130, 65),
  cloud(820, 150, 0.9),
  rect(490, 100, 510, 565), // mast
  poly([510, 100, 600, 125, 510, 150]), // flag
  poly([525, 170, 525, 530, 770, 530]),
  poly([475, 220, 475, 530, 280, 530]),
  poly([190, 560, 810, 560, 730, 690, 270, 690]), // hull
  for (double x = 350; x <= 650; x += 150) circle(x, 605, 18),
  seaPath(640),
]);

final helicopter = LinePicture('Helicopter', [
  cloud(170, 150, 1),
  circle(870, 640, 60),
  rect(590, 215, 630, 290), // rotor mast
  rrect(320, 195, 900, 228, 15), // rotor
  poly([150, 375, 450, 395, 450, 450, 150, 410]), // tail
  circle(140, 395, 50),
  circle(140, 395, 12),
  blob([400, 350, 520, 280, 700, 280, 820, 360, 830, 460, 760, 520, 480, 520, 400, 460]),
  blob([645, 300, 725, 305, 800, 370, 800, 425, 645, 425]), // window
  rect(520, 515, 540, 605),
  rect(700, 515, 720, 605),
  rrect(440, 600, 800, 628, 12), // skid
]);

final bus = LinePicture('Bus', [
  ground(720),
  circle(130, 110, 60),
  rrect(80, 230, 920, 640, 40),
  for (int i = 0; i < 4; i++) rrect(130 + i * 160.0, 280, 250 + i * 160.0, 400, 15),
  rrect(770, 280, 890, 450, 15), // front window
  rect(82, 470, 530, 510), // stripe
  rrect(550, 430, 650, 625, 10), // door
  rrect(880, 540, 915, 585, 8), // light
  circle(240, 650, 70),
  circle(240, 650, 25),
  circle(770, 650, 70),
  circle(770, 650, 25),
]);

final pterodactyl = LinePicture('Pterodactyl', [
  poly([0, 800, 0, 650, 200, 560, 400, 680, 600, 580, 800, 680, 1000, 600, 1000, 800]),
  circle(150, 130, 60), // moon
  poly([500, 300, 400, 245, 525, 290]), // crest
  blob([480, 390, 300, 250, 80, 220, 220, 330, 400, 450]),
  blob([520, 390, 700, 250, 920, 220, 780, 330, 600, 450]),
  blob([440, 380, 500, 350, 560, 380, 560, 480, 500, 525, 440, 480]),
  blob([470, 360, 500, 300, 560, 280, 690, 305, 560, 335, 530, 370]),
  circle(540, 312, 10),
]);

final List<LinePicture> allPictures = [
  tRex,
  longNeck,
  triceratops,
  stegosaurus,
  pterodactyl,
  ...moreDinos,
  car,
  bus,
  fireTruck,
  train,
  tractor,
  digger,
  boat,
  airplane,
  helicopter,
  rocket,
  ...moreVehicles,
];

// More helpers used by pictures_more.dart

/// Wheel with a hub.
List<Path> wheel(double x, double y, double r) => [circle(x, y, r), circle(x, y, r * 0.38)];

Path oval(double cx, double cy, double w, double h) =>
    Path()..addOval(Rect.fromCenter(center: Offset(cx, cy), width: w, height: h));

/// A thick straight bar from (x1,y1) to (x2,y2).
Path bar(double x1, double y1, double x2, double y2, double w) {
  final d = Offset(x2 - x1, y2 - y1);
  final n = Offset(-d.dy, d.dx) / d.distance * (w / 2);
  final a = Offset(x1, y1), b = Offset(x2, y2);
  return Path()..addPolygon([a + n, b + n, b - n, a - n], true);
}

Path unionAll(List<Path> paths) =>
    paths.skip(1).fold(paths.first, (a, p) => Path.combine(PathOperation.union, a, p));

Path intersect(Path a, Path b) => Path.combine(PathOperation.intersect, a, b);

/// Scale a shape by [s] and move it by (dx, dy).
Path moved(Path p, double s, double dx, double dy) => p.transform(Float64List.fromList(
    [s, 0, 0, 0, 0, s, 0, 0, 0, 0, 1, 0, dx, dy, 0, 1]));

List<Path> fish(double x, double y) => [
      poly([x - 45, y, x - 90, y - 30, x - 90, y + 30]),
      blob([x - 50, y, x, y - 30, x + 50, y, x, y + 30]),
    ];
