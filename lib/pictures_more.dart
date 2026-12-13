import 'dart:ui';

import 'pictures.dart';

// ---------------------------------------------------------------------------
// More dinosaurs
// ---------------------------------------------------------------------------

final ankylosaurus = LinePicture('Ankylosaurus', [
  ground(750),
  circle(130, 130, 70),
  rrect(330, 560, 400, 750, 25),
  rrect(600, 560, 670, 750, 25),
  blob([250, 560, 120, 580, 60, 600, 120, 615, 250, 610]),
  circle(70, 600, 45), // tail club
  blob([180, 600, 220, 470, 400, 390, 600, 400, 760, 480, 800, 600, 500, 630]),
  circle(330, 480, 30),
  circle(450, 450, 30),
  circle(570, 460, 30),
  circle(680, 520, 28),
  circle(260, 550, 26),
  rrect(260, 570, 340, 752, 28),
  rrect(560, 570, 640, 752, 28),
  blob([760, 500, 840, 480, 920, 520, 910, 580, 830, 590, 770, 570]),
  circle(860, 520, 12),
]);

final spinosaurus = LinePicture('Spinosaurus', [
  ground(750),
  circle(130, 130, 70),
  blob([300, 440, 330, 250, 420, 160, 520, 170, 600, 270, 620, 380]), // sail
  blob([330, 560, 410, 560, 420, 700, 460, 730, 450, 750, 350, 750, 350, 700]),
  blob([60, 560, 200, 500, 380, 410, 520, 370, 610, 350, 670, 420, 650, 540, 580, 610, 450, 630, 300, 610, 180, 590]),
  blob([430, 520, 540, 540, 550, 690, 600, 720, 590, 750, 470, 750, 470, 690]),
  blob([630, 450, 700, 470, 720, 505, 700, 520, 640, 500]),
  blob([600, 330, 680, 280, 800, 290, 940, 330, 940, 370, 800, 390, 660, 410]),
  circle(720, 318, 16),
], details: [
  line([935, 355, 790, 368]),
]);

final parasaurolophus = LinePicture('Parasaurolophus', [
  ground(750),
  circle(130, 130, 70),
  rrect(330, 560, 390, 750, 25),
  rrect(560, 560, 620, 750, 25),
  blob([230, 500, 100, 520, 20, 560, 100, 585, 240, 590]),
  blob([200, 540, 260, 420, 420, 380, 580, 400, 650, 470, 620, 590, 430, 630, 250, 610]),
  blob([560, 440, 620, 330, 670, 260, 730, 270, 700, 350, 660, 480]),
  blob([670, 245, 560, 160, 535, 185, 650, 285]), // crest
  blob([650, 270, 690, 220, 760, 225, 830, 262, 815, 298, 740, 302, 680, 300]),
  rrect(270, 570, 340, 752, 28),
  rrect(500, 570, 570, 752, 28),
  circle(735, 252, 11),
]);

final raptor = LinePicture('Raptor', [
  ground(750),
  circle(130, 130, 70),
  blob([420, 560, 470, 560, 480, 700, 520, 735, 510, 750, 420, 750, 430, 700]),
  blob([60, 430, 200, 440, 380, 440, 520, 400, 600, 420, 600, 520, 500, 580, 380, 570, 200, 480]),
  blob([380, 520, 470, 540, 470, 690, 520, 730, 510, 752, 400, 752, 410, 690]),
  blob([570, 480, 640, 510, 650, 545, 620, 540, 570, 520]),
  blob([570, 420, 600, 330, 680, 300, 790, 320, 800, 360, 700, 375, 630, 440]),
  circle(690, 328, 12),
], details: [
  line([795, 350, 710, 358]),
]);

