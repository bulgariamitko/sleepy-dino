// Ten calm bedtime games. No timers, no losing, no blue – everything is
// slow, warm and sleepy: characters close their eyes and float little "z"s.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'audio.dart';
import 'main.dart' show kBackground, kToolbar, kToolbarItem, kIcon, PagePainter, Drawing, FillAction;
import 'pictures.dart' show LinePicture, kPicW, kPicH, allPictures, car, digger, fireTruck, bus, tractor, train, rocket;
import 'settings.dart';

part 'alphabet.dart';
part 'bedtime.dart';
part 'family.dart';
part 'games_more.dart';
part 'stories.dart';
part 'update.dart';

// ---------------------------------------------------------------------------
// Colours (warm night palette, no blue)
// ---------------------------------------------------------------------------

const _cream = Color(0xFFF3E3C8);
const _butter = Color(0xFFF2D58A);
const _peach = Color(0xFFF4AE88);
const _coral = Color(0xFFE07A72);
const _pink = Color(0xFFF0A8B8);
const _sage = Color(0xFFA9C98A);
const _moss = Color(0xFF6E9A55);
const _brown = Color(0xFFB98563);
const _ink = Color(0xFF3A2A1C);
const _ground = Color(0xFF232B19);
const _glow = Color(0xFFF2C46A);
const _wood = Color(0xFF7A5638);
const _flyColor = Color(0xFFE6F08C);
const _soft = [_sage, _butter, _peach, _coral, _pink, _brown, _cream];

final _rnd = math.Random();

// ---------------------------------------------------------------------------
// Drawing helpers
// ---------------------------------------------------------------------------

Paint _fill(Color c) => Paint()..color = c;
Paint _stroke(Color c, double w) => Paint()
  ..color = c
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

void _glowAt(Canvas c, Offset o, double r, Color col, double alpha) {
  if (alpha <= 0) return;
  c.drawCircle(
    o,
    r,
    Paint()
      ..shader = RadialGradient(colors: [
        col.withValues(alpha: alpha.clamp(0.0, 1.0)),
        col.withValues(alpha: 0),
      ]).createShader(Rect.fromCircle(center: o, radius: r)),
  );
}

Path _starPath(Offset c, double r, {double inner = 0.48}) {
  final p = Path();
  for (var i = 0; i < 10; i++) {
    final a = -math.pi / 2 + i * math.pi / 5;
    final rr = i.isEven ? r : r * inner;
    final o = c + Offset(math.cos(a) * rr, math.sin(a) * rr);
    i == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
  }
  return p..close();
}

/// A cute face. Asleep = closed, curved eyes.
void _face(Canvas c, Offset o, double s, {bool asleep = true, Color ink = _ink}) {
  final p = _stroke(ink, math.max(1.5, s * 0.09));
  final ey = o.dy - s * 0.08;
  for (final x in [o.dx - s * 0.32, o.dx + s * 0.32]) {
    if (asleep) {
      c.drawArc(Rect.fromCenter(center: Offset(x, ey), width: s * 0.3, height: s * 0.24), 0.25,
          math.pi - 0.5, false, p);
    } else {
      c.drawCircle(Offset(x, ey), s * 0.085, _fill(ink));
    }
    c.drawCircle(Offset(x + (x < o.dx ? -s * 0.12 : s * 0.12), o.dy + s * 0.14), s * 0.11,
        _fill(_pink.withValues(alpha: 0.45)));
  }
  c.drawArc(Rect.fromCenter(center: Offset(o.dx, o.dy + s * 0.12), width: s * 0.26, height: s * 0.18),
      0.35, math.pi - 0.7, false, p);
}

void _text(Canvas c, String s, Offset center, double size, Color color) {
  final tp = TextPainter(
    text: TextSpan(text: s, style: TextStyle(fontSize: size, color: color, fontWeight: FontWeight.w900)),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
}

/// Little "z"s floating up from a sleeping character.
void _zzz(Canvas c, Offset o, double s, double t) {
  for (var i = 0; i < 3; i++) {
    final ph = (t * 0.3 + i / 3) % 1.0;
    final pos = o + Offset(ph * s * 1.4 + math.sin(ph * 6) * s * 0.15, -ph * s * 2.4);
    _text(c, 'z', pos, s * (0.55 + ph * 0.6), _cream.withValues(alpha: math.sin(ph * math.pi) * 0.8));
  }
}

void _moon(Canvas c, Offset o, double r, {double glow = 0.22}) {
  _glowAt(c, o, r * 2.2, _cream, glow);
  final p = Path.combine(
    PathOperation.difference,
    Path()..addOval(Rect.fromCircle(center: o, radius: r)),
    Path()..addOval(Rect.fromCircle(center: o + Offset(r * 0.55, -r * 0.3), radius: r * 0.85)),
  );
  c.drawPath(p, _fill(_cream));
  final ink = _stroke(_ink, r * 0.09);
  c.drawArc(Rect.fromCenter(center: o + Offset(-r * 0.5, -r * 0.05), width: r * 0.32, height: r * 0.24), 0.25,
      math.pi - 0.5, false, ink);
  c.drawArc(Rect.fromCenter(center: o + Offset(-r * 0.4, r * 0.38), width: r * 0.3, height: r * 0.2), 0.35,
      math.pi - 0.7, false, ink);
}

void _cloud(Canvas c, Offset o, double w, Color col) {
  final p = _fill(col);
  c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: o + Offset(0, w * 0.1), width: w, height: w * 0.45),
          Radius.circular(w * 0.22)),
      p);
  c.drawCircle(o + Offset(-w * 0.2, -w * 0.1), w * 0.25, p);
  c.drawCircle(o + Offset(w * 0.12, -w * 0.15), w * 0.3, p);
}

void _sheep(Canvas c, Offset o, double u, {bool asleep = false, bool legs = true, Color woolColor = _cream}) {
  const face = Color(0xFF6B4A36);
  if (legs) {
    for (final x in [-0.55, -0.2, 0.2, 0.55]) {
      c.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(o.dx + x * u - u * 0.09, o.dy + u * 0.2, u * 0.18, u * 0.85),
              Radius.circular(u * 0.09)),
          _fill(face));
    }
  }
  final wool = _fill(woolColor);
  for (final d in const [
    Offset(-0.6, 0.05),
    Offset(-0.25, -0.3),
    Offset(0.2, -0.32),
    Offset(0.6, 0),
    Offset(0.3, 0.25),
    Offset(-0.3, 0.25),
  ]) {
    c.drawCircle(o + d * u, u * 0.5, wool);
  }
  final head = o + Offset(u * 0.95, -u * 0.2);
  c.drawOval(Rect.fromCenter(center: head + Offset(-u * 0.35, -u * 0.25), width: u * 0.42, height: u * 0.22),
      _fill(face));
  c.drawOval(Rect.fromCenter(center: head, width: u * 0.75, height: u * 0.85), _fill(face));
  c.drawCircle(head + Offset(-u * 0.05, -u * 0.38), u * 0.2, wool);
  _face(c, head + Offset(0, u * 0.08), u * 0.55, asleep: asleep, ink: _cream);
}

const _dinoHead = Offset(1.2, -0.95);

void _dino(Canvas c, Offset o, double s, Color col, {bool asleep = false}) {
  final dark = Color.lerp(col, Colors.black, 0.3)!;
  c.drawPath(
      Path()
        ..moveTo(o.dx - s * 0.8, o.dy - s * 0.35)
        ..quadraticBezierTo(o.dx - s * 1.6, o.dy - s * 0.1, o.dx - s * 2.0, o.dy + s * 0.4)
        ..lineTo(o.dx - s * 0.6, o.dy + s * 0.5)
        ..close(),
      _fill(col));
  for (final x in [-0.55, -0.1, 0.35]) {
    c.drawPath(
        Path()
          ..moveTo(o.dx + (x - 0.22) * s, o.dy - s * 0.55)
          ..lineTo(o.dx + x * s, o.dy - s * 1.0)
          ..lineTo(o.dx + (x + 0.22) * s, o.dy - s * 0.55)
          ..close(),
        _fill(dark));
  }
  for (final x in [-0.5, 0.4]) {
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(o.dx + x * s - s * 0.18, o.dy + s * 0.3, s * 0.36, s * 0.6),
            Radius.circular(s * 0.15)),
        _fill(dark));
  }
  c.drawPath(
      Path()
        ..moveTo(o.dx + s * 0.3, o.dy - s * 0.5)
        ..lineTo(o.dx + s * 1.0, o.dy - s * 1.2)
        ..lineTo(o.dx + s * 1.4, o.dy - s * 0.8)
        ..lineTo(o.dx + s * 0.9, o.dy - s * 0.1)
        ..close(),
      _fill(col));
  c.drawOval(Rect.fromCenter(center: o, width: s * 2.2, height: s * 1.5), _fill(col));
  c.drawOval(Rect.fromCenter(center: o + Offset(s * 0.15, s * 0.25), width: s * 1.3, height: s * 0.8),
      _fill(Color.lerp(col, _cream, 0.4)!));
  final h = o + _dinoHead * s;
  c.drawOval(Rect.fromCenter(center: h, width: s * 1.5, height: s * 1.15), _fill(col));
  _face(c, h, s * 0.7, asleep: asleep);
}

void _fish(Canvas c, Offset o, double s, Color col, {bool right = true, double wag = 0, bool asleep = false}) {
  c.save();
  c.translate(o.dx, o.dy);
  if (!right) c.scale(-1, 1);
  final dark = Color.lerp(col, Colors.black, 0.25)!;
  c.drawPath(
      Path()
        ..moveTo(-s * 0.8, 0)
        ..lineTo(-s * 1.6, -s * 0.6 + wag * s)
        ..lineTo(-s * 1.6, s * 0.6 + wag * s)
        ..close(),
      _fill(dark));
  c.drawPath(
      Path()
        ..moveTo(-s * 0.3, -s * 0.55)
        ..quadraticBezierTo(0, -s * 1.1, s * 0.35, -s * 0.55)
        ..close(),
      _fill(dark));
  c.drawOval(Rect.fromCenter(center: Offset.zero, width: s * 2.1, height: s * 1.35), _fill(col));
  final eye = Offset(s * 0.45, -s * 0.15);
  if (asleep) {
    c.drawArc(Rect.fromCenter(center: eye, width: s * 0.32, height: s * 0.24), 0.25, math.pi - 0.5, false,
        _stroke(_ink, s * 0.1));
  } else {
    c.drawCircle(eye, s * 0.1, _fill(_ink));
  }
  c.drawCircle(eye + Offset(-s * 0.05, s * 0.3), s * 0.12, _fill(_pink.withValues(alpha: 0.5)));
  c.restore();
}

