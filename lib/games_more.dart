// Five more bedtime games: brushing teeth, tidying toys, a picture puzzle,
// a sleepy star piano and hatching eggs. Each one gets a little different
// every time "next" is pressed.
part of 'games.dart';

// ---------------------------------------------------------------------------
// 11. Brush the teeth – rub the toothbrush over the teeth until they shine
// ---------------------------------------------------------------------------

class TeethGame extends StatefulWidget {
  const TeethGame({super.key});
  @override
  State<TeethGame> createState() => _TeethState();
}

class _TeethState extends _GameState<TeethGame> {
  static const skins = [_sage, _brown, _peach, _pink];
  var dirt = <double>[];
  Offset? brush;
  double swishAt = -1, cleanAt = -1, shut = 0;
  final foam = <_Spark>[];
  final stars = _Stars(25, maxY: 0.25);

  int get kind => level % skins.length;
  int get perRow => const [5, 4, 6, 5][level % 4];
  Color get skin => skins[kind];
  Offset get centre => Offset(size.width / 2, size.height * 0.52);
  double get hs => math.min(size.width * 0.34, size.height * 0.27);
  Rect get mouth => Rect.fromCenter(center: centre + Offset(0, hs * 0.38), width: hs * 1.5, height: hs * 0.8);
  bool get clean => dirt.isNotEmpty && dirt.every((d) => d <= 0);

  Rect tooth(int i) {
    final m = mouth;
    final tw = m.width * 0.84 / perRow;
    final th = m.height * 0.3;
    final x = m.left + m.width * 0.08 + tw * (i % perRow);
    return i < perRow
        ? Rect.fromLTWH(x + 2, m.top + m.height * 0.05, tw - 4, th)
        : Rect.fromLTWH(x + 2, m.bottom - m.height * 0.05 - th, tw - 4, th);
  }

  @override
  bool get finished => clean && t - cleanAt > 1.2;

  @override
  void initState() {
    super.initState();
    reset();
  }

  @override
  void reset() {
    dirt = List.filled(perRow * 2, 1.0);
    foam.clear();
    brush = null;
    shut = 0;
    cleanAt = -1;
  }

  @override
  void tick(double dt) {
    shut += ((clean ? 1 : 0) - shut) * math.min(1, dt * 1.5);
    for (final f in foam) {
      f.age += dt;
      f.pos += f.vel * dt;
    }
    foam.removeWhere((f) => f.age > 1.2);
  }

  void scrub(Offset p, double moved) {
    if (clean || moved <= 0) return;
    var hit = false;
    for (var i = 0; i < dirt.length; i++) {
      final r = tooth(i);
      if (dirt[i] > 0 && r.inflate(r.width * 0.45).contains(p)) {
        hit = true;
        dirt[i] -= moved / (u * 0.3);
        if (dirt[i] <= 0) {
          dirt[i] = 0;
          if (clean) {
            cleanAt = t;
            Audio.play('chime', volume: 0.6);
          } else {
            Audio.twinkle();
          }
        }
      }
    }
    if (!hit) return;
    if (foam.length < 40) {
      foam.add(_Spark(p + Offset((_rnd.nextDouble() - 0.5) * 30, (_rnd.nextDouble() - 0.5) * 20),
          Offset((_rnd.nextDouble() - 0.5) * 30, -10 - _rnd.nextDouble() * 20), _cream));
    }
    if (t - swishAt > 0.35) {
      swishAt = t;
      Audio.play('brush', volume: 0.45);
    }
  }

  @override
  void down(Offset p) => brush = p;

  @override
  void move(Offset p) {
    final moved = brush == null ? 0.0 : (p - brush!).distance;
    brush = p;
    scrub(p, moved);
  }

  @override
  void up(Offset p) => brush = null;