final babyDino = LinePicture('Baby dino', [
  ground(720),
  circle(130, 130, 70),
  blob([430, 440, 420, 300, 470, 220, 560, 210, 640, 250, 640, 310, 580, 330, 540, 440]),
  circle(565, 262, 16),
  Path() // cracked egg
    ..moveTo(320, 420)
    ..lineTo(360, 380)
    ..lineTo(400, 430)
    ..lineTo(450, 370)
    ..lineTo(500, 430)
    ..lineTo(550, 370)
    ..lineTo(600, 430)
    ..lineTo(640, 380)
    ..lineTo(680, 420)
    ..cubicTo(700, 600, 620, 740, 500, 740)
    ..cubicTo(380, 740, 300, 600, 320, 420)
    ..close(),
  circle(420, 560, 30),
  circle(580, 600, 35),
  circle(500, 680, 25),
  Path() // shell hat
    ..moveTo(455, 215)
    ..cubicTo(470, 120, 610, 110, 630, 225)
    ..lineTo(600, 195)
    ..lineTo(570, 225)
    ..lineTo(540, 195)
    ..lineTo(510, 225)
    ..lineTo(480, 195)
    ..close(),
], details: [
  line([600, 300, 630, 290]),
]);

final plesiosaur = LinePicture('Sea dino', [
  circle(150, 130, 60),
  seaPath(380),
  blob([300, 560, 220, 660, 260, 680, 360, 600]),
  blob([560, 560, 520, 680, 570, 690, 620, 590]),
  blob([230, 520, 80, 540, 40, 570, 90, 585, 240, 580]),
  blob([200, 520, 300, 440, 500, 430, 640, 470, 660, 560, 500, 620, 300, 610]),
  blob([600, 480, 660, 350, 720, 230, 770, 210, 800, 250, 740, 360, 680, 520]),
  blob([720, 230, 760, 180, 850, 170, 900, 200, 880, 240, 800, 250]),
  circle(820, 200, 11),
  blob([360, 580, 300, 720, 360, 730, 430, 610]),
  blob([600, 580, 640, 720, 700, 710, 650, 580]),
]);

final pachycephalosaurus = LinePicture('Pachycephalosaurus', [
  ground(750),
  circle(130, 130, 70),
  blob([420, 560, 470, 560, 480, 700, 520, 735, 510, 750, 420, 750, 430, 700]),
  blob([60, 430, 200, 440, 380, 440, 520, 400, 600, 420, 600, 520, 500, 580, 380, 570, 200, 480]),
  blob([380, 520, 470, 540, 470, 690, 520, 730, 510, 752, 400, 752, 410, 690]),
  blob([570, 480, 640, 510, 650, 545, 620, 540, 570, 520]),
  blob([560, 440, 580, 350, 660, 300, 760, 310, 810, 370, 780, 420, 690, 430]),
  blob([600, 340, 630, 260, 720, 245, 785, 300, 770, 345, 690, 330]), // dome
  circle(735, 365, 12),
], details: [
  line([805, 395, 740, 400]),
]);

final dimetrodon = LinePicture('Dimetrodon', [
  ground(750),
  circle(130, 130, 70),
  blob([280, 470, 300, 300, 400, 200, 520, 190, 620, 260, 660, 450]), // sail
  rrect(330, 560, 390, 750, 25),
  rrect(600, 560, 660, 750, 25),
  blob([60, 560, 200, 500, 400, 440, 650, 450, 760, 500, 740, 600, 500, 620, 250, 600]),
  blob([720, 470, 820, 440, 920, 480, 920, 550, 820, 560, 740, 560]),
  rrect(270, 570, 340, 752, 28),
  rrect(540, 570, 610, 752, 28),
  circle(840, 480, 12),
], details: [
  line([915, 525, 830, 530]),
]);

final eggNest = LinePicture('Egg nest', [
  ground(720),
  circle(150, 130, 60),
  oval(500, 420, 170, 240),
  oval(370, 470, 150, 210),
  oval(630, 470, 150, 210),
  circle(480, 360, 22),
  circle(530, 420, 18),
  circle(350, 430, 20),
  circle(650, 440, 20),
  blob([170, 520, 500, 540, 830, 520, 790, 660, 500, 710, 210, 660]), // nest
], details: [
  line([260, 590, 420, 620]),
  line([450, 650, 620, 610]),
  line([650, 650, 760, 590]),
]);

final volcano = LinePicture('Volcano', [
  ground(720),
  cloud(500, 120, 1.1),
  poly([130, 720, 400, 300, 600, 300, 870, 720]),
  blob([400, 300, 600, 300, 575, 390, 540, 340, 500, 420, 460, 340, 425, 390]), // lava
  for (final r in longNeck.regions.sublist(2)) moved(r, 0.42, 470, 400),
], details: [
  for (final d in longNeck.details) moved(d, 0.42, 470, 400),
]);