void _bubble(Canvas c, Offset o, double r, Color col) {
  c.drawCircle(o, r, _fill(col.withValues(alpha: 0.18)));
  c.drawCircle(o, r, _stroke(col.withValues(alpha: 0.85), math.max(2.5, r * 0.06)));
  c.drawArc(Rect.fromCircle(center: o, radius: r * 0.72), math.pi * 1.1, math.pi * 0.4, false,
      _stroke(_cream.withValues(alpha: 0.6), math.max(2, r * 0.07)));
  _face(c, o + Offset(0, r * 0.1), r * 0.6, ink: col);
}

void _jar(Canvas c, Rect r, double light, {Color col = _flyColor}) {
  _glowAt(c, r.center, r.width * 1.3, col, 0.45 * light);
  final body = RRect.fromRectAndRadius(r, Radius.circular(r.width * 0.2));
  c.drawRRect(body, _fill(_cream.withValues(alpha: 0.06 + 0.1 * light)));
  c.drawRRect(body, _stroke(_cream.withValues(alpha: 0.5), math.max(3, r.width * 0.03)));
  c.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(r.center.dx, r.top), width: r.width * 0.85, height: r.height * 0.12),
          Radius.circular(r.width * 0.05)),
      _fill(_wood));
}

void _firefly(Canvas c, Offset o, double r, double pulse, {Color col = _flyColor}) {
  _glowAt(c, o, r * 4.5, col, 0.55 * pulse);
  c.drawCircle(o, r, _fill(Color.lerp(col, _cream, 0.5)!));
}

Path _shapePath(int k, Offset c, double s) {
  switch (k) {
    case 0:
      return Path()..addOval(Rect.fromCircle(center: c, radius: s));
    case 1:
      return Path()
        ..addRRect(RRect.fromRectAndRadius(
            Rect.fromCenter(center: c, width: s * 1.8, height: s * 1.8), Radius.circular(s * 0.25)));
    case 2:
      return Path()
        ..moveTo(c.dx, c.dy - s * 1.15)
        ..lineTo(c.dx + s * 1.2, c.dy + s * 0.85)
        ..lineTo(c.dx - s * 1.2, c.dy + s * 0.85)
        ..close();
    case 4: // heart
      return Path()
        ..moveTo(c.dx, c.dy + s * 1.0)
        ..cubicTo(c.dx - s * 1.5, c.dy + s * 0.1, c.dx - s * 1.1, c.dy - s * 1.25, c.dx, c.dy - s * 0.55)
        ..cubicTo(c.dx + s * 1.1, c.dy - s * 1.25, c.dx + s * 1.5, c.dy + s * 0.1, c.dx, c.dy + s * 1.0)
        ..close();
    case 5: // hexagon
      return Path()
        ..addPolygon([
          for (var i = 0; i < 6; i++) c + Offset(math.cos(i * math.pi / 3), math.sin(i * math.pi / 3)) * s * 1.1,
        ], true);
    default:
      return _starPath(c, s * 1.25, inner: 0.5);
  }
}

Offset _shapeFace(int k, Offset c, double s) =>
    c + Offset(0, k == 2 ? s * 0.3 : (k == 3 ? s * 0.1 : 0));

/// Six sleepy friends used by Peekaboo and Memory.
void _critter(Canvas c, int kind, Offset o, double s) {
  switch (kind) {
    case 0: // moon
      _moon(c, o, s, glow: 0.15);
    case 1: // star
      c.drawPath(_starPath(o, s * 1.2), _fill(_butter));
      _face(c, o + Offset(0, s * 0.12), s * 0.55);
    case 2: // sheep
      final wool = _fill(_cream);
      for (var i = 0; i < 8; i++) {
        final a = i * math.pi / 4;
        c.drawCircle(o + Offset(math.cos(a), math.sin(a)) * s * 0.65, s * 0.38, wool);
      }
      c.drawOval(Rect.fromCenter(center: o, width: s * 1.0, height: s * 1.15), _fill(const Color(0xFF6B4A36)));
      _face(c, o + Offset(0, s * 0.1), s * 0.7, ink: _cream);
    case 3: // bear
      for (final x in [-0.7, 0.7]) {
        c.drawCircle(o + Offset(x * s, -s * 0.7), s * 0.36, _fill(_brown));
        c.drawCircle(o + Offset(x * s, -s * 0.7), s * 0.18, _fill(_pink.withValues(alpha: 0.6)));
      }
      c.drawCircle(o, s, _fill(_brown));
      c.drawOval(Rect.fromCenter(center: o + Offset(0, s * 0.35), width: s * 0.8, height: s * 0.55),
          _fill(_cream.withValues(alpha: 0.8)));
      c.drawCircle(o + Offset(0, s * 0.25), s * 0.1, _fill(_ink));
      _face(c, o + Offset(0, -s * 0.05), s * 0.9);
    case 4: // dino
      for (final x in [-0.45, 0.0, 0.45]) {
        c.drawPath(
            Path()
              ..moveTo(o.dx + (x - 0.2) * s, o.dy - s * 0.75)
              ..lineTo(o.dx + x * s, o.dy - s * 1.2)
              ..lineTo(o.dx + (x + 0.2) * s, o.dy - s * 0.75)
              ..close(),
            _fill(_moss));
      }
      c.drawOval(Rect.fromCenter(center: o, width: s * 2.0, height: s * 1.7), _fill(_sage));
      _face(c, o + Offset(0, s * 0.05), s * 0.9);
    default: // owl
      const owl = Color(0xFF8A6448);
      for (final x in [-0.55, 0.55]) {
        c.drawPath(
            Path()
              ..moveTo(o.dx + x * s - s * 0.25, o.dy - s * 0.7)
              ..lineTo(o.dx + x * s * 1.3, o.dy - s * 1.25)
              ..lineTo(o.dx + x * s + s * 0.25, o.dy - s * 0.7)
              ..close(),
            _fill(owl));
      }
      c.drawOval(Rect.fromCenter(center: o, width: s * 1.8, height: s * 2.1), _fill(owl));
      for (final x in [-0.38, 0.38]) {
        c.drawCircle(o + Offset(x * s, -s * 0.2), s * 0.34, _fill(_cream));
      }
      c.drawPath(
          Path()
            ..moveTo(o.dx - s * 0.12, o.dy + s * 0.05)
            ..lineTo(o.dx + s * 0.12, o.dy + s * 0.05)
            ..lineTo(o.dx, o.dy + s * 0.3)
            ..close(),
          _fill(_peach));
      final ink = _stroke(_ink, s * 0.08);
      for (final x in [-0.38, 0.38]) {
        c.drawArc(Rect.fromCenter(center: o + Offset(x * s, -s * 0.2), width: s * 0.36, height: s * 0.26), 0.25,
            math.pi - 0.5, false, ink);
      }
  }
}

class _Stars {
  _Stars(int n, {double maxY = 0.6})
      : pts = List.generate(n, (_) => Offset(_rnd.nextDouble(), _rnd.nextDouble() * maxY)),
        ph = List.generate(n, (_) => _rnd.nextDouble() * 6.28);
  final List<Offset> pts;
  final List<double> ph;

  void paint(Canvas c, Size s, double t, {double bright = 1}) {
    for (var i = 0; i < pts.length; i++) {
      final a = ((0.3 + 0.3 * math.sin(t * 1.2 + ph[i])) * bright).clamp(0.0, 1.0);
      c.drawCircle(Offset(pts[i].dx * s.width, pts[i].dy * s.height), 1.2 + (i % 3) * 0.8,
          _fill(_cream.withValues(alpha: a)));
    }
  }
}

// ---------------------------------------------------------------------------
// Shared game frame
// ---------------------------------------------------------------------------

class FnPainter extends CustomPainter {
  FnPainter(this.fn);
  final void Function(Canvas, Size) fn;
  @override
  void paint(Canvas canvas, Size size) => fn(canvas, size);
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class RoundButton extends StatelessWidget {
  const RoundButton({super.key, required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: kToolbar.withValues(alpha: 0.85),
          shape: BoxShape.circle,
          border: Border.all(color: kToolbarItem, width: 3),
        ),
        child: Icon(icon, color: kIcon, size: 36),
      ),
    );
  }
}

/// The big "again" / "next" buttons shown when a round is finished.
class _BigButton extends StatelessWidget {
  const _BigButton({super.key, required this.icon, required this.onTap, this.glow = false});
  final IconData icon;
  final VoidCallback onTap;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 96,
        height: 96,
        decoration: BoxDecoration(
          color: glow ? const Color(0xFF4A3A1E) : kToolbar,
          shape: BoxShape.circle,
          border: Border.all(color: glow ? _butter : kToolbarItem, width: 4),
          boxShadow: glow ? [BoxShadow(color: _butter.withValues(alpha: 0.35), blurRadius: 24)] : null,
        ),
        child: Icon(icon, color: glow ? _butter : kIcon, size: 56),
      ),
    );
  }
}

/// Base for all games: a ticker, a full-screen canvas, pointer events,
/// a home button and a "start again" button.
abstract class _GameState<T extends StatefulWidget> extends State<T> with SingleTickerProviderStateMixin<T> {
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double t = 0;
  Size size = Size.zero;
  int? _pointer;

  double get u => math.min(size.width, size.height);

  /// Goes up each time "next" is pressed; every game uses it to play a
  /// slightly different round (more items, new colours, a new shape...).
  int level = 0;

  /// True when the round is complete; then "again" and "next" appear.
  bool get finished => false;
  double _doneFor = 0;

  void restart({bool next = false}) {
    setState(() {
      if (next) level++;
      _doneFor = 0;
      reset();
      if (size != Size.zero) layout(size);
    });
  }