  void paintBrush(Canvas c, Offset head, double angle) {
    c.save();
    c.translate(head.dx, head.dy);
    c.rotate(angle);
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(hs * 0.12, -hs * 0.05, hs * 0.95, hs * 0.1), Radius.circular(hs * 0.05)),
        _fill(_coral));
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(-hs * 0.16, -hs * 0.06, hs * 0.34, hs * 0.12), Radius.circular(hs * 0.04)),
        _fill(_cream));
    for (var k = 0; k < 6; k++) {
      c.drawLine(Offset(-hs * 0.13 + k * hs * 0.05, -hs * 0.06), Offset(-hs * 0.13 + k * hs * 0.05, -hs * 0.17),
          _stroke(_butter, math.max(2, hs * 0.025)));
    }
    c.restore();
  }

  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, _fill(kBackground));
    stars.paint(c, s, t);
    _moon(c, Offset(s.width * 0.86, s.height * 0.2), u * 0.05);
    final o = centre;
    final dark = Color.lerp(skin, Colors.black, 0.3)!;
    // Ears or spikes, depending on who we are brushing tonight.
    if (kind == 1) {
      for (final x in [-0.85, 0.85]) {
        c.drawCircle(o + Offset(x * hs, -hs * 0.8), hs * 0.32, _fill(skin));
        c.drawCircle(o + Offset(x * hs, -hs * 0.8), hs * 0.16, _fill(_pink.withValues(alpha: 0.6)));
      }
    } else if (kind == 3) {
      for (final x in [-0.6, 0.6]) {
        c.drawOval(Rect.fromCenter(center: o + Offset(x * hs, -hs * 0.9), width: hs * 0.3, height: hs * 0.45), _fill(dark));
      }
    } else {
      for (final x in [-0.5, 0.0, 0.5]) {
        c.drawPath(
            Path()
              ..moveTo(o.dx + (x - 0.22) * hs, o.dy - hs * 0.85)
              ..lineTo(o.dx + x * hs, o.dy - hs * 1.25)
              ..lineTo(o.dx + (x + 0.22) * hs, o.dy - hs * 0.85)
              ..close(),
            _fill(dark));
      }
    }
    c.drawOval(Rect.fromCenter(center: o, width: hs * 2.3, height: hs * 2.0), _fill(skin));
    // Eyes: open while brushing, closed when the teeth are clean.
    for (final x in [-0.45, 0.45]) {
      final e = o + Offset(x * hs, -hs * 0.4);
      if (shut > 0.5) {
        c.drawArc(Rect.fromCenter(center: e, width: hs * 0.3, height: hs * 0.22), 0.25, math.pi - 0.5, false,
            _stroke(_ink, hs * 0.06));
      } else {
        c.drawCircle(e, hs * 0.15, _fill(_cream));
        c.drawCircle(e + Offset(0, hs * 0.03), hs * 0.08, _fill(_ink));
      }
      c.drawCircle(e + Offset(x * hs * 0.4, hs * 0.32), hs * 0.12, _fill(_pink.withValues(alpha: 0.45)));
    }
    // Mouth closes into a smile at the end.
    final m = mouth;
    if (shut < 0.98) {
      c.save();
      c.translate(m.center.dx, m.center.dy);
      c.scale(1, 1 - shut);
      c.translate(-m.center.dx, -m.center.dy);
      final mr = RRect.fromRectAndRadius(m, Radius.circular(m.height * 0.45));
      c.drawRRect(mr, _fill(const Color(0xFF4A1E18)));
      c.save();
      c.clipRRect(mr);
      c.drawOval(Rect.fromCenter(center: m.bottomCenter, width: m.width * 0.6, height: m.height * 0.7),
          _fill(const Color(0xFFC8646A)));
      for (var i = 0; i < dirt.length; i++) {
        final r = tooth(i);
        c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(r.width * 0.3)), _fill(_cream));
        final d = dirt[i];
        if (d > 0) {
          c.drawCircle(r.center, r.width * 0.3, _fill(const Color(0xFF8C7A3C).withValues(alpha: 0.4 + 0.5 * d)));
          c.drawCircle(r.center + Offset(r.width * 0.2, -r.height * 0.15), r.width * 0.14,
              _fill(const Color(0xFF6E8A40).withValues(alpha: 0.6 * d)));
        } else {
          c.drawLine(r.topLeft + Offset(r.width * 0.3, r.height * 0.25), r.topLeft + Offset(r.width * 0.3, r.height * 0.6),
              _stroke(Colors.white.withValues(alpha: 0.8), 2.5));
        }
      }
      c.restore();
      c.restore();
    }
    if (shut > 0.02) {
      c.drawArc(Rect.fromCenter(center: m.center - Offset(0, m.height * 0.25), width: m.width * 0.7, height: m.height * 0.7),
          0.35, math.pi - 0.7, false, _stroke(_ink.withValues(alpha: shut), hs * 0.06));
    }
    for (final f in foam) {
      final k = 1 - f.age / 1.2;
      c.drawCircle(f.pos, hs * 0.05 * (0.6 + f.age), _fill(_cream.withValues(alpha: 0.7 * k)));
    }
    if (clean) {
      for (var i = 0; i < 5; i++) {
        final a = t * 0.6 + i * math.pi * 2 / 5;
        final p = o + Offset(math.cos(a) * hs * 1.4, math.sin(a) * hs * 1.15);
        c.drawPath(_starPath(p, hs * 0.07 * shut), _fill(_butter));
      }
      _zzz(c, o + Offset(hs * 0.9, -hs * 0.9), hs * 0.18, t);
    } else {
      // The brush follows the finger, or waits on the side.
      final b = brush;
      if (b != null) {
        paintBrush(c, b, 0.6 + math.sin(t * 18) * 0.05);
      } else {
        paintBrush(c, Offset(s.width * 0.8, s.height * 0.78) + Offset(0, math.sin(t * 2) * 6), -0.3);
      }
    }
  }
}

// ---------------------------------------------------------------------------
// 12. Tidy up – drag the toys into the toy box, then the lid closes
// ---------------------------------------------------------------------------

/// Toys: 0–5 are the plush friends, 6 a ball, 7 a block.
void _toy(Canvas c, int kind, Offset o, double s) {
  switch (kind) {
    case 6:
      c.drawCircle(o, s, _fill(_coral));
      c.save();
      c.clipPath(Path()..addOval(Rect.fromCircle(center: o, radius: s)));
      c.drawRect(Rect.fromCenter(center: o, width: s * 2, height: s * 0.5), _fill(_cream));
      c.restore();
      c.drawCircle(o + Offset(-s * 0.35, -s * 0.4), s * 0.15, _fill(Colors.white.withValues(alpha: 0.4)));
    case 7:
      final r = RRect.fromRectAndRadius(Rect.fromCenter(center: o, width: s * 1.8, height: s * 1.8), Radius.circular(s * 0.25));
      c.drawRRect(r, _fill(_butter));
      c.drawRRect(r, _stroke(Color.lerp(_butter, Colors.black, 0.3)!, s * 0.1));
      c.drawPath(_starPath(o, s * 0.6), _fill(_coral));
    default:
      _critter(c, kind, o, s * 0.85);
  }
}

class _Toy {
  _Toy(this.kind, this.spot);
  final int kind;
  final Offset spot; // home spot, as a fraction of the play area
  Offset pos = Offset.zero;
  int? slot;
}

class ToysGame extends StatefulWidget {
  const ToysGame({super.key});
  @override
  State<ToysGame> createState() => _ToysState();
}

class _ToysState extends _GameState<ToysGame> {
  static const counts = [4, 5, 6, 3, 7];
  var toys = <_Toy>[];
  int? drag;
  Offset grab = Offset.zero;
  double close = 0;
  final stars = _Stars(20, maxY: 0.3);