final List<LinePicture> moreDinos = [
  ankylosaurus,
  spinosaurus,
  parasaurolophus,
  raptor,
  pachycephalosaurus,
  dimetrodon,
  plesiosaur,
  babyDino,
  eggNest,
  volcano,
];

// ---------------------------------------------------------------------------
// More vehicles
// ---------------------------------------------------------------------------

final policeCar = LinePicture('Police car', [
  car.regions[0],
  car.regions[1],
  car.regions[2],
  rrect(430, 238, 500, 275, 8),
  rrect(500, 238, 570, 275, 8),
  car.regions[3],
  rect(112, 500, 888, 540),
  ...car.regions.sublist(4),
], details: car.details);

final ambulance = LinePicture('Ambulance', [
  ground(720),
  circle(130, 110, 60),
  rrect(380, 222, 460, 265, 12), // light
  rrect(80, 260, 700, 640, 30),
  unionAll([rect(330, 370, 410, 550), rect(280, 420, 460, 500)]), // cross
  rect(82, 570, 698, 600),
  poly([680, 640, 680, 330, 820, 330, 920, 480, 920, 640]),
  poly([710, 360, 805, 360, 880, 470, 710, 470]),
  ...wheel(230, 650, 75),
  ...wheel(780, 650, 75),
]);

final raceCar = LinePicture('Race car', [
  ground(700),
  rect(100, 330, 140, 470),
  rrect(60, 300, 240, 345, 12), // rear wing
  circle(560, 380, 55), // helmet
  blob([100, 560, 120, 470, 350, 450, 480, 390, 620, 390, 700, 450, 920, 500, 930, 570, 700, 600, 300, 600]),
  circle(380, 520, 50), // number
  poly([850, 560, 960, 555, 960, 600, 850, 600]),
  ...wheel(250, 600, 95),
  ...wheel(800, 605, 90),
]);

final monsterTruck = LinePicture('Monster truck', [
  ground(740),
  circle(130, 100, 55),
  poly([330, 300, 400, 160, 640, 160, 720, 300]),
  poly([380, 290, 430, 190, 600, 190, 660, 290]),
  rrect(120, 300, 880, 460, 40),
  circle(850, 350, 20),
  ...wheel(250, 580, 160),
  ...wheel(750, 580, 160),
]);

final garbageTruck = LinePicture('Garbage truck', [
  ground(720),
  circle(130, 110, 60),
  rrect(80, 280, 620, 610, 30),
  rect(82, 420, 618, 460),
  rrect(30, 440, 100, 580, 10), // bin
  poly([620, 610, 620, 340, 790, 340, 910, 470, 910, 610]),
  poly([650, 370, 770, 370, 860, 465, 650, 465]),
  rrect(60, 595, 930, 640, 18),
  ...wheel(230, 655, 70),
  ...wheel(470, 655, 70),
  ...wheel(790, 655, 70),
]);

final Path _drum = blob([120, 420, 200, 300, 400, 250, 560, 300, 600, 420, 560, 520, 380, 560, 180, 540]);

final cementMixer = LinePicture('Cement mixer', [
  ground(720),
  circle(860, 110, 60),
  poly([60, 520, 120, 480, 140, 500, 80, 560]), // chute
  _drum,
  intersect(_drum, poly([280, 200, 340, 200, 290, 600, 230, 600])),
  intersect(_drum, poly([430, 200, 490, 200, 440, 600, 380, 600])),
  rrect(60, 550, 920, 605, 15),
  poly([640, 560, 640, 330, 790, 330, 910, 450, 910, 560]),
  poly([670, 360, 770, 360, 850, 445, 670, 445]),
  ...wheel(220, 650, 70),
  ...wheel(420, 650, 70),
  ...wheel(790, 650, 70),
]);

final crane = LinePicture('Crane', [
  ground(720),
  circle(130, 110, 60),
  bar(330, 420, 870, 130, 45), // boom
  poly([850, 320, 890, 320, 890, 360, 870, 385, 850, 360]), // hook
  rrect(250, 380, 450, 520, 20),
  rrect(60, 500, 700, 600, 20),
  poly([700, 600, 700, 350, 820, 350, 920, 460, 920, 600]),
  poly([725, 375, 805, 375, 880, 455, 725, 455]),
  ...wheel(170, 640, 60),
  ...wheel(370, 640, 60),
  ...wheel(570, 640, 60),
  ...wheel(800, 640, 60),
], details: [
  line([870, 150, 870, 320]),
]);