  void layout(Size s) {}
  void tick(double dt) {}
  void reset();
  void down(Offset p) {}
  void move(Offset p) {}
  void up(Offset p) {}
  void paint(Canvas c, Size s);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      final dt = ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 0.05);
      _last = elapsed;
      t += dt;
      if (size != Size.zero) tick(dt);
      _doneFor = finished ? _doneFor + dt : 0;
      setState(() {});
    })
      ..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(
          child: LayoutBuilder(builder: (context, cons) {
            final s = cons.biggest;
            if (s != size) {
              size = s;
              layout(s);
            }
            return Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (e) {
                _pointer ??= e.pointer;
                down(e.localPosition);
              },
              onPointerMove: (e) {
                if (e.pointer == _pointer) move(e.localPosition);
              },
              onPointerUp: (e) {
                if (e.pointer != _pointer) return;
                _pointer = null;
                up(e.localPosition);
              },
              onPointerCancel: (e) {
                if (e.pointer != _pointer) return;
                _pointer = null;
                up(e.localPosition);
              },
              child: CustomPaint(size: s, painter: FnPainter(paint)),
            );
          }),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(children: [
                RoundButton(icon: Icons.home_rounded, onTap: () => Navigator.of(context).pop()),
                const Spacer(),
                RoundButton(icon: Icons.refresh_rounded, onTap: restart),
              ]),
            ),
          ),
        ),
        if (_doneFor > 1.6)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Opacity(
                  opacity: ((_doneFor - 1.6) * 2).clamp(0.0, 1.0),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    _BigButton(key: const Key('game-again'), icon: Icons.replay_rounded, onTap: restart),
                    const SizedBox(width: 36),
                    _BigButton(
                      key: const Key('game-next'),
                      icon: Icons.arrow_forward_rounded,
                      glow: true,
                      onTap: () {
                        Audio.play('twinkle2', volume: 0.5);
                        restart(next: true);
                      },
                    ),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

// ---------------------------------------------------------------------------
// 1. Goodnight house – tap the windows to switch the lights off
// ---------------------------------------------------------------------------

class LightsGame extends StatefulWidget {
  const LightsGame({super.key});
  @override
  State<LightsGame> createState() => _LightsState();
}

class _LightsState extends _GameState<LightsGame> {
  static const grids = [(3, 2), (3, 3), (2, 2), (4, 3), (4, 2)];
  static const walls = [Color(0xFF5A3E2A), Color(0xFF4E3A2C), Color(0xFF5E4430), Color(0xFF503826)];
  static const roofs = [Color(0xFF7A4234), Color(0xFF6B4A2A), Color(0xFF7A3A3A), Color(0xFF5E4A2E)];
  var on = List.filled(6, true);
  var light = List.filled(6, 1.0);
  final stars = _Stars(45, maxY: 0.55);
  Rect body = Rect.zero;
  List<Rect> windows = [];

  (int, int) get grid => grids[level % grids.length];

  @override
  bool get finished => on.every((o) => !o) && light.every((l) => l < 0.05);

  @override
  void layout(Size s) {
    final (cols, rows) = grid;
    final hr = 0.4 + 0.11 * rows;
    final w = math.min(s.width * 0.7, s.height * 0.62 / (hr + 0.33));
    final h = w * hr;
    body = Rect.fromLTWH((s.width - w) / 2, s.height * 0.9 - h, w, h);
    windows = [
      for (var r = 0; r < rows; r++)
        for (var col = 0; col < cols; col++)
          Rect.fromCenter(
              center: Offset(body.left + w * (0.1 + 0.8 / cols * (col + 0.5)), body.top + h * (0.1 + 0.84 / rows * (r + 0.5))),
              width: w * 0.54 / cols,
              height: h * 0.6 / rows),
    ];
    if (on.length != windows.length) {
      on = List.filled(windows.length, true);
      light = List.filled(windows.length, 1.0);
    }
  }

  @override
  void reset() {
    on = List.filled(windows.length, true);
    light = List.filled(windows.length, 1.0);
  }

  @override
  void tick(double dt) {
    for (var i = 0; i < on.length; i++) {
      light[i] += ((on[i] ? 1 : 0) - light[i]) * math.min(1, dt * 4);
    }
  }

  @override
  void down(Offset p) {
    for (var i = 0; i < windows.length; i++) {
      if (windows[i].inflate(14).contains(p)) {
        on[i] = !on[i];
        Audio.play(on[i] ? 'tap' : 'twinkle1', volume: 0.5);
        if (on.every((o) => !o)) Audio.play('chime');
        return;
      }
    }
  }

  @override
  void paint(Canvas c, Size s) {
    final n = light.length;
    final dark = 1 - light.reduce((a, b) => a + b) / n;
    c.drawRect(Offset.zero & s, _fill(kBackground));
    stars.paint(c, s, t, bright: 0.4 + 1.2 * dark);
    _moon(c, Offset(s.width * 0.82, s.height * 0.2), u * 0.08, glow: 0.12 + 0.3 * dark);
    c.drawRect(Rect.fromLTRB(0, body.bottom, s.width, s.height), _fill(_ground));
    final w = body.width;
    c.drawRect(Rect.fromLTWH(body.left + w * 0.68, body.top - w * 0.26, w * 0.09, w * 0.22), _fill(_wood));
    c.drawPath(
        Path()
          ..moveTo(body.left - w * 0.06, body.top + 2)
          ..lineTo(body.center.dx, body.top - w * 0.33)
          ..lineTo(body.right + w * 0.06, body.top + 2)
          ..close(),
        _fill(roofs[level % roofs.length]));
    c.drawRect(body, _fill(walls[level % walls.length]));
    for (var i = 0; i < windows.length; i++) {
      final r = windows[i];
      final l = light[i];
      _glowAt(c, r.center, r.width * 1.3, _glow, 0.35 * l);
      final rr = RRect.fromRectAndRadius(r, const Radius.circular(8));
      c.drawRRect(rr, _fill(Color.lerp(const Color(0xFF1E150D), _glow, l)!));
      final head = r.center + Offset(0, r.height * 0.15);
      final sz = math.min(r.width, r.height * 0.9);
      if ((level + i) % 4 == 3) {
        _critter(c, (level + i) % 6, head, sz * 0.24);
      } else {
        c.drawCircle(head, sz * 0.28, _fill(Color.lerp(const Color(0xFF6A4A36), _peach, l)!));
        _face(c, head, sz * 0.32, asleep: !on[i]);
      }
      c.drawRRect(rr, _stroke(const Color(0xFF3A2618), 5));
      if (!on[i]) _zzz(c, r.topRight + const Offset(-6, 10), sz * 0.3, t + i * 0.37);
    }
  }
}

// ---------------------------------------------------------------------------
// 2. Count the sheep – tap and a sheep jumps over the fence
// ---------------------------------------------------------------------------

class SheepGame extends StatefulWidget {
  const SheepGame({super.key});
  @override
  State<SheepGame> createState() => _SheepState();
}

class _SheepState extends _GameState<SheepGame> {
  static const targets = [10, 5, 8, 10, 6];
  static const wools = [_cream, Color(0xFFEBC9A6), Color(0xFFF2C6C8), Color(0xFFE6D7A2), Color(0xFFD9C2A8)];
  int count = 0;
  double? jump;
  final stars = _Stars(35, maxY: 0.5);

  int get target => targets[level % targets.length];
  Color get wool => wools[level % wools.length];

  @override
  bool get finished => count >= target;

  double get su => u * 0.075;
  double get groundY => size.height * 0.72;
  Offset get startPos => Offset(size.width * 0.17, groundY - su * 1.05);
  Offset get endPos => Offset(size.width * 0.72, groundY - su * 1.05);
  Offset sleepSpot(int i) =>
      Offset(size.width * (0.5 + (i % 5) * 0.1), size.height * (0.82 + (i ~/ 5) * 0.1));

  @override
  void reset() {
    count = 0;
    jump = null;
  }

  @override
  void tick(double dt) {
    if (jump == null) return;
    jump = jump! + dt / 2.0;
    if (jump! >= 1) {
      jump = null;
      count++;
      Audio.play(count == target ? 'chime' : 'twinkle2', volume: 0.5);
    }
  }

  @override
  void down(Offset p) {
    if (jump == null && count < target) {
      jump = 0;
      Audio.play('boing', volume: 0.5);
    }
  }

  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, _fill(kBackground));
    stars.paint(c, s, t, bright: 0.6 + count / target);
    _moon(c, Offset(s.width * 0.85, s.height * 0.3), su * 1.1, glow: 0.15 + count / target * 0.25);
    // Counter: a big number and one dot per sheep.
    _text(c, '$count', Offset(s.width / 2, s.height * 0.15), su * 1.6, _cream.withValues(alpha: 0.9));
    for (var i = 0; i < target; i++) {
      final o = Offset(s.width / 2 + (i - (target - 1) / 2) * su * 0.6, s.height * 0.15 + su * 1.3);
      c.drawCircle(o, su * 0.18, i < count ? _fill(_butter) : _stroke(_cream.withValues(alpha: 0.3), 2));
    }
    c.drawRect(Rect.fromLTRB(0, groundY, s.width, s.height), _fill(_ground));
    // Fence.
    final fx = s.width * 0.45;
    for (final x in [fx - su * 0.8, fx + su * 0.8]) {
      c.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x - su * 0.15, groundY - su * 2.4, su * 0.3, su * 2.5),
              Radius.circular(su * 0.1)),
          _fill(_wood));
    }
    for (final y in [0.9, 1.8]) {
      c.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(fx - su * 1.2, groundY - su * y - su * 0.13, su * 2.4, su * 0.26),
              Radius.circular(su * 0.1)),
          _fill(_wood));
    }
    for (var i = 0; i < count; i++) {
      _sheep(c, sleepSpot(i), su * 0.45, asleep: true, legs: false, woolColor: wool);
      _zzz(c, sleepSpot(i) + Offset(su * 0.5, -su * 0.4), su * 0.3, t + i * 0.43);
    }
    final j = jump;
    if (j != null) {
      if (j < 0.7) {
        final q = j / 0.7;
        final pos = Offset(startPos.dx + (endPos.dx - startPos.dx) * q,
            startPos.dy - math.sin(math.pi * q) * s.height * 0.3);
        _sheep(c, pos, su, woolColor: wool);
      } else {
        final q = (j - 0.7) / 0.3;
        _sheep(c, Offset.lerp(endPos, sleepSpot(count), q)!, su * (1 - 0.55 * q),
            asleep: q > 0.5, legs: q < 0.5, woolColor: wool);
      }
    } else if (count < target) {
      _sheep(c, startPos, su, woolColor: wool);
    }
  }
}

// ---------------------------------------------------------------------------
// 3. Bubbles – slow sleepy bubbles to pop
// ---------------------------------------------------------------------------

class _Bubble {
  _Bubble(this.x, this.y, this.r, this.speed, this.phase, this.color);
  double x, y;
  final double r, speed, phase;
  final Color color;
}

class _Spark {
  _Spark(this.pos, this.vel, this.color);
  Offset pos;
  final Offset vel;
  final Color color;
  double age = 0;
}

class BubblesGame extends StatefulWidget {
  const BubblesGame({super.key});
  @override
  State<BubblesGame> createState() => _BubblesState();
}

class _BubblesState extends _GameState<BubblesGame> {
  final bubbles = <_Bubble>[];
  final sparks = <_Spark>[];
  final stars = _Stars(30);
  double spawnIn = 0;
  int popped = 0;

  // Variants: normal, many small warm bubbles, a few big slow ones.
  int get variant => level % 3;
  int get goal => const [12, 16, 10][variant];
  double get minR => const [0.07, 0.05, 0.11][variant];
  double get maxR => const [0.13, 0.08, 0.16][variant];
  int get maxBubbles => const [7, 9, 5][variant];
  List<Color> get colors => variant == 1 ? const [_butter, _peach, _coral, _cream] : _soft;

  @override
  bool get finished => popped >= goal;