  bool get wide => size.width > size.height;
  double get ts => u * 0.085;
  int get n => toys.length;
  Rect get box => wide
      ? Rect.fromCenter(center: Offset(size.width * 0.76, size.height * 0.72), width: size.width * 0.4, height: ts * 3.2)
      : Rect.fromCenter(center: Offset(size.width * 0.5, size.height * 0.8), width: size.width * 0.8, height: ts * 3.2);
  Rect get area => wide
      ? Rect.fromLTRB(size.width * 0.08, size.height * 0.3, size.width * 0.5, size.height * 0.88)
      : Rect.fromLTRB(size.width * 0.12, size.height * 0.2, size.width * 0.88, size.height * 0.58);
  Offset homeOf(_Toy toy) => area.topLeft + Offset(toy.spot.dx * area.width, toy.spot.dy * area.height);
  Offset slotPos(int k) => Offset(box.left + box.width * (k + 0.5) / n, box.top - ts * 0.25);
  Offset target(_Toy toy) => toy.slot == null ? homeOf(toy) : slotPos(toy.slot!);
  bool get allIn => toys.isNotEmpty && toys.every((x) => x.slot != null);

  @override
  bool get finished => allIn && drag == null && close > 0.95;

  @override
  void initState() {
    super.initState();
    reset();
  }

  @override
  void reset() {
    final count = counts[level % counts.length];
    final kinds = (List.generate(8, (i) => i)..shuffle(_rnd)).take(count).toList();
    final spots = [
      for (var r = 0; r < 3; r++)
        for (var col = 0; col < 3; col++) Offset((col + 0.5) / 3, (r + 0.5) / 3),
    ]..shuffle(_rnd);
    toys = [
      for (var i = 0; i < count; i++)
        _Toy(kinds[i], spots[i] + Offset((_rnd.nextDouble() - 0.5) * 0.12, (_rnd.nextDouble() - 0.5) * 0.12)),
    ];
    drag = null;
    close = 0;
  }

  @override
  void layout(Size s) {
    for (final toy in toys) {
      toy.pos = target(toy);
    }
  }

  @override
  void tick(double dt) {
    for (var i = 0; i < n; i++) {
      if (i != drag) toys[i].pos += (target(toys[i]) - toys[i].pos) * math.min(1, dt * 6);
    }
    close += ((allIn && drag == null ? 1 : 0) - close) * math.min(1, dt * 1.6);
  }

  @override
  void down(Offset p) {
    if (drag != null || allIn) return;
    for (var i = n - 1; i >= 0; i--) {
      if (toys[i].slot == null && (p - toys[i].pos).distance < ts * 1.7) {
        drag = i;
        grab = toys[i].pos - p;
        Audio.play('tap', volume: 0.4);
        return;
      }
    }
  }

  @override
  void move(Offset p) {
    if (drag != null) toys[drag!].pos = p + grab;
  }

  @override
  void up(Offset p) {
    final i = drag;
    if (i == null) return;
    drag = null;
    if (!box.inflate(ts * 1.2).contains(toys[i].pos)) return;
    toys[i].slot = toys.where((x) => x.slot != null).length;
    Audio.play(allIn ? 'chime' : 'twinkle${i % 3 + 1}', volume: 0.6);
  }

  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, _fill(const Color(0xFF1C140C)));
    final floorY = wide ? s.height * 0.62 : s.height * 0.68;
    c.drawRect(Rect.fromLTRB(0, floorY, s.width, s.height), _fill(const Color(0xFF2A1D12)));
    stars.paint(c, Size(s.width, s.height * 0.6), t, bright: 0.6);
    _moon(c, Offset(s.width * 0.88, s.height * 0.16), u * 0.05);
    // Rug under the toys.
    c.drawOval(area.inflate(ts * 0.6), _fill(const Color(0xFF3A2416).withValues(alpha: 0.7)));
    final b = box;
    final woodDark = Color.lerp(_wood, Colors.black, 0.35)!;
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(b.left, b.top - ts * 0.2, b.right, b.bottom), Radius.circular(ts * 0.3)),
        _fill(woodDark));
    for (final toy in toys) {
      if (toy.slot != null && toys.indexOf(toy) != drag) _toy(c, toy.kind, toy.pos, ts);
    }
    final front = Rect.fromLTRB(b.left, b.top + ts * 0.45, b.right, b.bottom);
    c.drawRRect(RRect.fromRectAndRadius(front, Radius.circular(ts * 0.3)), _fill(_wood));
    for (var k = 1; k < 3; k++) {
      final y = front.top + front.height * k / 3;
      c.drawLine(Offset(front.left + 8, y), Offset(front.right - 8, y), _stroke(woodDark, 3));
    }
    // The lid swings down over the toys once they are all in.
    final open = Rect.fromLTRB(b.left, b.top - ts * 1.7 - b.height * 0.55, b.right, b.top - ts * 1.7);
    final shut = Rect.fromLTRB(b.left - 6, b.top - ts * 1.5, b.right + 6, b.top + ts * 0.55);
    final lid = Rect.lerp(open, shut, close)!;
    c.drawRRect(RRect.fromRectAndRadius(lid, Radius.circular(ts * 0.35)), _fill(Color.lerp(_wood, _brown, 0.3)!));
    if (close > 0.5) {
      _face(c, front.center, math.min(front.height, front.width) * 0.6);
      _zzz(c, lid.topRight + Offset(-ts, ts * 0.2), ts * 0.6, t);
    }
    for (var i = 0; i < n; i++) {
      if (toys[i].slot == null && i != drag) _toy(c, toys[i].kind, toys[i].pos, ts);
    }
    if (drag != null) _toy(c, toys[drag!].kind, toys[drag!].pos, ts * 1.15);
  }
}

// ---------------------------------------------------------------------------
// 13. Picture puzzle – put the pieces of a coloured picture back together
// ---------------------------------------------------------------------------

class _PuzzlePiece {
  _PuzzlePiece(this.index, this.spot);
  final int index;
  final Offset spot;
  Offset pos = Offset.zero; // top-left corner
  bool placed = false;
}