final bulldozer = LinePicture('Bulldozer', [
  ground(720),
  circle(130, 110, 60),
  rect(600, 320, 625, 430),
  rect(240, 220, 480, 430),
  rect(270, 250, 450, 400),
  rrect(180, 420, 720, 600, 20),
  poly([600, 560, 830, 500, 830, 560, 600, 610]),
  poly([820, 400, 900, 420, 920, 712, 830, 712]), // blade
  rrect(120, 590, 760, 720, 60),
  for (double x = 190; x <= 700; x += 125) circle(x, 655, 38),
]);

final dumpTruck = LinePicture('Dump truck', [
  ground(720),
  circle(860, 110, 60),
  blob([110, 330, 200, 230, 330, 200, 450, 240, 540, 330]), // sand
  poly([80, 320, 580, 320, 560, 560, 100, 560]),
  poly([580, 600, 580, 330, 760, 330, 900, 470, 900, 600]),
  poly([610, 360, 740, 360, 840, 460, 610, 460]),
  rrect(60, 550, 920, 610, 15),
  ...wheel(210, 650, 75),
  ...wheel(420, 650, 75),
  ...wheel(780, 650, 75),
]);

final motorcycle = LinePicture('Motorcycle', [
  ground(720),
  circle(130, 110, 60),
  blob([300, 460, 420, 400, 600, 400, 700, 440, 640, 520, 400, 540]),
  bar(700, 300, 790, 600, 30), // fork
  rrect(330, 365, 520, 405, 15), // seat
  rrect(330, 520, 560, 560, 20), // exhaust
  rrect(650, 280, 760, 308, 10), // handlebar
  circle(760, 380, 30), // light
  ...wheel(230, 600, 120),
  ...wheel(790, 600, 120),
]);

final bicycle = LinePicture('Bicycle', [
  ground(720),
  circle(130, 110, 60),
  circle(250, 570, 140),
  circle(250, 570, 110),
  circle(250, 570, 20),
  circle(750, 570, 140),
  circle(750, 570, 110),
  circle(750, 570, 20),
  bar(400, 360, 395, 330, 22),
  rrect(330, 310, 460, 345, 14), // seat
  bar(680, 360, 660, 280, 22),
  rrect(610, 262, 720, 290, 12), // handlebar
  unionAll([
    bar(250, 570, 470, 570, 26),
    bar(470, 570, 400, 360, 26),
    bar(400, 360, 680, 360, 26),
    bar(470, 570, 680, 360, 26),
    bar(680, 360, 750, 570, 26),
    bar(250, 570, 400, 360, 26),
  ]),
  circle(470, 570, 35), // pedal
]);

final scooter = LinePicture('Scooter', [
  ground(720),
  circle(130, 110, 60),
  bar(700, 580, 780, 220, 34),
  rrect(690, 195, 870, 230, 14),
  rrect(250, 555, 720, 605, 20),
  ...wheel(300, 640, 60),
  ...wheel(720, 640, 60),
]);

final submarine = LinePicture('Submarine', [
  seaPath(120),
  circle(180, 250, 20),
  circle(150, 190, 14),
  circle(200, 140, 10),
  ...fish(820, 680),
  ...fish(250, 690),
  rect(600, 180, 630, 330),
  rrect(600, 165, 690, 200, 8),
  poly([110, 420, 150, 475, 110, 530, 85, 475]), // propeller
  rrect(480, 280, 680, 400, 30),
  rrect(150, 370, 850, 580, 105),
  circle(330, 475, 35),
  circle(480, 475, 35),
  circle(630, 475, 35),
]);

final Path _funnel1 = rrect(560, 170, 640, 300, 10);
final Path _funnel2 = rrect(680, 170, 760, 300, 10);

