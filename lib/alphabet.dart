// Sleepy Bulgarian alphabet: five letters per round. First each letter is
// shown with a picture and spoken ("Бъ. Банан."), then tapped into bed.
// Then the voice asks "Къде е бъ?" and the child finds it among three stars.
part of 'games.dart';

class BgLetter {
  const BgLetter(this.upper, this.word, this.emoji);
  final String upper, word, emoji;
  String get lower => upper.toLowerCase();
}

const bgLetters = [
  BgLetter('А', 'ананас', '🍍'),
  BgLetter('Б', 'банан', '🍌'),
  BgLetter('В', 'влак', '🚂'),
  BgLetter('Г', 'гъба', '🍄'),
  BgLetter('Д', 'динозавър', '🦕'),
  BgLetter('Е', 'еднорог', '🦄'),
  BgLetter('Ж', 'жаба', '🐸'),
  BgLetter('З', 'заек', '🐰'),
  BgLetter('И', 'играчка', '🧸'),
  BgLetter('Й', 'йо-йо', '🪀'),
  BgLetter('К', 'котка', '🐱'),
  BgLetter('Л', 'луна', '🌙'),
  BgLetter('М', 'мечка', '🐻'),
  BgLetter('Н', 'носорог', '🦏'),
  BgLetter('О', 'овца', '🐑'),
  BgLetter('П', 'пиле', '🐥'),
  BgLetter('Р', 'риба', '🐟'),
  BgLetter('С', 'слон', '🐘'),
  BgLetter('Т', 'торта', '🎂'),
  BgLetter('У', 'ухо', '👂'),
  BgLetter('Ф', 'фенер', '🏮'),
  BgLetter('Х', 'хляб', '🍞'),
  BgLetter('Ц', 'цвете', '🌸'),
  BgLetter('Ч', 'чадър', '☂️'),
  BgLetter('Ш', 'шоколад', '🍫'),
  BgLetter('Щ', 'щурче', '🦗'),
  BgLetter('Ъ', 'ъгъл', '📐'),
  BgLetter('Ь', 'шофьор', '🚕'),
  BgLetter('Ю', 'Юпитер', '🪐'),
  BgLetter('Я', 'ябълка', '🍎'),
];

/// Emoji pictures, warmed up so nothing is blue and nothing is too bright.
final _warm = Paint()
  ..colorFilter = const ColorFilter.matrix([
    0.8, 0.05, 0.25, 0, 0, //
    0.05, 0.75, 0.12, 0, 0, //
    0, 0.08, 0.28, 0, 0, //
    0, 0, 0, 1, 0,
  ]);

void _emoji(Canvas c, String e, Offset center, double size) {
  final tp = TextPainter(text: TextSpan(text: e, style: TextStyle(fontSize: size)), textDirection: TextDirection.ltr)
    ..layout();
  c.saveLayer(Rect.fromCenter(center: center, width: tp.width + 20, height: tp.height + 20), _warm);
  tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
  c.restore();
}