class PuzzleGame extends StatefulWidget {
  const PuzzleGame({super.key});
  @override
  State<PuzzleGame> createState() => _PuzzleState();
}

class _PuzzleState extends _GameState<PuzzleGame> {
  static const grids = [(2, 1), (2, 2), (2, 2), (3, 2)];
  final seed = _rnd.nextInt(1000);
  late LinePicture picture;
  late Drawing drawing;
  var pieces = <_PuzzlePiece>[];
  int? drag;
  Offset grab = Offset.zero;
  double doneAt = -1;

  bool get wide => size.width > size.height;
  (int, int) get grid => grids[level < 4 ? level : 3 - level % 2];
  Rect get frame {
    final area = wide
        ? Rect.fromLTRB(size.width * 0.04, 90, size.width * 0.5, size.height - 16)
        : Rect.fromLTRB(16, 90, size.width - 16, size.height * 0.52);
    final w = math.min(area.width, area.height * 4 / 3);
    return Rect.fromCenter(center: area.center, width: w, height: w * 3 / 4);
  }

  Rect get tray => wide
      ? Rect.fromLTRB(size.width * 0.58, 90, size.width - 16, size.height - 16)
      : Rect.fromLTRB(16, size.height * 0.55, size.width - 16, size.height - 16);
  Size get cell => Size(frame.width / grid.$1, frame.height / grid.$2);
  Offset cellAt(int j) => frame.topLeft + Offset((j % grid.$1) * cell.width, (j ~/ grid.$1) * cell.height);
  Offset homeOf(_PuzzlePiece p) {
    final o = tray.topLeft + Offset(p.spot.dx * tray.width, p.spot.dy * tray.height) - Offset(cell.width / 2, cell.height / 2);
    return Offset(o.dx.clamp(8.0, math.max(8.0, size.width - cell.width - 8)),
        o.dy.clamp(84.0, math.max(84.0, size.height - cell.height - 8)));
  }

  @override
  bool get finished => pieces.isNotEmpty && drag == null && pieces.every((p) => p.placed) && t - doneAt > 0.8;

  @override
  void initState() {
    super.initState();
    reset();
  }

  @override
  void reset() {
    picture = allPictures[(seed + level * 7) % allPictures.length];
    drawing = _coloured(picture);
    final (cols, rows) = grid;
    final n = cols * rows;
    final spots = [
      for (var j = 0; j < n; j++)
        Offset((j % cols + 0.5) / cols, (j ~/ cols + 0.5) / rows) +
            Offset((_rnd.nextDouble() - 0.5) * 0.1, (_rnd.nextDouble() - 0.5) * 0.1),
    ]..shuffle(_rnd);
    pieces = [for (var j = 0; j < n; j++) _PuzzlePiece(j, spots[j])];
    drag = null;
    doneAt = -1;
  }

  @override
  void layout(Size s) {
    for (final p in pieces) {
      p.pos = p.placed ? cellAt(p.index) : homeOf(p);
    }
  }

  @override
  void tick(double dt) {
    for (var i = 0; i < pieces.length; i++) {
      if (i == drag) continue;
      final p = pieces[i];
      final target = p.placed ? cellAt(p.index) : homeOf(p);
      p.pos += (target - p.pos) * math.min(1, dt * 7);
    }
  }

  @override
  void down(Offset p) {
    if (drag != null) return;
    for (var i = pieces.length - 1; i >= 0; i--) {
      final pc = pieces[i];
      if (!pc.placed && (pc.pos & cell).inflate(10).contains(p)) {
        drag = i;
        grab = pc.pos - p;
        // Bring it to the top.
        pieces.add(pieces.removeAt(i));
        drag = pieces.length - 1;
        Audio.play('tap', volume: 0.4);
        return;
      }
    }
  }

  @override
  void move(Offset p) {
    if (drag != null) pieces[drag!].pos = p + grab;
  }

  @override
  void up(Offset p) {
    final i = drag;
    if (i == null) return;
    drag = null;
    final pc = pieces[i];
    if ((pc.pos - cellAt(pc.index)).distance < math.min(cell.width, cell.height) * 0.45) {
      pc.placed = true;
      if (pieces.every((x) => x.placed)) {
        doneAt = t;
        Audio.play('chime', volume: 0.6);
      } else {
        Audio.play('twinkle${pc.index % 3 + 1}', volume: 0.6);
      }
    }
  }

  void paintPiece(Canvas c, _PuzzlePiece p, {bool lifted = false}) {
    final r = p.pos & cell;
    final rr = RRect.fromRectAndRadius(r, const Radius.circular(10));
    if (!p.placed) c.drawRRect(rr.shift(const Offset(4, 6)), _fill(Colors.black.withValues(alpha: 0.35)));
    c.save();
    c.clipRRect(rr);
    final shift = p.pos - cellAt(p.index);
    c.translate(frame.left + shift.dx, frame.top + shift.dy);
    PagePainter(drawing, picture, outlineWidth: 6, margin: 0.9).paint(c, frame.size);
    c.restore();
    if (!p.placed) c.drawRRect(rr, _stroke(lifted ? _butter : _cream.withValues(alpha: 0.6), 3));
  }

  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, _fill(const Color(0xFF1A120B)));
    final f = frame;
    final done = pieces.every((p) => p.placed);
    if (done) _glowAt(c, f.center, f.width * 0.8, _butter, 0.2);
    c.drawRRect(RRect.fromRectAndRadius(f.inflate(8), const Radius.circular(14)), _fill(_wood));
    // A faint picture shows where everything goes.
    c.save();
    c.clipRect(f);
    c.translate(f.left, f.top);
    c.saveLayer(Offset.zero & f.size, Paint()..color = Colors.black.withValues(alpha: 0.22));
    PagePainter(drawing, picture, outlineWidth: 6, margin: 0.9).paint(c, f.size);
    c.restore();
    c.restore();
    for (var j = 0; j < pieces.length; j++) {
      final r = cellAt(j) & cell;
      c.drawRect(r, _stroke(_cream.withValues(alpha: 0.15), 2));
    }
    for (final p in pieces.where((p) => p.placed)) {
      paintPiece(c, p);
    }
    for (var i = 0; i < pieces.length; i++) {
      if (!pieces[i].placed) paintPiece(c, pieces[i], lifted: i == drag);
    }
    if (done) _zzz(c, f.topRight + Offset(-u * 0.08, u * 0.06), u * 0.05, t);
  }
}