  Offset posOf(_Bubble b) => Offset(b.x + math.sin(t * 0.9 + b.phase) * b.r * 0.4, b.y);

  _Bubble make(double x, double y) {
    final r = u * (minR + _rnd.nextDouble() * (maxR - minR));
    final slow = variant == 2 ? 0.7 : 1.0;
    return _Bubble(x.clamp(r, math.max(r, size.width - r)), y, r, u * (0.06 + _rnd.nextDouble() * 0.05) * slow,
        _rnd.nextDouble() * 6, colors[_rnd.nextInt(colors.length)]);
  }

  @override
  void reset() {
    bubbles.clear();
    sparks.clear();
    popped = 0;
  }

  @override
  void layout(Size s) {
    if (bubbles.isNotEmpty) return;
    for (var i = 0; i < 4; i++) {
      bubbles.add(make(s.width * (0.15 + i * 0.23), s.height * (0.35 + _rnd.nextDouble() * 0.5)));
    }
  }

  @override
  void tick(double dt) {
    spawnIn -= dt;
    if (spawnIn <= 0 && bubbles.length < maxBubbles && popped + bubbles.length < goal + 3 && !finished) {
      bubbles.add(make(_rnd.nextDouble() * size.width, size.height + u * maxR));
      spawnIn = 0.9 + _rnd.nextDouble() * 0.9;
    }
    for (final b in bubbles) {
      b.y -= b.speed * dt;
    }
    bubbles.removeWhere((b) => b.y < -b.r);
    for (final sp in sparks) {
      sp.age += dt;
      sp.pos += sp.vel * dt;
    }
    sparks.removeWhere((sp) => sp.age > 0.8);
  }

  @override
  void down(Offset p) {
    for (final b in bubbles.reversed) {
      final o = posOf(b);
      if ((p - o).distance < b.r * 1.15) {
        bubbles.remove(b);
        popped++;
        Audio.play(popped == goal ? 'chime' : 'pop');
        for (var i = 0; i < 10; i++) {
          final a = i * math.pi / 5;
          sparks.add(_Spark(o + Offset(math.cos(a), math.sin(a)) * b.r * 0.6,
              Offset(math.cos(a), math.sin(a)) * u * 0.15, b.color));
        }
        return;
      }
    }
  }

  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, _fill(kBackground));
    final k = math.min(1.0, popped / goal);
    stars.paint(c, s, t, bright: 1 + k);
    final mo = Offset(s.width * 0.5, s.height * 0.12);
    _moon(c, mo, u * (0.05 + 0.02 * k), glow: 0.15 + 0.35 * k);
    if (finished) _zzz(c, mo + Offset(u * 0.06, -u * 0.02), u * 0.04, t);
    // Progress: one little dot per bubble to pop.
    for (var i = 0; i < goal; i++) {
      final o = Offset(s.width / 2 + (i - (goal - 1) / 2) * u * 0.035, s.height * 0.12 + u * 0.1);
      c.drawCircle(o, u * 0.009, i < popped ? _fill(_butter) : _stroke(_cream.withValues(alpha: 0.3), 1.5));
    }
    for (final b in bubbles) {
      _bubble(c, posOf(b), b.r, b.color);
    }
    for (final sp in sparks) {
      final k = 1 - sp.age / 0.8;
      c.drawCircle(sp.pos, u * 0.012 * k + 1, _fill(sp.color.withValues(alpha: k)));
    }
  }
}

// ---------------------------------------------------------------------------
// 4. Star sky – tap or drag to put sleepy stars in the sky
// ---------------------------------------------------------------------------

class _PlacedStar {
  _PlacedStar(this.pos, this.born, this.r, this.color, this.phase);
  final Offset pos;
  final double born, r, phase;
  final Color color;
}

class StarSkyGame extends StatefulWidget {
  const StarSkyGame({super.key});
  @override
  State<StarSkyGame> createState() => _StarSkyState();
}

class _StarSkyState extends _GameState<StarSkyGame> {
  /// Dot-to-dot pictures for the later rounds (points in a unit square,
  /// joined in order and closed).
  static const shapes = <List<Offset>>[
    [Offset(0.5, 0.05), Offset(0.79, 0.9), Offset(0.03, 0.37), Offset(0.97, 0.37), Offset(0.21, 0.9)],
    [Offset(0.2, 0.92), Offset(0.2, 0.45), Offset(0.5, 0.1), Offset(0.8, 0.45), Offset(0.8, 0.92)],
    [Offset(0.05, 0.75), Offset(0.3, 0.55), Offset(0.55, 0.55), Offset(0.68, 0.22), Offset(0.88, 0.15),
      Offset(0.92, 0.3), Offset(0.76, 0.36), Offset(0.72, 0.72), Offset(0.62, 0.92), Offset(0.32, 0.92)],
    [Offset(0.5, 0.9), Offset(0.12, 0.52), Offset(0.18, 0.2), Offset(0.36, 0.12), Offset(0.5, 0.3),
      Offset(0.64, 0.12), Offset(0.82, 0.2), Offset(0.88, 0.52)],
    [Offset(0.58, 0.06), Offset(0.3, 0.18), Offset(0.16, 0.5), Offset(0.3, 0.82), Offset(0.6, 0.94),
      Offset(0.46, 0.72), Offset(0.4, 0.5), Offset(0.46, 0.28)],
    [Offset(0.06, 0.5), Offset(0.3, 0.28), Offset(0.6, 0.24), Offset(0.78, 0.4), Offset(0.95, 0.24),
      Offset(0.95, 0.76), Offset(0.78, 0.6), Offset(0.6, 0.76), Offset(0.3, 0.72)],
  ];

  final placed = <_PlacedStar>[];
  final stars = _Stars(30);
  Offset? last;
  int added = 0;
  var lit = <bool>[];
  double litAt = 0;

  /// Round 0 is free play; later rounds are dot-to-dot constellations.
  List<Offset>? get shape => level == 0 ? null : shapes[(level - 1) % shapes.length];

  Rect get box {
    final side = math.min(size.width * 0.7, size.height * 0.62);
    return Rect.fromCenter(center: Offset(size.width / 2, size.height * 0.48), width: side, height: side);
  }

  Offset dot(int i) => box.topLeft + Offset(shape![i].dx * box.width, shape![i].dy * box.height);

  @override
  bool get finished => shape == null ? added >= 25 : lit.isNotEmpty && lit.every((l) => l);

  void add(Offset p) {
    const colors = [_butter, _cream, _peach, _pink, _sage];
    placed.add(_PlacedStar(p, t, u * (0.035 + _rnd.nextDouble() * 0.035), colors[_rnd.nextInt(colors.length)],
        _rnd.nextDouble() * 6));
    if (placed.length > 90) placed.removeAt(0);
    added++;
    if (shape == null && added == 25) Audio.play('chime', volume: 0.6);
    Audio.twinkle();
    last = p;
  }

  @override
  void reset() {
    placed.clear();
    added = 0;
    lit = List.filled(shape?.length ?? 0, false);
  }

  @override
  void down(Offset p) {
    final sh = shape;
    if (sh != null) {
      for (var i = 0; i < sh.length; i++) {
        if (!lit[i] && (dot(i) - p).distance < math.max(40, u * 0.07)) {
          lit[i] = true;
          if (lit.every((l) => l)) {
            litAt = t;
            Audio.play('chime', volume: 0.6);
          } else {
            Audio.play('twinkle${i % 3 + 1}', volume: 0.6);
          }
          last = p;
          return;
        }
      }
    }
    add(p);
  }

  @override
  void move(Offset p) {
    if (last == null || (p - last!).distance > u * 0.08) add(p);
  }

  @override
  void up(Offset p) => last = null;

  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, _fill(kBackground));
    stars.paint(c, s, t);
    _moon(c, Offset(s.width * 0.88, s.height * 0.2), u * 0.06);
    c.drawPath(
        Path()
          ..moveTo(0, s.height * 0.88)
          ..quadraticBezierTo(s.width * 0.25, s.height * 0.78, s.width * 0.5, s.height * 0.87)
          ..quadraticBezierTo(s.width * 0.75, s.height * 0.95, s.width, s.height * 0.84)
          ..lineTo(s.width, s.height)
          ..lineTo(0, s.height)
          ..close(),
        _fill(_ground));
    final sh = shape;
    if (sh != null && lit.length == sh.length) {
      final done = lit.every((l) => l);
      final k = done ? math.min(1.0, (t - litAt) * 0.8) : 0.0;
      if (done) {
        final path = Path()..addPolygon([for (var i = 0; i < sh.length; i++) dot(i)], true);
        c.drawPath(path, _fill(_butter.withValues(alpha: 0.12 * k)));
        _face(c, box.center + Offset(0, box.height * 0.08), box.width * 0.16 * k + 1);
        _zzz(c, box.topRight, u * 0.04, t);
      }
      for (var i = 0; i < sh.length; i++) {
        final j = (i + 1) % sh.length;
        if (lit[i] && lit[j]) c.drawLine(dot(i), dot(j), _stroke(_butter.withValues(alpha: 0.55 + 0.3 * k), 4));
      }
      for (var i = 0; i < sh.length; i++) {
        final o = dot(i);
        if (lit[i]) {
          _glowAt(c, o, u * 0.07, _butter, 0.4);
          c.drawPath(_starPath(o, u * 0.035), _fill(_butter));
        } else {
          final pulse = 0.5 + 0.5 * math.sin(t * 2.5 + i);
          _glowAt(c, o, u * 0.06, _cream, 0.2 + 0.15 * pulse);
          c.drawCircle(o, u * 0.02 * (1 + 0.15 * pulse), _fill(_cream.withValues(alpha: 0.6 + 0.3 * pulse)));
        }
      }
    }
    for (final st in placed) {
      final g = math.min(1.0, (t - st.born) * 2.5);
      final e = 1 - math.pow(1 - g, 3).toDouble();
      final r = st.r * e * (1 + 0.12 * math.sin(t * 2 + st.phase));
      _glowAt(c, st.pos, r * 2.6, st.color, 0.3);
      c.drawPath(_starPath(st.pos, r), _fill(st.color));
      if (r > 12) _face(c, st.pos + Offset(0, r * 0.12), r * 0.5);
    }
  }
}

// ---------------------------------------------------------------------------
// 5. Fireflies – tap the fireflies to put them in the night-light jar
// ---------------------------------------------------------------------------

class _Fly {
  _Fly(this.pos, this.angle, this.slot, this.phase);
  Offset pos;
  double angle;
  final Offset slot;
  final double phase;
  bool caught = false;
}

class FirefliesGame extends StatefulWidget {
  const FirefliesGame({super.key});
  @override
  State<FirefliesGame> createState() => _FirefliesState();
}