final ship = LinePicture('Ship', [
  circle(130, 110, 60),
  cloud(380, 120, 0.8),
  _funnel1,
  intersect(_funnel1, rect(0, 200, 1000, 235)),
  _funnel2,
  intersect(_funnel2, rect(0, 200, 1000, 235)),
  rrect(300, 280, 800, 380, 15),
  for (double x = 350; x <= 750; x += 80) circle(x, 330, 18),
  rrect(220, 370, 860, 480, 15),
  for (double x = 270; x <= 820; x += 80) circle(x, 425, 18),
  poly([80, 470, 940, 470, 840, 660, 160, 660]),
  seaPath(620),
]);

final Path _balloon = blob([500, 80, 680, 140, 740, 300, 660, 470, 560, 560, 440, 560, 340, 470, 260, 300, 320, 140]);

final hotAirBalloon = LinePicture('Hot-air balloon', [
  poly([0, 800, 0, 680, 250, 600, 500, 700, 750, 620, 1000, 690, 1000, 800]),
  circle(870, 110, 60),
  cloud(160, 170, 0.9),
  cloud(850, 450, 0.8),
  _balloon,
  intersect(_balloon, poly([440, 0, 560, 0, 540, 600, 460, 600])),
  intersect(_balloon, poly([280, 0, 330, 0, 400, 600, 360, 600])),
  intersect(_balloon, poly([670, 0, 720, 0, 640, 600, 600, 600])),
  rrect(420, 630, 580, 740, 15),
], details: [
  line([450, 557, 440, 630]),
  line([550, 557, 560, 630]),
]);

final tram = LinePicture('Tram', [
  ground(720),
  circle(130, 90, 50),
  rrect(420, 165, 620, 195, 8),
  rrect(60, 195, 940, 620, 40),
  for (int i = 0; i < 5; i++) rrect(110 + i * 145.0, 250, 220 + i * 145.0, 380, 15),
  rrect(830, 250, 910, 600, 10), // door
  rect(62, 440, 825, 480),
  ...wheel(200, 640, 55),
  ...wheel(340, 640, 55),
  ...wheel(660, 640, 55),
  ...wheel(800, 640, 55),
], details: [
  line([450, 165, 520, 95, 590, 165]),
]);

final doubleDecker = LinePicture('Double-decker bus', [
  ground(720),
  rrect(120, 120, 880, 650, 40),
  for (int i = 0; i < 4; i++) rrect(160 + i * 175.0, 170, 300 + i * 175.0, 290, 15),
  rect(122, 310, 878, 345),
  rrect(160, 370, 300, 480, 15),
  rrect(335, 370, 475, 480, 15),
  rrect(685, 370, 825, 480, 15),
  rrect(510, 370, 650, 630, 10), // door
  ...wheel(280, 650, 70),
  ...wheel(750, 650, 70),
]);

final jeep = LinePicture('Jeep', [
  ground(700),
  circle(860, 110, 60),
  circle(90, 470, 70), // spare wheel
  rrect(380, 300, 470, 385, 15), // seat
  unionAll([
    rect(330, 240, 360, 385),
    rect(330, 228, 660, 255),
    bar(640, 240, 610, 385, 26),
  ]),
  rrect(120, 380, 880, 580, 30),
  circle(855, 430, 22),
  rrect(830, 470, 875, 545, 10),
  ...wheel(280, 590, 100),
  ...wheel(720, 590, 100),
]);

final iceCreamTruck = LinePicture('Ice-cream truck', [
  ground(720),
  circle(860, 100, 55),
  circle(420, 150, 45), // scoop
  poly([380, 180, 460, 180, 420, 262]), // cone
  rrect(80, 260, 700, 640, 30),
  rect(230, 300, 580, 335), // awning
  rrect(250, 340, 560, 470, 15), // window
  rect(82, 560, 698, 595),
  poly([680, 640, 680, 330, 820, 330, 920, 480, 920, 640]),
  poly([710, 360, 805, 360, 880, 470, 710, 470]),
  ...wheel(230, 650, 75),
  ...wheel(780, 650, 75),
]);

final forklift = LinePicture('Forklift', [
  ground(720),
  circle(130, 110, 60),
  rect(720, 150, 760, 640), // mast
  rrect(790, 420, 930, 560, 8), // crate
  poly([760, 560, 950, 560, 950, 590, 760, 590]),
  rrect(330, 350, 420, 440, 15), // seat
  unionAll([rect(260, 200, 285, 440), rect(620, 200, 645, 440), rrect(240, 180, 670, 215, 10)]),
  rrect(150, 450, 240, 630, 20),
  rrect(200, 430, 730, 640, 25),
  ...wheel(320, 650, 75),
  ...wheel(640, 660, 60),
], details: [
  line([790, 420, 930, 560]),
  line([930, 420, 790, 560]),
]);