// ---------------------------------------------------------------------------
// 14. Star piano – sleepy singing stars; later rounds teach a lullaby
// ---------------------------------------------------------------------------

class MusicGame extends StatefulWidget {
  const MusicGame({super.key});
  @override
  State<MusicGame> createState() => _MusicState();
}

class _MusicState extends _GameState<MusicGame> {
  /// Free play, then "Twinkle, Twinkle", then "Mary had a little lamb".
  static const melodies = [
    <int>[],
    [0, 0, 4, 4, 5, 5, 4, 3, 3, 2, 2, 1, 1, 0],
    [2, 1, 0, 1, 2, 2, 2, 1, 1, 1, 2, 4, 4],
  ];
  static const colors = [_coral, _peach, _butter, _sage, _cream, _pink, _brown, _coral];
  final bounce = List.filled(8, 0.0);
  final notes = <_Spark>[];
  final stars = _Stars(30, maxY: 0.4);
  int taps = 0, step = 0;

  List<int> get melody => melodies[level % melodies.length];

  @override
  bool get finished => melody.isEmpty ? taps >= 20 : step >= melody.length;

  double get r => math.min(size.width * 0.055, size.height * 0.08);
  Offset pos(int i) =>
      Offset(size.width * (0.09 + 0.82 * i / 7),
          size.height * 0.72 - math.min(size.height * 0.3, size.width * 0.3) * math.sin(math.pi * i / 7));

  @override
  void reset() {
    taps = 0;
    step = 0;
    notes.clear();
  }

  @override
  void tick(double dt) {
    for (var i = 0; i < 8; i++) {
      bounce[i] = math.max(0, bounce[i] - dt * 2.5);
    }
    for (final n in notes) {
      n.age += dt;
      n.pos += n.vel * dt;
    }
    notes.removeWhere((n) => n.age > 1.6);
  }

  @override
  void down(Offset p) {
    var best = -1;
    var bestD = r * 1.7;
    for (var i = 0; i < 8; i++) {
      final d = (pos(i) - p).distance;
      if (d < bestD) {
        best = i;
        bestD = d;
      }
    }
    if (best < 0) return;
    Audio.play('note$best', volume: 0.7);
    bounce[best] = 1;
    taps++;
    notes.add(_Spark(pos(best) - Offset(0, r * 1.2), Offset((_rnd.nextDouble() - 0.5) * 30, -u * 0.12), colors[best]));
    if (melody.isNotEmpty && step < melody.length && best == melody[step]) step++;
  }

  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, _fill(kBackground));
    stars.paint(c, s, t);
    _moon(c, Offset(s.width * 0.5, s.height * 0.16), u * 0.06, glow: 0.15 + (finished ? 0.25 : 0));
    // Progress for the song rounds.
    final m = melody;
    for (var k = 0; k < m.length; k++) {
      final o = Offset(s.width / 2 + (k - (m.length - 1) / 2) * u * 0.035, s.height * 0.16 + u * 0.1);
      c.drawCircle(o, u * 0.009, k < step ? _fill(colors[m[k]]) : _stroke(_cream.withValues(alpha: 0.3), 1.5));
    }
    // A soft rainbow branch the stars sit on.
    final branch = Path()..moveTo(pos(0).dx, pos(0).dy + r);
    for (var i = 1; i < 8; i++) {
      branch.lineTo(pos(i).dx, pos(i).dy + r);
    }
    c.drawPath(branch, _stroke(_wood, 6));
    final next = m.isNotEmpty && step < m.length ? m[step] : -1;
    for (var i = 0; i < 8; i++) {
      final b = bounce[i];
      final o = pos(i) - Offset(0, math.sin(b * math.pi) * r * 0.5);
      if (i == next) _glowAt(c, o, r * 2.8, _butter, 0.3 + 0.2 * math.sin(t * 5));
      _glowAt(c, o, r * 2, colors[i], 0.15 + 0.3 * b);
      final rr = r * (1 + 0.2 * b) * (0.85 + 0.03 * i);
      c.drawPath(_starPath(o, rr * 1.25, inner: 0.55), _fill(colors[i]));
      _face(c, o + Offset(0, rr * 0.15), rr * 0.55, asleep: b < 0.1);
    }
    for (final n in notes) {
      final k = 1 - n.age / 1.6;
      _text(c, '♪', n.pos, r * 0.9, n.color.withValues(alpha: k));
    }
    if (finished) _zzz(c, Offset(s.width * 0.5 + u * 0.07, s.height * 0.14), u * 0.04, t);
  }
}

// ---------------------------------------------------------------------------
// 15. Hatching eggs – tap the eggs until the sleepy babies come out
// ---------------------------------------------------------------------------

class _Egg {
  _Egg(this.color, this.baby);
  final Color color;
  final int baby; // 0 dino, 1 owl, 2 chick
  int cracks = 0;
  double wobble = 0, hatchAt = -1;
}

void _chick(Canvas c, Offset o, double s) {
  c.drawCircle(o, s, _fill(_butter));
  c.drawPath(
      Path()
        ..moveTo(o.dx - s * 0.15, o.dy + s * 0.15)
        ..lineTo(o.dx + s * 0.15, o.dy + s * 0.15)
        ..lineTo(o.dx, o.dy + s * 0.38)
        ..close(),
      _fill(_peach));
  for (final a in [-0.3, 0.0, 0.3]) {
    c.drawLine(o + Offset(0, -s * 0.9), o + Offset(math.sin(a) * s * 0.35, -s * 1.3), _stroke(_butter, s * 0.1));
  }
  _face(c, o - Offset(0, s * 0.05), s * 0.75);
}