class _FirefliesState extends _GameState<FirefliesGame> {
  static const counts = [8, 6, 10, 5, 12];
  static const glows = [_flyColor, _butter, _peach, _pink, _sage];
  final flies = <_Fly>[];
  final stars = _Stars(30, maxY: 0.4);
  Rect jar = Rect.zero;

  Color get col => glows[level % glows.length];

  @override
  bool get finished => flies.isNotEmpty && flies.every((f) => f.caught);

  @override
  void layout(Size s) {
    final m = math.min(s.width, s.height);
    jar = Rect.fromLTWH(s.width / 2 - m * 0.15, s.height * 0.95 - m * 0.38, m * 0.3, m * 0.38);
    if (flies.isEmpty) {
      for (var i = 0; i < counts[level % counts.length]; i++) {
        flies.add(_Fly(
          Offset(s.width * (0.1 + _rnd.nextDouble() * 0.8), s.height * (0.15 + _rnd.nextDouble() * 0.4)),
          _rnd.nextDouble() * 6.28,
          Offset(0.2 + _rnd.nextDouble() * 0.6, 0.25 + _rnd.nextDouble() * 0.6),
          _rnd.nextDouble() * 6,
        ));
      }
    }
  }

  @override
  void reset() => flies.clear();

  @override
  void tick(double dt) {
    for (final f in flies) {
      if (f.caught) {
        final target = jar.topLeft + Offset(f.slot.dx * jar.width, f.slot.dy * jar.height);
        f.pos += (target - f.pos) * math.min(1, dt * 2.5);
        continue;
      }
      f.angle += (_rnd.nextDouble() - 0.5) * dt * 6;
      f.pos += Offset(math.cos(f.angle), math.sin(f.angle)) * u * 0.09 * dt;
      final area = Rect.fromLTRB(size.width * 0.06, size.height * 0.12, size.width * 0.94, jar.top - u * 0.05);
      if (!area.contains(f.pos)) {
        final d = area.center - f.pos;
        f.angle = math.atan2(d.dy, d.dx);
      }
    }
  }

  @override
  void down(Offset p) {
    _Fly? best;
    var bestD = math.max(48.0, u * 0.12);
    for (final f in flies) {
      final d = (f.pos - p).distance;
      if (!f.caught && d < bestD) {
        best = f;
        bestD = d;
      }
    }
    if (best == null) return;
    best.caught = true;
    Audio.play(flies.every((f) => f.caught) ? 'chime' : 'twinkle3', volume: 0.5);
  }

  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, _fill(kBackground));
    stars.paint(c, s, t);
    final grass = Path()..moveTo(0, s.height);
    for (var x = 0.0; x <= s.width; x += 18) {
      grass.lineTo(x, s.height * 0.86 + math.sin(x * 0.7) * 8);
      grass.lineTo(x + 9, s.height * 0.9);
    }
    grass
      ..lineTo(s.width, s.height)
      ..close();
    c.drawPath(grass, _fill(_ground));
    final caught = flies.where((f) => f.caught).length;
    if (flies.isEmpty) return;
    _jar(c, jar, caught / flies.length, col: col);
    for (final f in flies) {
      _firefly(c, f.pos, u * 0.018, 0.6 + 0.4 * math.sin(t * 2.5 + f.phase), col: col);
    }
    if (caught == flies.length) {
      _face(c, jar.center + Offset(0, jar.height * 0.1), jar.width * 0.45);
      _zzz(c, jar.topRight, jar.width * 0.18, t);
    }
  }
}

// ---------------------------------------------------------------------------
// 6. Peekaboo – tap a cloud to find who is sleeping behind it
// ---------------------------------------------------------------------------

List<Rect> _grid(Size s, int n, {double top = 84}) {
  final wide = s.width > s.height;
  final cols = n <= 4 ? 2 : (wide ? (n + 1) ~/ 2 : 2);
  final rows = (n + cols - 1) ~/ cols;
  final area = Rect.fromLTRB(12, top, s.width - 12, s.height - 12);
  final cw = area.width / cols, ch = area.height / rows;
  return [
    for (var i = 0; i < n; i++)
      Rect.fromLTWH(area.left + (i % cols) * cw, area.top + (i ~/ cols) * ch, cw, ch),
  ];
}

class PeekabooGame extends StatefulWidget {
  const PeekabooGame({super.key});
  @override
  State<PeekabooGame> createState() => _PeekabooState();
}

class _PeekabooState extends _GameState<PeekabooGame> {
  static const counts = [6, 8, 4];
  static const clouds = [Color(0xFF4A3A2E), Color(0xFF4E3A36), Color(0xFF3E3C2A)];
  var kinds = <int>[];
  var open = <bool>[];
  var anim = <double>[];
  final stars = _Stars(40);

  int get n => counts[level % counts.length];

  @override
  bool get finished => anim.isNotEmpty && anim.every((a) => a > 0.95);

  @override
  void initState() {
    super.initState();
    reset();
  }

  @override
  void reset() {
    kinds = [...List.generate(6, (i) => i)..shuffle(_rnd), ...List.generate(6, (i) => i)..shuffle(_rnd)]
        .take(n)
        .toList()
      ..shuffle(_rnd);
    open = List.filled(n, false);
    anim = List.filled(n, 0.0);
  }

  @override
  void tick(double dt) {
    for (var i = 0; i < n; i++) {
      anim[i] += ((open[i] ? 1 : 0) - anim[i]) * math.min(1, dt * 2);
    }
  }

  @override
  void down(Offset p) {
    final cells = _grid(size, n);
    for (var i = 0; i < n; i++) {
      if (cells[i].contains(p)) {
        open[i] = !open[i];
        Audio.play(open[i] ? 'twinkle3' : 'tap', volume: 0.5);
      }
    }
  }

  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, _fill(kBackground));
    stars.paint(c, s, t, bright: 1.4);
    final cells = _grid(s, n);
    for (var i = 0; i < n; i++) {
      final cell = cells[i];
      final sz = math.min(cell.width, cell.height) * 0.26;
      final a = anim[i];
      if (a > 0.02) {
        _critter(c, kinds[i], cell.center, sz);
        if (a > 0.6) _zzz(c, cell.center + Offset(sz * 0.9, -sz * 0.8), sz * 0.35, t + i * 0.3);
      }
      if (a < 0.98) {
        _cloud(c, cell.center + Offset(a * cell.width * 0.4, -a * cell.height * 0.3), sz * 3.4,
            clouds[level % clouds.length].withValues(alpha: 1 - a));
      }
    }
  }
}

// ---------------------------------------------------------------------------
// 7. Memory – find two cards that are the same (only 3 pairs)
// ---------------------------------------------------------------------------

class MemoryGame extends StatefulWidget {
  const MemoryGame({super.key});
  @override
  State<MemoryGame> createState() => _MemoryState();
}

class _MemoryState extends _GameState<MemoryGame> {
  static const pairCounts = [3, 4, 2];
  var cards = <int>[];
  var shown = <bool>[];
  var matched = <bool>[];
  var flip = <double>[];

  int get n => cards.length;

  @override
  bool get finished => matched.isNotEmpty && matched.every((m) => m) && flip.every((f) => f > 0.95);
  final stars = _Stars(30);
  int? first, second;
  double? hideAt;

  @override
  void initState() {
    super.initState();
    reset();
  }

  @override
  void reset() {
    final pick = (List.generate(6, (i) => i)..shuffle(_rnd)).take(pairCounts[level % pairCounts.length]).toList();
    cards = [...pick, ...pick]..shuffle(_rnd);
    shown = List.filled(n, false);
    matched = List.filled(n, false);
    flip = List.filled(n, 0.0);
    first = second = null;
    hideAt = null;
  }

  Rect cardRect(Rect cell) {
    final w = math.min(cell.width * 0.9, cell.height * 0.94 * 0.78);
    return Rect.fromCenter(center: cell.center, width: w, height: w / 0.78);
  }

  @override
  void tick(double dt) {
    for (var i = 0; i < n; i++) {
      flip[i] += ((shown[i] ? 1 : 0) - flip[i]) * math.min(1, dt * 6);
    }
    if (hideAt != null && t >= hideAt!) {
      shown[first!] = false;
      shown[second!] = false;
      first = second = null;
      hideAt = null;
    }
  }

  @override
  void down(Offset p) {
    if (hideAt != null) return;
    final cells = _grid(size, n);
    for (var i = 0; i < n; i++) {
      if (!cardRect(cells[i]).contains(p) || shown[i]) continue;
      shown[i] = true;
      Audio.play('tap', volume: 0.5);
      if (first == null) {
        first = i;
      } else if (cards[first!] == cards[i]) {
        matched[first!] = matched[i] = true;
        first = null;
        Audio.play(matched.every((m) => m) ? 'chime' : 'twinkle2', volume: 0.6);
      } else {
        second = i;
        hideAt = t + 1.2;
      }
    }
  }

  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, _fill(kBackground));
    stars.paint(c, s, t);
    final cells = _grid(s, n);
    final allDone = matched.every((m) => m);
    for (var i = 0; i < n; i++) {
      final r = cardRect(cells[i]);
      final f = flip[i];
      c.save();
      c.translate(r.center.dx, r.center.dy);
      c.scale(math.max(0.02, (math.cos(math.pi * f)).abs()), 1);
      final local = Rect.fromCenter(center: Offset.zero, width: r.width, height: r.height);
      final rr = RRect.fromRectAndRadius(local, Radius.circular(r.width * 0.12));
      if (f > 0.5) {
        c.drawRRect(rr, _fill(kToolbar));
        c.drawRRect(rr, _stroke(matched[i] ? _butter.withValues(alpha: 0.7) : kToolbarItem, 4));
        _critter(c, cards[i], Offset.zero, r.width * 0.24);
      } else {
        c.drawRRect(rr, _fill(kToolbarItem));
        c.drawPath(_starPath(Offset.zero, r.width * 0.16), _fill(_cream.withValues(alpha: 0.35)));
      }
      c.restore();
      if (allDone) _zzz(c, r.topRight + Offset(-r.width * 0.2, r.height * 0.2), r.width * 0.12, t + i * 0.3);
    }
  }
}

// ---------------------------------------------------------------------------
// 8. Shapes to bed – drag each shape into its matching bed
// ---------------------------------------------------------------------------

class _Piece {
  _Piece(this.kind);
  final int kind;
  Offset pos = Offset.zero;
  bool placed = false;
}

class ShapesGame extends StatefulWidget {
  const ShapesGame({super.key});
  @override
  State<ShapesGame> createState() => _ShapesState();
}

class _ShapesState extends _GameState<ShapesGame> {
  static const colors = [_sage, _butter, _peach, _pink, _coral, _brown];
  var pieces = <_Piece>[];
  var holeOrder = <int>[];
  var homeOrder = <int>[];
  final stars = _Stars(25, maxY: 0.2);
  int? drag;
  Offset grab = Offset.zero;