final roadRoller = LinePicture('Road roller', [
  ground(720),
  circle(860, 110, 60),
  unionAll([rrect(160, 170, 500, 210, 12), rect(180, 205, 205, 430), rect(455, 205, 480, 430)]),
  rect(560, 300, 590, 430),
  rrect(150, 420, 650, 600, 25),
  ...wheel(260, 620, 100),
  ...wheel(760, 600, 120),
]);

final Path _tugFunnel = rrect(560, 250, 630, 400, 10);

final tugboat = LinePicture('Tugboat', [
  circle(130, 110, 60),
  circle(620, 200, 30),
  circle(680, 140, 40),
  circle(760, 90, 30),
  _tugFunnel,
  intersect(_tugFunnel, rect(0, 280, 1000, 310)),
  rrect(360, 300, 600, 460, 15),
  rrect(390, 330, 460, 400, 10),
  rrect(490, 330, 560, 400, 10),
  poly([120, 450, 900, 450, 830, 660, 200, 660]),
  circle(300, 530, 38),
  circle(300, 530, 16),
  circle(700, 530, 38),
  circle(700, 530, 16),
  seaPath(620),
]);

final jet = LinePicture('Jet', [
  cloud(160, 150, 0.9),
  cloud(850, 650, 1),
  poly([470, 620, 330, 700, 330, 730, 480, 690]),
  poly([530, 620, 670, 700, 670, 730, 520, 690]),
  poly([460, 330, 100, 520, 100, 570, 470, 480]),
  poly([540, 330, 900, 520, 900, 570, 530, 480]),
  rrect(240, 430, 285, 520, 15),
  rrect(715, 430, 760, 520, 15),
  blob([500, 80, 540, 200, 550, 600, 520, 720, 480, 720, 450, 600, 460, 200]),
  blob([480, 160, 500, 125, 520, 160, 515, 235, 485, 235]),
]);

final spaceShuttle = LinePicture('Space shuttle', [
  for (final p in [[90, 120], [300, 90], [520, 220], [140, 680], [600, 720], [900, 650], [950, 330]])
    circle(p[0].toDouble(), p[1].toDouble(), 14),
  oval(820, 170, 280, 60), // planet ring
  circle(820, 170, 90),
  blob([160, 410, 70, 430, 20, 460, 70, 490, 160, 510]), // flame
  poly([200, 390, 160, 240, 230, 240, 330, 390]),
  blob([150, 450, 250, 380, 700, 380, 860, 420, 920, 460, 860, 500, 700, 520, 250, 520]),
  blob([770, 410, 840, 425, 860, 450, 790, 450]),
  poly([300, 500, 600, 500, 420, 640, 300, 640]),
]);

final ufo = LinePicture('UFO', [
  ground(760),
  circle(130, 110, 55),
  for (final p in [[320, 90], [700, 70], [880, 200], [90, 330], [900, 420]])
    circle(p[0].toDouble(), p[1].toDouble(), 14),
  poly([420, 490, 580, 490, 720, 760, 280, 760]), // light beam
  circle(500, 340, 120), // dome
  circle(500, 320, 45), // alien
  circle(482, 312, 10),
  circle(518, 312, 10),
  blob([180, 430, 300, 370, 700, 370, 820, 430, 700, 500, 300, 500]),
  for (double x = 300; x <= 700; x += 100) circle(x, 440, 22),
]);

final List<LinePicture> moreVehicles = [
  policeCar,
  ambulance,
  raceCar,
  monsterTruck,
  jeep,
  iceCreamTruck,
  doubleDecker,
  tram,
  garbageTruck,
  cementMixer,
  dumpTruck,
  crane,
  bulldozer,
  forklift,
  roadRoller,
  motorcycle,
  bicycle,
  scooter,
  ship,
  tugboat,
  submarine,
  hotAirBalloon,
  jet,
  spaceShuttle,
  ufo,
];