class EggsGame extends StatefulWidget {
  const EggsGame({super.key});
  @override
  State<EggsGame> createState() => _EggsState();
}

class _EggsState extends _GameState<EggsGame> {
  static const counts = [3, 2, 4, 3];
  static const shells = [_cream, _peach, _sage, _butter, _pink];
  var eggs = <_Egg>[];
  double lastHatch = -1;
  final stars = _Stars(35, maxY: 0.45);

  int get n => eggs.length;
  double get e => math.min(size.width * 0.8 / math.max(3, n) * 0.3, size.height * 0.12);
  Offset eggPos(int i) {
    final spacing = math.min(size.width * 0.8 / n, e * 2.6);
    return Offset(size.width / 2 + (i - (n - 1) / 2) * spacing, size.height * 0.66);
  }

  @override
  bool get finished => eggs.isNotEmpty && eggs.every((x) => x.hatchAt >= 0) && t - lastHatch > 1.5;

  @override
  void initState() {
    super.initState();
    reset();
  }

  @override
  void reset() {
    final count = counts[level % counts.length];
    final cols = [...shells]..shuffle(_rnd);
    eggs = [
      for (var i = 0; i < count; i++) _Egg(cols[i], level % 3 == 2 ? i % 3 : level % 3 == 1 ? 2 : 0),
    ];
    lastHatch = -1;
  }

  @override
  void tick(double dt) {
    for (final egg in eggs) {
      egg.wobble = math.max(0, egg.wobble - dt * 2);
    }
  }

  @override
  void down(Offset p) {
    for (var i = 0; i < n; i++) {
      final egg = eggs[i];
      if ((p - (eggPos(i) - Offset(0, e))).distance > e * 1.5) continue;
      egg.wobble = 1;
      if (egg.hatchAt >= 0) {
        Audio.twinkle();
      } else if (++egg.cracks >= 4) {
        egg.hatchAt = lastHatch = t;
        Audio.play(eggs.every((x) => x.hatchAt >= 0) ? 'chime' : 'twinkle1', volume: 0.6);
      } else {
        Audio.play('crack', volume: 0.8);
      }
      return;
    }
  }

  Path eggPath(double w, double h) => Path()..addOval(Rect.fromCenter(center: Offset(0, -h / 2), width: w, height: h));

  Path zigzag(double w, double y) {
    final p = Path()..moveTo(-w, y);
    for (var k = 0; k <= 8; k++) {
      p.lineTo(-w / 2 + w * k / 8, y + (k.isEven ? -w * 0.08 : w * 0.08));
    }
    return p
      ..lineTo(w, y)
      ..lineTo(w, -w * 3);
  }

  void paintBaby(Canvas c, _Egg egg, Offset o, double s) {
    switch (egg.baby) {
      case 1:
        _critter(c, 5, o, s);
      case 2:
        _chick(c, o, s * 0.9);
      default:
        _critter(c, 4, o, s * 0.95);
    }
  }

  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, _fill(kBackground));
    stars.paint(c, s, t);
    _moon(c, Offset(s.width * 0.85, s.height * 0.18), u * 0.06);
    c.drawRect(Rect.fromLTRB(0, s.height * 0.72, s.width, s.height), _fill(_ground));
    final nestW = math.min(s.width * 0.9, n * e * 2.6 + e * 1.5);
    final nest = Rect.fromCenter(center: Offset(s.width / 2, s.height * 0.68), width: nestW, height: e * 1.1);
    c.drawOval(nest, _fill(const Color(0xFF4A3220)));
    final w = e * 1.5, h = e * 2;
    for (var i = 0; i < n; i++) {
      final egg = eggs[i];
      final o = eggPos(i);
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(math.sin(t * 22) * 0.18 * egg.wobble);
      if (egg.hatchAt < 0) {
        final shell = eggPath(w, h);
        c.drawPath(shell, _fill(egg.color));
        for (final (dx, dy) in [(-0.2, -0.7), (0.25, -0.45), (-0.05, -0.25)]) {
          c.drawCircle(Offset(dx * w, dy * h), w * 0.07, _fill(Color.lerp(egg.color, _brown, 0.35)!));
        }
        if (egg.cracks > 0) {
          final crack = Path()..moveTo(-w * 0.45, -h * 0.5);
          final pts = egg.cracks * 2 + 1;
          for (var k = 1; k <= pts; k++) {
            crack.lineTo(-w * 0.45 + w * 0.9 * k / 9, -h * 0.5 + (k.isEven ? -h * 0.06 : h * 0.06));
          }
          c.drawPath(crack, _stroke(_ink, math.max(2, w * 0.035)));
        }
        _face(c, Offset(0, -h * 0.42), w * 0.35, asleep: true, ink: Color.lerp(egg.color, _ink, 0.6)!);
      } else {
        final k = math.min(1.0, (t - egg.hatchAt) / 0.8);
        paintBaby(c, egg, Offset(0, -h * (0.45 + 0.35 * k)), e * 0.7);
        // Bottom half of the shell.
        c.save();
        c.clipPath(Path.combine(PathOperation.difference, Path()..addRect(Rect.fromLTRB(-w, -h * 2, w, h)),
            zigzag(w * 0.6, -h * 0.5)));
        c.drawPath(eggPath(w, h), _fill(egg.color));
        c.restore();
        // Top half flies off and fades.
        if (k < 1) {
          c.save();
          c.translate(w * 0.8 * k, -h * 0.5 - h * 0.6 * k);
          c.rotate(k * 1.2);
          c.clipPath(zigzag(w * 0.6, 0));
          c.translate(0, h * 0.5);
          c.drawPath(eggPath(w, h), _fill(egg.color.withValues(alpha: 1 - k)));
          c.restore();
        } else {
          _zzz(c, Offset(e * 0.6, -h * 1.1), e * 0.3, t + i * 0.5);
        }
      }
      c.restore();
    }
    // Front of the nest with a few twigs.
    final front = Rect.fromLTRB(nest.left, nest.center.dy - e * 0.1, nest.right, nest.bottom + e * 0.25);
    c.drawRRect(RRect.fromRectAndRadius(front, Radius.circular(e * 0.5)), _fill(_wood));
    for (var k = 0; k < 7; k++) {
      final x = front.left + front.width * (k + 0.5) / 7;
      c.drawLine(Offset(x - e * 0.3, front.top + e * 0.15), Offset(x + e * 0.3, front.bottom - e * 0.15),
          _stroke(Color.lerp(_wood, _brown, 0.5)!, 3));
    }
  }
}