  int get n => pieces.length;
  double get ss => math.min(size.width * 0.3 / n, size.height * 0.1);
  Offset hole(int kind) => Offset(size.width * (holeOrder.indexOf(kind) + 1) / (n + 1), size.height * 0.38);
  Offset home(int kind) => Offset(size.width * (homeOrder.indexOf(kind) + 1) / (n + 1), size.height * 0.78);

  @override
  bool get finished => pieces.isNotEmpty && drag == null && pieces.every((p) => p.placed);

  @override
  void initState() {
    super.initState();
    reset();
  }

  @override
  void layout(Size s) {
    for (final p in pieces) {
      p.pos = p.placed ? hole(p.kind) : home(p.kind);
    }
  }

  @override
  void reset() {
    // Round 1 has the four first shapes; later rounds pick 3-5 of six.
    final count = level == 0 ? 4 : const [4, 3, 5][level % 3];
    final kinds = level == 0 ? [0, 1, 2, 3] : ((List.generate(6, (i) => i)..shuffle(_rnd)).take(count).toList());
    pieces = [for (final k in kinds) _Piece(k)];
    holeOrder = [...kinds]..shuffle(_rnd);
    homeOrder = [...kinds]..shuffle(_rnd);
    drag = null;
  }

  @override
  void tick(double dt) {
    for (var i = 0; i < pieces.length; i++) {
      if (i == drag) continue;
      final p = pieces[i];
      final target = p.placed ? hole(p.kind) : home(p.kind);
      p.pos += (target - p.pos) * math.min(1, dt * 7);
    }
  }

  @override
  void down(Offset p) {
    if (drag != null) return;
    for (var i = pieces.length - 1; i >= 0; i--) {
      if (!pieces[i].placed && (p - pieces[i].pos).distance < ss * 1.5) {
        drag = i;
        grab = pieces[i].pos - p;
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
    if (drag == null) return;
    final piece = pieces[drag!];
    if ((piece.pos - hole(piece.kind)).distance < ss * 1.4) {
      piece.placed = true;
      Audio.play(pieces.every((p) => p.placed) ? 'chime' : 'twinkle1', volume: 0.6);
    }
    drag = null;
  }

  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, _fill(kBackground));
    stars.paint(c, s, t);
    final board = Rect.fromLTRB(s.width * 0.08, s.height * 0.38 - ss * 1.9, s.width * 0.92, s.height * 0.38 + ss * 1.9);
    c.drawRRect(RRect.fromRectAndRadius(board, Radius.circular(ss * 0.6)), _fill(const Color(0xFF2E1F14)));
    for (final p in pieces) {
      final path = _shapePath(p.kind, hole(p.kind), ss * 1.08);
      c.drawPath(path, _fill(const Color(0xFF120C07)));
      c.drawPath(path, _stroke(colors[p.kind].withValues(alpha: 0.45), 4));
    }
    final order = [
      for (var i = 0; i < pieces.length; i++)
        if (i != drag) i,
      ?drag,
    ];
    final allDone = pieces.every((p) => p.placed);
    for (final i in order) {
      final p = pieces[i];
      final col = colors[p.kind];
      final path = _shapePath(p.kind, p.pos, ss);
      c.drawPath(path, _fill(col));
      c.drawPath(path, _stroke(Color.lerp(col, Colors.black, 0.3)!, 3));
      final settled = p.placed && (p.pos - hole(p.kind)).distance < 3;
      _face(c, _shapeFace(p.kind, p.pos, ss), ss * 0.8, asleep: settled);
      if (allDone) _zzz(c, p.pos + Offset(ss * 0.8, -ss * 0.9), ss * 0.35, t + i * 0.4);
    }
  }
}

// ---------------------------------------------------------------------------
// 9. Night pond – tap the water to feed the sleepy fish
// ---------------------------------------------------------------------------

class _Fish {
  _Fish(this.pos, this.color, this.size, this.phase) : target = pos;
  Offset pos;
  Offset vel = Offset.zero;
  Offset target;
  final Color color;
  final double size, phase;
  double fed = 0;
  int eaten = 0;
  bool get full => eaten >= 3;
}

class PondGame extends StatefulWidget {
  const PondGame({super.key});
  @override
  State<PondGame> createState() => _PondState();
}

class _PondState extends _GameState<PondGame> {
  static const counts = [5, 3, 6, 4];
  static const palette = [_peach, _coral, _butter, _pink, _sage, _cream, _brown];
  final fish = <_Fish>[];
  final food = <Offset>[];
  final weeds = List.generate(8, (_) => _rnd.nextDouble());

  @override
  bool get finished => fish.isNotEmpty && fish.every((f) => f.full && (f.pos - bedOf(f)).distance < 12);

  Offset randomSpot() =>
      Offset(size.width * (0.1 + _rnd.nextDouble() * 0.8), size.height * (0.25 + _rnd.nextDouble() * 0.55));

  /// Where a fish that has eaten enough goes to sleep: down by the weeds.
  Offset bedOf(_Fish f) {
    final i = fish.indexOf(f), n = fish.length;
    return Offset(size.width * (n == 1 ? 0.5 : 0.15 + 0.7 * i / (n - 1)), size.height * (0.8 - (i % 2) * 0.06));
  }

  @override
  void layout(Size s) {
    if (fish.isNotEmpty) return;
    final n = counts[level % counts.length];
    final start = level * 2;
    for (var i = 0; i < n; i++) {
      fish.add(_Fish(randomSpot(), palette[(start + i) % palette.length], u * (0.06 + _rnd.nextDouble() * 0.03),
          _rnd.nextDouble() * 6));
    }
  }

  @override
  void reset() {
    food.clear();
    fish.clear();
  }

  @override
  void down(Offset p) {
    Audio.play('plop', volume: 0.5);
    for (var i = 0; i < 3; i++) {
      food.add(p + Offset((_rnd.nextDouble() - 0.5) * 40, (_rnd.nextDouble() - 0.5) * 30));
    }
    if (food.length > 30) food.removeRange(0, food.length - 30);
  }

  @override
  void tick(double dt) {
    final bottom = size.height * 0.88;
    for (var i = 0; i < food.length; i++) {
      if (food[i].dy < bottom) food[i] = food[i].translate(0, u * 0.04 * dt);
    }
    for (final f in fish) {
      f.fed = math.max(0, f.fed - dt);
      Offset goal = f.target;
      var hungry = false;
      if (f.full) {
        goal = bedOf(f);
      } else if (food.isNotEmpty) {
        goal = food.reduce((a, b) => (a - f.pos).distance < (b - f.pos).distance ? a : b);
        hungry = true;
      } else if ((f.target - f.pos).distance < 20) {
        f.target = randomSpot();
      }
      final d = goal - f.pos;
      final speed = f.full ? math.min(0.05, d.distance / u) : (hungry ? 0.14 : 0.05);
      final want = d.distance < 1 ? Offset.zero : d / d.distance * u * speed;
      f.vel += (want - f.vel) * math.min(1, dt * 1.5);
      f.pos += f.vel * dt;
      if (hungry && d.distance < f.size) {
        food.remove(goal);
        f.fed = 0.8;
        f.eaten++;
        if (f.full) Audio.play(fish.every((x) => x.full) ? 'chime' : 'twinkle3', volume: 0.5);
      }
    }
  }

  @override
  void paint(Canvas c, Size s) {
    c.drawRect(
        Offset.zero & s,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF17110A), Color(0xFF2A1F12)],
          ).createShader(Offset.zero & s));
    _glowAt(c, Offset(s.width * 0.75, 0), u * 0.5, _cream, 0.08);
    // Rising bubbles.
    for (var i = 0; i < 7; i++) {
      final y = s.height - ((t * u * 0.05 + i * s.height / 7) % s.height);
      final x = s.width * (0.08 + i * 0.13) + math.sin(t + i) * 8;
      c.drawCircle(Offset(x, y), 3 + i % 3 * 2, _stroke(_cream.withValues(alpha: 0.25), 2));
    }
    c.drawRect(Rect.fromLTRB(0, s.height * 0.9, s.width, s.height), _fill(const Color(0xFF3A2C1C)));
    for (var i = 0; i < weeds.length; i++) {
      final x = s.width * (0.05 + i * 0.125 + weeds[i] * 0.04);
      final h = s.height * (0.18 + weeds[i] * 0.15);
      final sway = math.sin(t * 0.8 + i) * 18;
      c.drawPath(
          Path()
            ..moveTo(x, s.height * 0.92)
            ..quadraticBezierTo(x - sway, s.height * 0.92 - h * 0.5, x + sway, s.height * 0.92 - h),
          _stroke((i.isEven ? _moss : _sage).withValues(alpha: 0.7), 9));
    }
    for (final p in food) {
      c.drawCircle(p, 4.5, _fill(_butter));
    }
    for (final f in fish) {
      final scale = 1 + 0.15 * math.sin(f.fed * math.pi / 0.8);
      final wag = math.sin(t * (f.full ? 1.5 : 5) + f.phase) * 0.15;
      _fish(c, f.pos, f.size * scale, f.color,
          right: f.vel.dx >= 0, wag: wag, asleep: f.full || food.isEmpty);
      if (f.full) {
        _zzz(c, f.pos + Offset(f.size * 0.6, -f.size * 0.8), f.size * 0.45, t + f.phase);
      } else {
        // Three little dots show how hungry the fish still is.
        for (var k = 0; k < 3; k++) {
          c.drawCircle(f.pos + Offset((k - 1) * f.size * 0.45, -f.size * 1.15), f.size * 0.11,
              k < f.eaten ? _fill(_butter) : _stroke(_cream.withValues(alpha: 0.35), 1.5));
        }
      }
    }
  }
}

// ---------------------------------------------------------------------------
// 10. Dinos to bed – drag the little dinos into the bed
// ---------------------------------------------------------------------------

class _BedDino {
  _BedDino(this.color);
  final Color color;
  Offset pos = Offset.zero;
  int? slot;
}

class DinoBedGame extends StatefulWidget {
  const DinoBedGame({super.key});
  @override
  State<DinoBedGame> createState() => _DinoBedState();
}

class _DinoBedState extends _GameState<DinoBedGame> {
  static const counts = [3, 4, 2, 3];
  var dinos = [_BedDino(_sage), _BedDino(_peach), _BedDino(_butter)];
  final stars = _Stars(12, maxY: 1);

  int get n => dinos.length;

  @override
  bool get finished => drag == null && dinos.every((d) => d.slot != null) && dim > 0.9;
  int? drag;
  Offset grab = Offset.zero;
  double dim = 0;