/// The word with its first letter highlighted (for Ь: the ь in the word).
void _word(Canvas c, BgLetter l, Offset center, double size) {
  final w = l.word;
  final i = l.upper == 'Ь' ? w.indexOf('ь') : 0;
  final base = TextStyle(fontSize: size, color: _cream.withValues(alpha: 0.85), fontWeight: FontWeight.w700);
  final tp = TextPainter(
    text: TextSpan(style: base, children: [
      TextSpan(text: w.substring(0, i)),
      TextSpan(text: w.substring(i, i + 1), style: base.copyWith(color: _butter, fontWeight: FontWeight.w900)),
      TextSpan(text: w.substring(i + 1)),
    ]),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
}

class AlphabetGame extends StatefulWidget {
  const AlphabetGame({super.key});
  @override
  State<AlphabetGame> createState() => _AlphabetState();
}

class _AlphabetState extends _GameState<AlphabetGame> {
  static const perRound = 5;
  final stars = _Stars(40, maxY: 0.5);
  int phase = 0; // 0 learn, 1 find, 2 done
  int learnI = 0;
  double flyStart = -1;
  var order = <int>[];
  int findI = 0;
  var choices = <int>[];
  final wiggle = [0.0, 0.0, 0.0];
  double rightAt = -1;
  final found = <int>{};
  String? pending;
  double sayAt = 0;

  List<int> get letters => [for (var k = 0; k < perRound; k++) (level % 6) * perRound + k];

  @override
  bool get finished => phase == 2;

  void sayLater(String name, double delay) {
    pending = name;
    sayAt = t + delay;
  }

  String two(int i) => i.toString().padLeft(2, '0');

  @override
  void initState() {
    super.initState();
    reset();
  }

  @override
  void reset() {
    phase = 0;
    learnI = 0;
    flyStart = -1;
    found.clear();
    rightAt = -1;
    sayLater('say${two(letters[0])}', 0.7);
  }

  void startRound() {
    final target = order[findI];
    final others = letters.where((x) => x != target).toList()..shuffle(_rnd);
    choices = [target, others[0], others[1]]..shuffle(_rnd);
    rightAt = -1;
    sayLater('ask${two(target)}', 0.5);
  }

  @override
  void tick(double dt) {
    final p = pending;
    if (p != null && t >= sayAt) {
      pending = null;
      Audio.say(p);
    }
    for (var k = 0; k < 3; k++) {
      wiggle[k] = math.max(0, wiggle[k] - dt * 2);
    }
    if (phase == 0 && flyStart >= 0 && t - flyStart > 0.9) {
      flyStart = -1;
      learnI++;
      if (learnI < perRound) {
        sayLater('say${two(letters[learnI])}', 0.3);
      } else {
        phase = 1;
        order = [...letters]..shuffle(_rnd);
        findI = 0;
        startRound();
        sayAt += 0.8;
      }
    }
    if (phase == 1 && rightAt >= 0 && t - rightAt > 1.8) {
      findI++;
      if (findI < perRound) {
        startRound();
      } else {
        phase = 2;
        sayLater('night', 0.2);
      }
    }
  }

  // Layout -------------------------------------------------------------------

  bool get wide => size.width > size.height;
  Rect get card {
    final w = wide ? math.min(size.width * 0.7, size.height * 1.2) : size.width * 0.84;
    final h = wide ? size.height * 0.56 : math.min(size.height * 0.5, w * 1.1);
    return Rect.fromCenter(center: Offset(size.width / 2, wide ? size.height * 0.45 : size.height * 0.45), width: w, height: h);
  }

  double get bedW => math.min(size.width * 0.17, u * 0.2);
  Offset bed(int k) => Offset(size.width / 2 + (k - 2) * bedW * 1.05, size.height - bedW * 0.45 - 8);
  Offset get moonPos => Offset(size.width / 2, 48);
  double get choiceR => math.min(size.width * (wide ? 0.11 : 0.14), size.height * 0.16);
  Offset choicePos(int k) => wide
      ? Offset(size.width * (0.25 + 0.25 * k), size.height * 0.45)
      : Offset(size.width * (0.22 + 0.28 * k), size.height * (0.4 + (k == 1 ? 0.12 : 0)));

  // Input --------------------------------------------------------------------

  @override
  void down(Offset p) {
    // Letters already in bed say their name again.
    final inBed = phase == 0 ? learnI : perRound;
    for (var k = 0; k < inBed; k++) {
      if ((p - bed(k)).distance < bedW * 0.5) {
        Audio.say('say${two(letters[k])}');
        return;
      }
    }
    if (phase == 0) {
      if (flyStart < 0 && learnI < perRound && card.contains(p)) {
        flyStart = t;
        pending = null;
        Audio.play('twinkle2', volume: 0.5);
      }
    } else if (phase == 1) {
      if ((p - moonPos).distance < 50) {
        Audio.say('ask${two(order[findI])}');
        return;
      }
      if (rightAt >= 0) return;
      for (var k = 0; k < 3; k++) {
        if ((p - choicePos(k)).distance > choiceR * 1.1) continue;
        if (choices[k] == order[findI]) {
          rightAt = t;
          found.add(choices[k]);
          Audio.play('chime', volume: 0.5);
          sayLater('bravo', 0.4);
        } else {
          wiggle[k] = 1;
          Audio.play('tap', volume: 0.5);
          sayLater('ask${two(order[findI])}', 0.6);
        }
        return;
      }
    }
  }

  // Painting -----------------------------------------------------------------

  void paintCard(Canvas c, BgLetter l, Rect r) {
    final rr = RRect.fromRectAndRadius(r, Radius.circular(r.shortestSide * 0.1));
    _glowAt(c, r.center, r.longestSide * 0.7, _butter, 0.12);
    c.drawRRect(rr, _fill(const Color(0xFF2A2016)));
    c.drawRRect(rr, _stroke(_butter.withValues(alpha: 0.5), math.max(2, r.shortestSide * 0.015)));
    final m = r.shortestSide;
    if (r.width > r.height * 1.2) {
      _text(c, '${l.upper}${l.lower}', r.centerLeft + Offset(r.width * 0.27, 0), m * 0.42, _cream);
      _emoji(c, l.emoji, r.center + Offset(r.width * 0.2, -r.height * 0.1), m * 0.38);
      _word(c, l, r.center + Offset(r.width * 0.2, r.height * 0.3), m * 0.11);
    } else {
      _text(c, '${l.upper}${l.lower}', r.topCenter + Offset(0, r.height * 0.24), m * 0.36, _cream);
      _emoji(c, l.emoji, r.center + Offset(0, r.height * 0.13), m * 0.3);
      _word(c, l, r.bottomCenter - Offset(0, r.height * 0.12), m * 0.1);
    }
  }

  void paintBed(Canvas c, int k, {required bool filled, bool glow = false}) {
    final o = bed(k);
    final w = bedW;
    c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: o + Offset(0, w * 0.22), width: w * 0.95, height: w * 0.3),
            Radius.circular(w * 0.1)),
        _fill(_wood));
    c.drawOval(Rect.fromCenter(center: o + Offset(0, w * 0.05), width: w * 0.8, height: w * 0.25),
        _fill(_cream.withValues(alpha: 0.18)));
    if (!filled) return;
    final l = bgLetters[letters[k]];
    if (glow) _glowAt(c, o, w * 0.6, _butter, 0.35);
    _text(c, l.upper, o - Offset(0, w * 0.12), w * 0.45, glow ? _butter : _cream.withValues(alpha: 0.85));
    _zzz(c, o + Offset(w * 0.25, -w * 0.3), w * 0.1, t + k * 0.4);
  }

  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, _fill(kBackground));
    stars.paint(c, s, t);
    _moon(c, moonPos, 26, glow: phase == 1 ? 0.3 : 0.2);
    final inBed = phase == 0 ? learnI : perRound;
    for (var k = 0; k < perRound; k++) {
      paintBed(c, k, filled: k < inBed, glow: found.contains(letters[k]) || phase == 2);
    }
    if (phase == 0 && learnI < perRound) {
      final l = bgLetters[letters[learnI]];
      var r = card;
      if (flyStart >= 0) {
        final q = math.min(1.0, (t - flyStart) / 0.9);
        final e = q * q * (3 - 2 * q);
        r = Rect.lerp(r, Rect.fromCenter(center: bed(learnI), width: bedW * 0.4, height: bedW * 0.4), e)!;
      } else {
        r = Rect.fromCenter(center: r.center + Offset(0, math.sin(t * 1.5) * 4), width: r.width, height: r.height);
      }
      paintCard(c, l, r);
    } else if (phase == 1) {
      for (var k = 0; k < 3; k++) {
        final right = rightAt >= 0 && choices[k] == order[findI];
        final fade = rightAt >= 0 && !right ? math.max(0.0, 1 - (t - rightAt) * 2) : 1.0;
        if (fade <= 0) continue;
        final o = choicePos(k) + Offset(math.sin(t * 25) * 10 * wiggle[k], math.sin(t * 1.3 + k) * 6);
        final cr = choiceR * (right ? 1 + 0.15 * math.sin(math.min(1, (t - rightAt) * 2) * math.pi) : 1);
        final col = const [_peach, _sage, _pink][k];
        _glowAt(c, o, cr * 1.8, right ? _butter : col, right ? 0.5 : 0.15 * fade);
        c.drawCircle(o, cr, _fill((right ? _butter : col).withValues(alpha: 0.25 * fade)));
        c.drawCircle(o, cr, _stroke((right ? _butter : col).withValues(alpha: 0.9 * fade), 4));
        _text(c, bgLetters[choices[k]].upper, o, cr * 1.1, _cream.withValues(alpha: fade));
      }
    } else if (phase == 2) {
      _zzz(c, moonPos + const Offset(24, -8), 14, t);
    }
  }
}