// ---------------------------------------------------------------------------
// 16. Drive home – pick a vehicle; it drives slower and slower through the
// evening until it rolls into its own garage and goes to sleep
// ---------------------------------------------------------------------------

class DriveGame extends StatefulWidget {
  const DriveGame({super.key});
  @override
  State<DriveGame> createState() => _DriveState();
}

class _DriveState extends _GameState<DriveGame> {
  static final vehicles = [car, bus, fireTruck, tractor, train, digger];
  static const homes = [_coral, _peach, Color(0xFFB8645C), _sage, _butter, _brown];
  static const flipped = <int>{};
  final drawings = [for (final v in vehicles) _coloured(v)];
  final stars = _Stars(60, maxY: 0.55);
  int? chosen;
  double dist = 0, arriveAt = -1, honk = 0;

  int get scene => level % 3; // 0 hills and trees, 1 a little town, 2 fields with sheep
  double get total => size.width * 3;
  double get speed => size.width * 0.35 * (0.05 + 0.95 * (1 - dist / total));
  double get roadY => size.height * 0.8;
  double get vx => size.width * 0.32;
  double get vw => math.min(size.width * 0.3, size.height * 0.4);
  double get vh => vw * kPicH / kPicW;

  @override
  bool get finished => arriveAt >= 0 && t - arriveAt > 2.5;

  @override
  void reset() {
    chosen = null;
    dist = 0;
    arriveAt = -1;
  }

  @override
  void tick(double dt) {
    honk = math.max(0, honk - dt * 2.5);
    if (chosen == null || arriveAt >= 0) return;
    dist += speed * dt;
    if (dist >= total) {
      dist = total;
      arriveAt = t;
      Audio.play('chime', volume: 0.6);
    }
  }

  @override
  void down(Offset p) {
    if (chosen == null) {
      final cells = _grid(size, vehicles.length);
      for (var i = 0; i < cells.length; i++) {
        if (cells[i].contains(p)) {
          chosen = i;
          dist = 0;
          Audio.play('boing', volume: 0.5);
          return;
        }
      }
    } else if (arriveAt < 0) {
      honk = 1;
      Audio.play('boing', volume: 0.35);
    }
  }

  void paintVehicle(Canvas c, int i, Rect r) {
    c.save();
    c.translate(r.left, r.top);
    if (flipped.contains(i)) {
      c.translate(r.width, 0);
      c.scale(-1, 1);
    }
    PagePainter(drawings[i], vehicles[i], outlineWidth: 6, margin: 1, background: false).paint(c, r.size);
    c.restore();
  }