  bool get wide => size.width > size.height;
  double get floorY => size.height * (wide ? 0.72 : 0.66);
  Rect get bed => wide
      ? Rect.fromLTRB(size.width * 0.5, size.height * 0.45, size.width * 0.95, size.height * 0.8)
      : Rect.fromLTRB(size.width * 0.06, size.height * 0.36, size.width * 0.94, size.height * 0.58);
  Rect get window => wide
      ? Rect.fromLTRB(size.width * 0.15, size.height * 0.16, size.width * 0.36, size.height * 0.5)
      : Rect.fromLTRB(size.width * 0.3, size.height * 0.1, size.width * 0.7, size.height * 0.26);
  double get ds => math.min(bed.width / math.max(3, n) * 0.3, u * 0.09);
  Offset pillow(int i) =>
      Offset(bed.left + bed.width * (1 + 2 * i) / (2 * n) + ds * 0.4, bed.top + bed.height * 0.25);
  Offset home(int i) {
    final k = n == 1 ? 0.5 : i / (n - 1);
    return wide
        ? Offset(size.width * (0.1 + 0.32 * k), size.height * 0.84)
        : Offset(size.width * (0.2 + 0.6 * k) - ds * 0.3, size.height * 0.8);
  }
  Offset target(int i) => dinos[i].slot == null ? home(i) : pillow(dinos[i].slot!) - _dinoHead * ds;

  @override
  void layout(Size s) {
    for (var i = 0; i < dinos.length; i++) {
      dinos[i].pos = target(i);
    }
  }

  @override
  void reset() {
    const palette = [_sage, _peach, _butter, _pink, _coral, _brown, _cream];
    final count = counts[level % counts.length];
    final cols = level == 0 ? palette.take(3).toList() : ([...palette]..shuffle(_rnd));
    dinos = [for (var i = 0; i < count; i++) _BedDino(cols[i])];
    drag = null;
    dim = 0;
  }

  @override
  void tick(double dt) {
    for (var i = 0; i < dinos.length; i++) {
      if (i != drag) dinos[i].pos += (target(i) - dinos[i].pos) * math.min(1, dt * 6);
    }
    final allIn = dinos.every((d) => d.slot != null) && drag == null;
    dim += ((allIn ? 1 : 0) - dim) * math.min(1, dt * 1.2);
  }

  @override
  void down(Offset p) {
    if (drag != null) return;
    for (var i = dinos.length - 1; i >= 0; i--) {
      final d = dinos[i];
      final hit = d.slot == null ? d.pos : pillow(d.slot!);
      if ((p - hit).distance < ds * 2) {
        drag = i;
        d.slot = null;
        grab = d.pos - p;
        return;
      }
    }
  }

  @override
  void move(Offset p) {
    if (drag != null) dinos[drag!].pos = p + grab;
  }

  @override
  void up(Offset p) {
    final i = drag;
    if (i == null) return;
    drag = null;
    if (!bed.inflate(ds).contains(dinos[i].pos)) return;
    final free = [
      for (var k = 0; k < n; k++)
        if (!dinos.any((d) => d.slot == k)) k,
    ];
    if (free.isEmpty) return;
    final head = dinos[i].pos + _dinoHead * ds;
    free.sort((a, b) => (pillow(a) - head).distance.compareTo((pillow(b) - head).distance));
    dinos[i].slot = free.first;
    Audio.play(dinos.every((d) => d.slot != null) ? 'chime' : 'twinkle2', volume: 0.6);
  }

  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, _fill(const Color(0xFF1C140C)));
    c.drawRect(Rect.fromLTRB(0, floorY, s.width, s.height), _fill(const Color(0xFF2A1D12)));
    // Bed: headboard, mattress, pillows.
    final b = bed;
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTRB(b.left - 8, b.top - b.height * 0.35, b.right + 8, b.bottom),
            Radius.circular(ds * 0.6)),
        _fill(_wood));
    c.drawRRect(RRect.fromRectAndRadius(b, Radius.circular(ds * 0.4)), _fill(const Color(0xFF5A3E2A)));
    for (var k = 0; k < n; k++) {
      c.drawOval(Rect.fromCenter(center: pillow(k) + Offset(0, ds * 0.2), width: ds * 2.2, height: ds * 1.0),
          _fill(_cream.withValues(alpha: 0.85)));
    }
    for (var i = 0; i < dinos.length; i++) {
      if (dinos[i].slot != null && i != drag) _dino(c, dinos[i].pos, ds, dinos[i].color, asleep: true);
    }
    // Blanket over the dinos in bed.
    final blanket = Rect.fromLTRB(b.left - 4, pillow(0).dy + ds * 0.5, b.right + 4, b.bottom + ds * 0.3);
    c.drawRRect(RRect.fromRectAndRadius(blanket, Radius.circular(ds * 0.5)), _fill(const Color(0xFFB8645C)));
    for (var x = blanket.left + ds * 0.8; x < blanket.right - ds * 0.4; x += ds * 1.2) {
      for (var y = blanket.top + ds * 0.6; y < blanket.bottom - ds * 0.3; y += ds * 1.0) {
        c.drawCircle(Offset(x, y), ds * 0.12, _fill(_pink.withValues(alpha: 0.5)));
      }
    }
    for (var i = 0; i < dinos.length; i++) {
      if (dinos[i].slot != null && i != drag) {
        _zzz(c, pillow(dinos[i].slot!) + Offset(ds * 0.6, -ds * 0.6), ds * 0.4, t + i * 0.4);
      }
    }
    for (var i = 0; i < dinos.length; i++) {
      if (dinos[i].slot == null && i != drag) _dino(c, dinos[i].pos, ds, dinos[i].color);
    }
    if (drag != null) _dino(c, dinos[drag!].pos, ds * 1.1, dinos[drag!].color);
    // Lights out when everyone is in bed (the window stays bright).
    c.drawRect(Offset.zero & s, _fill(Colors.black.withValues(alpha: 0.45 * dim)));
    final w = window;
    c.drawRRect(RRect.fromRectAndRadius(w.inflate(8), const Radius.circular(10)), _fill(_wood));
    c.drawRect(w, _fill(const Color(0xFF0C0805)));
    c.save();
    c.clipRect(w);
    for (var i = 0; i < stars.pts.length; i++) {
      final a = ((0.4 + 0.3 * math.sin(t * 1.2 + stars.ph[i])) * (1 + dim)).clamp(0.0, 1.0);
      c.drawCircle(w.topLeft + Offset(stars.pts[i].dx * w.width, stars.pts[i].dy * w.height), 1.5 + i % 2,
          _fill(_cream.withValues(alpha: a)));
    }
    _moon(c, w.center + Offset(w.width * 0.15, -w.height * 0.1), math.min(w.width, w.height) * 0.2,
        glow: 0.2 + 0.2 * dim);
    c.restore();
    c.drawLine(Offset(w.center.dx, w.top), Offset(w.center.dx, w.bottom), _stroke(_wood, 6));
  }
}

// ---------------------------------------------------------------------------
// Games menu
// ---------------------------------------------------------------------------

class GameInfo {
  const GameInfo(this.name, this.builder, this.icon);
  final String name;
  final Widget Function() builder;
  final void Function(Canvas c, Size s) icon;
}

Offset _mid(Size s) => s.center(Offset.zero);
double _m(Size s) => math.min(s.width, s.height);