  void paintScenery(Canvas c, Size s, double x, int k) {
    final y = roadY - 4;
    switch (scene) {
      case 1: // little houses with windows going dark one by one
        final w = vw * 0.8, h = vw * 0.6;
        final col = [_brown, Color.lerp(_peach, _ink, 0.4)!, Color.lerp(_sage, _ink, 0.4)!][k % 3];
        c.drawRect(Rect.fromLTWH(x - w / 2, y - h, w, h), _fill(col));
        c.drawPath(
            Path()
              ..moveTo(x - w * 0.6, y - h)
              ..lineTo(x, y - h - w * 0.4)
              ..lineTo(x + w * 0.6, y - h)
              ..close(),
            _fill(const Color(0xFF6A3A2E)));
        final lit = k * 37 % 100 > dist / total * 100;
        for (final dx in [-0.22, 0.22]) {
          final r = Rect.fromCenter(center: Offset(x + dx * w, y - h * 0.55), width: w * 0.2, height: w * 0.2);
          if (lit) _glowAt(c, r.center, w * 0.3, _glow, 0.3);
          c.drawRect(r, _fill(lit ? _glow : const Color(0xFF1E150D)));
        }
      case 2: // fence and sleeping sheep
        for (var f = -1; f <= 1; f++) {
          c.drawRect(Rect.fromLTWH(x + f * vw * 0.3 - 3, y - vw * 0.25, 6, vw * 0.25), _fill(_wood));
        }
        c.drawRect(Rect.fromLTWH(x - vw * 0.35, y - vw * 0.2, vw * 0.7, 5), _fill(_wood));
        if (k.isEven) _sheep(c, Offset(x + vw * 0.15, y - vw * 0.42), vw * 0.08, asleep: true, legs: false);
      default: // trees
        final h = vw * (0.55 + (k % 3) * 0.12);
        c.drawRect(Rect.fromLTWH(x - vw * 0.03, y - h * 0.4, vw * 0.06, h * 0.4), _fill(_wood));
        c.drawCircle(Offset(x, y - h * 0.6), h * 0.3, _fill(const Color(0xFF3E5A2E)));
        c.drawCircle(Offset(x - h * 0.18, y - h * 0.45), h * 0.22, _fill(const Color(0xFF35502A)));
    }
  }

  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, _fill(kBackground));
    final ch = chosen;
    if (ch == null) {
      stars.paint(c, s, t);
      final cells = _grid(s, vehicles.length);
      for (var i = 0; i < cells.length; i++) {
        final r = cells[i].deflate(10);
        final bob = math.sin(t * 2 + i) * 3;
        c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(22)), _fill(kToolbar));
        c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(22)), _stroke(kToolbarItem, 3));
        final w = math.min(r.width * 0.85, r.height * 0.85 * kPicW / kPicH);
        paintVehicle(c, i, Rect.fromCenter(center: r.center + Offset(0, bob), width: w, height: w * kPicH / kPicW));
      }
      return;
    }
    final p = dist / total;
    stars.paint(c, s, t, bright: 0.5 + p);
    _moon(c, Offset(s.width * 0.8, s.height * (0.4 - 0.25 * p)), u * 0.06, glow: 0.12 + 0.2 * p);
    // Far hills move slowly.
    final hills = Path()..moveTo(0, s.height);
    for (var x = 0.0; x <= s.width + 10; x += 10) {
      final wx = x + dist * 0.25;
      hills.lineTo(x, roadY - s.height * 0.12 - math.sin(wx / s.width * 5) * s.height * 0.05 - math.sin(wx / s.width * 13) * s.height * 0.02);
    }
    hills
      ..lineTo(s.width, s.height)
      ..close();
    c.drawPath(hills, _fill(const Color(0xFF1E1A10)));
    // Scenery along the road (none right before home).
    final gap = vw * 1.6;
    final first = (dist / gap).floor();
    for (var k = first - 1; k < first + s.width / gap + 2; k++) {
      final wx = k * gap + gap / 2;
      if (k < 0 || wx > total + vx - vw * 1.8) continue;
      paintScenery(c, s, wx - dist + vw, k);
    }
    // Road.
    c.drawRect(Rect.fromLTRB(0, roadY, s.width, s.height), _fill(const Color(0xFF2E2418)));
    c.drawRect(Rect.fromLTRB(0, roadY + s.height * 0.12, s.width, s.height), _fill(_ground));
    if (ch == 4) {
      for (final y in [roadY + 6, roadY + s.height * 0.08]) {
        c.drawLine(Offset(0, y), Offset(s.width, y), _stroke(_brown.withValues(alpha: 0.7), 4));
      }
      for (var x = -(dist % 40); x < s.width; x += 40) {
        c.drawLine(Offset(x, roadY + 2), Offset(x - 6, roadY + s.height * 0.09), _stroke(_wood, 6));
      }
    } else {
      for (var x = -(dist % 80); x < s.width; x += 80) {
        c.drawLine(Offset(x, roadY + s.height * 0.06), Offset(x + 40, roadY + s.height * 0.06),
            _stroke(_butter.withValues(alpha: 0.35), 4));
      }
    }
    // Home: a garage that arrives just as the vehicle stops.
    final gx = total + vx - dist;
    final door = Rect.fromLTRB(gx - vw * 0.6, roadY - vh * 1.05, gx + vw * 0.6, roadY + 2);
    final wall = Rect.fromLTRB(door.left - vw * 0.25, door.top - vh * 0.8, door.right + vw * 0.25, roadY + 2);
    final home = homes[ch];
    final asleep = arriveAt >= 0;
    if (wall.left < s.width) {
      c.drawRect(wall, _fill(Color.lerp(home, _ink, 0.35)!));
      c.drawPath(
          Path()
            ..moveTo(wall.left - vw * 0.12, wall.top)
            ..lineTo(wall.center.dx, wall.top - vw * 0.45)
            ..lineTo(wall.right + vw * 0.12, wall.top)
            ..close(),
          _fill(const Color(0xFF6A3A2E)));
      c.drawRect(door, _fill(const Color(0xFF140E08)));
      final k = asleep ? math.min(1.0, (t - arriveAt) / 2) : 0.0;
      for (final dx in [-0.3, 0.3]) {
        final r = Rect.fromCenter(center: Offset(wall.center.dx + dx * wall.width, wall.top + vh * 0.4),
            width: vw * 0.22, height: vw * 0.18);
        final l = 1 - k;
        if (l > 0) _glowAt(c, r.center, vw * 0.3, _glow, 0.35 * l);
        c.drawRRect(RRect.fromRectAndRadius(r, const Radius.circular(6)), _fill(Color.lerp(const Color(0xFF1E150D), _glow, l)!));
        if (!asleep) _face(c, r.center + Offset(0, r.height * 0.1), r.height * 0.5, asleep: false);
      }
      _face(c, Offset(wall.center.dx, wall.top + vh * 0.42), vw * 0.2, asleep: asleep, ink: _cream);
    }
    // The vehicle, bobbing a little while it drives.
    final moving = asleep ? 0.0 : speed / (s.width * 0.35);
    final bob = math.sin(t * 14) * 2 * moving - math.sin(honk * math.pi) * vh * 0.12;
    final vr = Rect.fromCenter(center: Offset(vx, roadY - vh * 0.42 + bob), width: vw, height: vh);
    if (!asleep) _glowAt(c, vr.centerRight + Offset(vw * 0.1, vh * 0.15), vw * 0.45, _butter, 0.12 + 0.1 * moving);
    paintVehicle(c, ch, vr);
    if (asleep) {
      // The garage door rolls down, then everyone sleeps.
      final k = math.min(1.0, (t - arriveAt) / 1.4);
      final d = Rect.fromLTRB(door.left, door.top, door.right, door.top + door.height * k);
      c.drawRect(d, _fill(Color.lerp(home, _ink, 0.15)!));
      for (var y = d.top + 14; y < d.bottom; y += 14) {
        c.drawLine(Offset(d.left, y), Offset(d.right, y), _stroke(Color.lerp(home, _ink, 0.4)!, 2));
      }
      if (k >= 1) _zzz(c, wall.topRight + Offset(-vw * 0.1, vh * 0.2), vw * 0.12, t);
    }
  }
}