final List<GameInfo> allGames = [
  GameInfo('Lights off', () => const LightsGame(), (c, s) {
    final m = _m(s), o = _mid(s);
    final body = Rect.fromCenter(center: o + Offset(0, m * 0.12), width: m * 0.6, height: m * 0.38);
    c.drawPath(
        Path()
          ..moveTo(body.left - m * 0.05, body.top)
          ..lineTo(o.dx, body.top - m * 0.25)
          ..lineTo(body.right + m * 0.05, body.top)
          ..close(),
        _fill(const Color(0xFF7A4234)));
    c.drawRect(body, _fill(const Color(0xFF5A3E2A)));
    for (final (dx, lit) in [(-0.15, true), (0.15, false)]) {
      final r = Rect.fromCenter(center: body.center + Offset(dx * m, 0), width: m * 0.14, height: m * 0.16);
      if (lit) _glowAt(c, r.center, m * 0.18, _glow, 0.4);
      c.drawRect(r, _fill(lit ? _glow : const Color(0xFF1E150D)));
    }
  }),
  GameInfo('Sheep', () => const SheepGame(), (c, s) {
    final m = _m(s);
    _sheep(c, _mid(s) + Offset(-m * 0.08, m * 0.02), m * 0.2, asleep: true);
  }),
  GameInfo('Bubbles', () => const BubblesGame(), (c, s) {
    final m = _m(s), o = _mid(s);
    _bubble(c, o + Offset(-m * 0.15, m * 0.08), m * 0.2, _sage);
    _bubble(c, o + Offset(m * 0.2, -m * 0.12), m * 0.14, _pink);
    _bubble(c, o + Offset(m * 0.22, m * 0.25), m * 0.08, _butter);
  }),
  GameInfo('Stars', () => const StarSkyGame(), (c, s) {
    final m = _m(s), o = _mid(s);
    _glowAt(c, o, m * 0.45, _butter, 0.3);
    c.drawPath(_starPath(o, m * 0.3), _fill(_butter));
    _face(c, o + Offset(0, m * 0.04), m * 0.15);
    c.drawPath(_starPath(o + Offset(m * 0.38, -m * 0.25), m * 0.08), _fill(_pink));
    c.drawPath(_starPath(o + Offset(-m * 0.38, m * 0.22), m * 0.07), _fill(_cream));
  }),
  GameInfo('Fireflies', () => const FirefliesGame(), (c, s) {
    final m = _m(s), o = _mid(s);
    final jar = Rect.fromCenter(center: o + Offset(0, m * 0.08), width: m * 0.4, height: m * 0.5);
    _jar(c, jar, 0.8);
    _firefly(c, o + Offset(-m * 0.05, m * 0.1), m * 0.025, 0.9);
    _firefly(c, o + Offset(m * 0.08, m * 0.2), m * 0.025, 0.9);
    _firefly(c, o + Offset(m * 0.35, -m * 0.3), m * 0.025, 0.9);
  }),
  GameInfo('Peekaboo', () => const PeekabooGame(), (c, s) {
    final m = _m(s), o = _mid(s);
    _critter(c, 3, o + Offset(-m * 0.12, -m * 0.08), m * 0.18);
    _cloud(c, o + Offset(m * 0.1, m * 0.15), m * 0.6, const Color(0xFF4A3A2E));
  }),
  GameInfo('Memory', () => const MemoryGame(), (c, s) {
    final m = _m(s), o = _mid(s);
    for (final (dx, front) in [(-0.17, true), (0.17, false)]) {
      final r = Rect.fromCenter(center: o + Offset(dx * m, 0), width: m * 0.3, height: m * 0.4);
      final rr = RRect.fromRectAndRadius(r, Radius.circular(m * 0.04));
      c.drawRRect(rr, _fill(front ? const Color(0xFF2E2216) : kToolbarItem));
      if (front) {
        _critter(c, 4, r.center, m * 0.08);
      } else {
        c.drawPath(_starPath(r.center, m * 0.06), _fill(_cream.withValues(alpha: 0.4)));
      }
    }
  }),
  GameInfo('Shapes', () => const ShapesGame(), (c, s) {
    final m = _m(s), o = _mid(s);
    for (final (k, dx, col) in [(0, -0.28, _sage), (2, 0.0, _peach), (1, 0.28, _butter)]) {
      final p = o + Offset(dx * m, 0);
      c.drawPath(_shapePath(k, p, m * 0.11), _fill(col));
      _face(c, _shapeFace(k, p, m * 0.11), m * 0.09);
    }
  }),
  GameInfo('Fish', () => const PondGame(), (c, s) {
    final m = _m(s), o = _mid(s);
    _fish(c, o + Offset(m * 0.05, -m * 0.05), m * 0.16, _peach, asleep: true);
    _fish(c, o + Offset(-m * 0.25, m * 0.25), m * 0.08, _butter, right: false);
    c.drawCircle(o + Offset(m * 0.33, -m * 0.25), 5, _stroke(_cream.withValues(alpha: 0.4), 2));
  }),
  GameInfo('Dino bed', () => const DinoBedGame(), (c, s) {
    final m = _m(s), o = _mid(s);
    _dino(c, o + Offset(-m * 0.08, m * 0.12), m * 0.14, _sage, asleep: true);
    _zzz(c, o + Offset(m * 0.2, -m * 0.12), m * 0.1, 0.3);
  }),
  GameInfo('Drive home', () => const DriveGame(), (c, s) {
    final m = _m(s), o = _mid(s);
    final wall = Rect.fromCenter(center: o + Offset(m * 0.2, -m * 0.02), width: m * 0.36, height: m * 0.32);
    c.drawRect(wall, _fill(Color.lerp(_coral, _ink, 0.35)!));
    c.drawRect(Rect.fromLTRB(wall.left + m * 0.05, wall.top + m * 0.1, wall.right - m * 0.05, wall.bottom),
        _fill(const Color(0xFF140E08)));
    c.drawRect(Rect.fromLTRB(0, wall.bottom, s.width, s.height), _fill(const Color(0xFF2E2418)));
    final w = m * 0.42;
    c.save();
    c.translate(o.dx - m * 0.4, wall.bottom - w * kPicH / kPicW * 0.85);
    PagePainter(_carIcon, car, outlineWidth: 6, margin: 1, background: false).paint(c, Size(w, w * kPicH / kPicW));
    c.restore();
  }),
  GameInfo('Alphabet', () => const AlphabetGame(), (c, s) {
    final m = _m(s), o = _mid(s);
    _glowAt(c, o, m * 0.45, _butter, 0.15);
    _text(c, 'А', o + Offset(-m * 0.2, -m * 0.05), m * 0.4, _cream);
    _text(c, 'Б', o + Offset(m * 0.18, m * 0.08), m * 0.32, _butter);
    _zzz(c, o + Offset(m * 0.3, -m * 0.2), m * 0.07, 0.4);
  }),
  GameInfo('Teeth', () => const TeethGame(), (c, s) {
    final m = _m(s), o = _mid(s);
    c.drawOval(Rect.fromCenter(center: o, width: m * 0.6, height: m * 0.5), _fill(_sage));
    final mouth = Rect.fromCenter(center: o + Offset(0, m * 0.08), width: m * 0.36, height: m * 0.18);
    c.drawRRect(RRect.fromRectAndRadius(mouth, Radius.circular(m * 0.08)), _fill(const Color(0xFF4A1E18)));
    for (var k = 0; k < 4; k++) {
      c.drawRect(Rect.fromLTWH(mouth.left + m * 0.03 + k * m * 0.078, mouth.top + 3, m * 0.065, m * 0.05), _fill(_cream));
    }
    _face(c, o + Offset(0, -m * 0.1), m * 0.2, asleep: false);
    c.save();
    c.translate(o.dx + m * 0.25, o.dy + m * 0.2);
    c.rotate(0.6);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, -m * 0.025, m * 0.3, m * 0.05), Radius.circular(m * 0.02)),
        _fill(_coral));
    c.drawRect(Rect.fromLTWH(-m * 0.08, -m * 0.06, m * 0.1, m * 0.06), _fill(_cream));
    c.restore();
  }),
  GameInfo('Toys', () => const ToysGame(), (c, s) {
    final m = _m(s), o = _mid(s);
    final box = Rect.fromCenter(center: o + Offset(0, m * 0.16), width: m * 0.6, height: m * 0.28);
    _toy(c, 3, o + Offset(-m * 0.12, -m * 0.02), m * 0.12);
    _toy(c, 6, o + Offset(m * 0.14, -m * 0.0), m * 0.1);
    c.drawRRect(RRect.fromRectAndRadius(box, Radius.circular(m * 0.04)), _fill(_wood));
    _face(c, box.center, m * 0.14);
  }),
  GameInfo('Puzzle', () => const PuzzleGame(), (c, s) {
    final m = _m(s), o = _mid(s);
    for (final (dx, dy, col) in [(-1, -1, _peach), (1, -1, _sage), (-1, 1, _butter), (1, 1, _pink)]) {
      final r = Rect.fromCenter(center: o + Offset(dx * m * 0.13, dy * m * 0.13), width: m * 0.24, height: m * 0.24);
      c.drawRRect(RRect.fromRectAndRadius(r.shift(dx == 1 && dy == 1 ? Offset(m * 0.05, m * 0.04) : Offset.zero),
          Radius.circular(m * 0.03)), _fill(col));
    }
    _face(c, o, m * 0.16);
  }),
  GameInfo('Music', () => const MusicGame(), (c, s) {
    final m = _m(s), o = _mid(s);
    for (final (dx, dy, col) in [(-0.25, 0.1, _coral), (0.0, -0.05, _butter), (0.25, 0.1, _sage)]) {
      final p = o + Offset(dx * m, dy * m);
      c.drawPath(_starPath(p, m * 0.13, inner: 0.55), _fill(col));
      _face(c, p + Offset(0, m * 0.015), m * 0.06);
    }
    _text(c, '♪', o + Offset(m * 0.12, -m * 0.25), m * 0.14, _cream);
  }),
  GameInfo('Eggs', () => const EggsGame(), (c, s) {
    final m = _m(s), o = _mid(s);
    c.drawOval(Rect.fromCenter(center: o + Offset(-m * 0.12, -m * 0.02), width: m * 0.26, height: m * 0.34), _fill(_cream));
    _critter(c, 4, o + Offset(m * 0.16, -m * 0.06), m * 0.11);
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: o + Offset(0, m * 0.15), width: m * 0.7, height: m * 0.14),
            Radius.circular(m * 0.07)),
        _fill(_wood));
  }),
];

final _carIcon = _coloured(car);

/// Picture for the "Games" button on the start page.
void paintNightIcon(Canvas c, Size s) {
  final m = _m(s), o = _mid(s);
  for (var i = 0; i < 9; i++) {
    final p = o + Offset(math.cos(i * 2.1) * m * 0.42, math.sin(i * 1.7) * m * 0.38);
    c.drawPath(_starPath(p, m * 0.025 + (i % 3) * 2), _fill(_butter.withValues(alpha: 0.7)));
  }
  _moon(c, o + Offset(m * 0.05, -m * 0.12), m * 0.18);
  _sheep(c, o + Offset(-m * 0.12, m * 0.26), m * 0.09, asleep: true, legs: false);
  _bubble(c, o + Offset(m * 0.25, m * 0.25), m * 0.07, _pink);
}

class GamesPage extends StatelessWidget {
  const GamesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: GridView.extent(
          maxCrossAxisExtent: 260,
          childAspectRatio: 1.2,
          padding: const EdgeInsets.all(16),
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          children: [
            _GameTile(
              key: const Key('games-home'),
              onTap: () => Navigator.of(context).pop(),
              child: const Center(child: Icon(Icons.home_rounded, size: 72, color: kIcon)),
            ),
            for (final g in allGames)
              _GameTile(
                key: Key('game-${g.name}'),
                onTap: () {
                  Audio.play('tap');
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => g.builder()));
                },
                child: CustomPaint(painter: FnPainter(g.icon)),
              ),
          ],
        ),
      ),
    );
  }
}

class _GameTile extends StatelessWidget {
  const _GameTile({super.key, required this.onTap, required this.child});
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: kToolbar,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: kToolbarItem, width: 3),
        ),
        child: child,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// App logo: a sleeping dino curled up in the crescent moon.
// ---------------------------------------------------------------------------

void _zPath(Canvas c, Offset o, double s, Color col) {
  c.drawPath(
      Path()
        ..moveTo(o.dx - s / 2, o.dy - s / 2)
        ..lineTo(o.dx + s / 2, o.dy - s / 2)
        ..lineTo(o.dx - s / 2, o.dy + s / 2)
        ..lineTo(o.dx + s / 2, o.dy + s / 2),
      _stroke(col, s * 0.22));
}

/// [background] false gives a transparent foreground (Android adaptive icon),
/// drawn smaller so it fits the launcher's safe zone.
void paintAppIcon(Canvas c, Size size, {bool background = true}) {
  final m = math.min(size.width, size.height);
  if (background) {
    c.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = const RadialGradient(colors: [Color(0xFF3A2818), Color(0xFF140E08)])
              .createShader(Offset.zero & size));
  }
  c.save();
  final k = background ? 1.0 : 0.62;
  c.translate(size.width / 2, size.height / 2);
  c.scale(k);
  c.translate(-m / 2, -m / 2);
  final o = Offset(m * 0.47, m * 0.52);
  final r = m * 0.36;
  _glowAt(c, o, r * 1.5, _cream, 0.25);
  // Crescent opening to the upper right.
  c.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: o, radius: r)),
        Path()..addOval(Rect.fromCircle(center: o + Offset(r * 0.42, -r * 0.36), radius: r * 0.8)),
      ),
      _fill(_cream));
  // Sleeping dino lying in the moon's hollow.
  final ds = m * 0.105;
  _dino(c, o + Offset(r * 0.42, r * 0.28), ds, _sage, asleep: true);
  // Stars and z's.
  for (final (dx, dy, rr) in [(0.17, 0.2, 0.05), (0.83, 0.82, 0.04), (0.2, 0.84, 0.03)]) {
    c.drawPath(_starPath(Offset(m * dx, m * dy), m * rr), _fill(_butter));
  }
  _zPath(c, Offset(m * 0.72, m * 0.2), m * 0.07, _cream);
  _zPath(c, Offset(m * 0.84, m * 0.11), m * 0.05, _cream.withValues(alpha: 0.7));
  c.restore();
}
