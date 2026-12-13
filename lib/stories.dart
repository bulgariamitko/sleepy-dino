part of 'games.dart';

// ---------------------------------------------------------------------------
// Goodnight stories: short picture pages to swipe through.
// ---------------------------------------------------------------------------

class StoryPageData {
  const StoryPageData(this.en, this.bg, this.draw);
  final String en, bg;
  final void Function(Canvas c, Size s, double t) draw;
}

class Story {
  const Story(this.key, this.pages, this.icon);
  final String key;
  final List<StoryPageData> pages;
  final void Function(Canvas c, Size s) icon;
}

final _storyStars = _Stars(50, maxY: 0.75);

void _night(Canvas c, Size s, double t) {
  c.drawRect(Offset.zero & s, _fill(kBackground));
  _storyStars.paint(c, s, t);
}

void _groundStrip(Canvas c, Size s, double from) =>
    c.drawRect(Rect.fromLTRB(0, s.height * from, s.width, s.height), _fill(_ground));

void _bedScene(Canvas c, Size s, double t) {
  final m = _m(s);
  c.drawRect(Offset.zero & s, _fill(const Color(0xFF1C140C)));
  c.drawRect(Rect.fromLTRB(0, s.height * 0.78, s.width, s.height), _fill(const Color(0xFF2A1D12)));
  final w = Rect.fromCenter(center: Offset(s.width * 0.22, s.height * 0.3), width: m * 0.42, height: m * 0.4);
  c.drawRRect(RRect.fromRectAndRadius(w.inflate(8), const Radius.circular(10)), _fill(_wood));
  c.drawRect(w, _fill(const Color(0xFF0C0805)));
  c.save();
  c.clipRect(w);
  for (var i = 0; i < 10; i++) {
    c.drawCircle(w.topLeft + Offset(w.width * ((i * 0.37) % 1), w.height * ((i * 0.61) % 1)), 1.8,
        _fill(_cream.withValues(alpha: 0.4 + 0.3 * math.sin(t + i))));
  }
  _moon(c, w.center + Offset(w.width * 0.12, -w.height * 0.08), w.width * 0.2);
  c.restore();
  c.drawLine(Offset(w.center.dx, w.top), Offset(w.center.dx, w.bottom), _stroke(_wood, 6));
  final bed = Rect.fromLTRB(s.width * 0.45, s.height * 0.5, s.width * 0.92, s.height * 0.86);
  final ds = m * 0.11;
  c.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTRB(bed.left - 8, bed.top - bed.height * 0.35, bed.right + 8, bed.bottom),
          Radius.circular(ds * 0.6)),
      _fill(_wood));
  c.drawRRect(RRect.fromRectAndRadius(bed, Radius.circular(ds * 0.4)), _fill(const Color(0xFF5A3E2A)));
  final pillow = Offset(bed.center.dx + ds * 0.4, bed.top + bed.height * 0.25);
  c.drawOval(Rect.fromCenter(center: pillow + Offset(0, ds * 0.2), width: ds * 2.4, height: ds * 1.0),
      _fill(_cream.withValues(alpha: 0.85)));
  _dino(c, pillow - _dinoHead * ds, ds, _sage, asleep: true);
  final blanket = Rect.fromLTRB(bed.left - 4, pillow.dy + ds * 0.5, bed.right + 4, bed.bottom + ds * 0.2);
  c.drawRRect(RRect.fromRectAndRadius(blanket, Radius.circular(ds * 0.5)), _fill(const Color(0xFFB8645C)));
  for (var x = blanket.left + ds * 0.7; x < blanket.right - ds * 0.4; x += ds * 1.1) {
    for (var y = blanket.top + ds * 0.5; y < blanket.bottom - ds * 0.3; y += ds * 0.9) {
      c.drawCircle(Offset(x, y), ds * 0.1, _fill(_pink.withValues(alpha: 0.5)));
    }
  }
  _zzz(c, pillow + Offset(ds * 0.8, -ds * 0.7), ds * 0.4, t);
}

final _dinoStory = Story(
  'dino',
  [
    StoryPageData('Little Dino played all day. Now he is sleepy. Yaaawn!',
        'Малкото динозавърче игра цял ден. Сега му се спи. Ааах!', (c, s, t) {
      _night(c, s, t);
      _moon(c, Offset(s.width * 0.8, s.height * 0.2), _m(s) * 0.1);
      _groundStrip(c, s, 0.78);
      _dino(c, Offset(s.width * 0.45, s.height * 0.62), _m(s) * 0.17, _sage);
    }),
    StoryPageData('Goodnight, Moon!', 'Лека нощ, Луна!', (c, s, t) {
      _night(c, s, t);
      final o = _mid(s);
      _moon(c, o, _m(s) * 0.28, glow: 0.3);
      _zzz(c, o + Offset(_m(s) * 0.2, -_m(s) * 0.2), _m(s) * 0.08, t);
    }),
    StoryPageData('Goodnight, little stars!', 'Лека нощ, звездички!', (c, s, t) {
      _night(c, s, t);
      final m = _m(s);
      const spots = [Offset(0.2, 0.3), Offset(0.5, 0.2), Offset(0.8, 0.35), Offset(0.35, 0.65), Offset(0.68, 0.7)];
      const cols = [_butter, _pink, _cream, _sage, _peach];
      for (var i = 0; i < spots.length; i++) {
        final o = Offset(spots[i].dx * s.width, spots[i].dy * s.height);
        final r = m * (0.1 + 0.015 * math.sin(t * 1.5 + i));
        _glowAt(c, o, r * 2.4, cols[i], 0.3);
        c.drawPath(_starPath(o, r), _fill(cols[i]));
        _face(c, o + Offset(0, r * 0.12), r * 0.5);
      }
    }),
    StoryPageData('Goodnight, sheep!', 'Лека нощ, овчици!', (c, s, t) {
      _night(c, s, t);
      _moon(c, Offset(s.width * 0.82, s.height * 0.2), _m(s) * 0.08);
      _groundStrip(c, s, 0.6);
      final u = _m(s) * 0.11;
      for (var i = 0; i < 3; i++) {
        final o = Offset(s.width * (0.25 + i * 0.25), s.height * 0.72);
        _sheep(c, o, u, asleep: true, legs: false);
        _zzz(c, o + Offset(u * 1.1, -u * 0.7), u * 0.35, t + i * 0.4);
      }
    }),
    StoryPageData('Goodnight, little fish!', 'Лека нощ, рибки!', (c, s, t) {
      c.drawRect(
          Offset.zero & s,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF17110A), Color(0xFF2A1F12)],
            ).createShader(Offset.zero & s));
      c.drawRect(Rect.fromLTRB(0, s.height * 0.9, s.width, s.height), _fill(const Color(0xFF3A2C1C)));
      for (var i = 0; i < 6; i++) {
        final x = s.width * (0.08 + i * 0.17);
        final sway = math.sin(t * 0.8 + i) * 14;
        c.drawPath(
            Path()
              ..moveTo(x, s.height * 0.92)
              ..quadraticBezierTo(x - sway, s.height * 0.75, x + sway, s.height * 0.6),
            _stroke((i.isEven ? _moss : _sage).withValues(alpha: 0.7), 9));
      }
      final m = _m(s);
      const fish = [(0.3, 0.35, _peach), (0.65, 0.5, _pink), (0.4, 0.7, _butter)];
      for (final (x, y, col) in fish) {
        _fish(c, Offset(s.width * x, s.height * y + math.sin(t + x * 9) * 6), m * 0.09, col,
            wag: math.sin(t * 2 + x * 9) * 0.1, asleep: true);
      }
    }),
    StoryPageData('Goodnight, fireflies!', 'Лека нощ, светулки!', (c, s, t) {
      _night(c, s, t);
      _groundStrip(c, s, 0.88);
      final m = _m(s);
      final jar = Rect.fromCenter(center: Offset(s.width / 2, s.height * 0.6), width: m * 0.36, height: m * 0.46);
      _jar(c, jar, 1);
      for (var i = 0; i < 6; i++) {
        _firefly(c, jar.topLeft + Offset(jar.width * (0.25 + (i * 0.37) % 0.5), jar.height * (0.3 + (i * 0.23) % 0.6)),
            m * 0.016, 0.6 + 0.4 * math.sin(t * 2 + i));
      }
      _face(c, jar.center + Offset(0, jar.height * 0.12), jar.width * 0.4);
      for (var i = 0; i < 3; i++) {
        _firefly(c, Offset(s.width * (0.2 + i * 0.3) + math.sin(t + i) * 20, s.height * 0.2 + math.cos(t * 0.7 + i) * 15),
            m * 0.016, 0.7);
      }
    }),
    StoryPageData('Goodnight, owl!', 'Лека нощ, бухалче!', (c, s, t) {
      _night(c, s, t);
      final m = _m(s);
      _moon(c, Offset(s.width * 0.8, s.height * 0.22), m * 0.1);
      c.drawLine(Offset(0, s.height * 0.68), Offset(s.width * 0.7, s.height * 0.62), _stroke(_wood, m * 0.04));
      final o = Offset(s.width * 0.42, s.height * 0.63 - m * 0.2);
      _critter(c, 5, o, m * 0.16);
      _zzz(c, o + Offset(m * 0.14, -m * 0.15), m * 0.06, t);
    }),
    StoryPageData('Little Dino is in bed. Sweet dreams, Little Dino!',
        'Динозавърчето е в леглото. Сладки сънища, динозавърче!', _bedScene),
  ],
  (c, s) => _bedScene(c, s, 0.3),
);

Drawing _coloured(LinePicture p) {
  const cols = [_peach, _butter, _sage, _coral, _pink, _brown, _cream];
  final d = Drawing();
  for (var r = 0; r < p.regions.length; r++) {
    d.add(FillAction(r, cols[r % cols.length]));
  }
  return d;
}

StoryPageData _machine(LinePicture p, String en, String bg) {
  final drawing = _coloured(p);
  return StoryPageData(en, bg, (c, s, t) {
    _night(c, s, t);
    final m = _m(s);
    final r = Rect.fromCenter(center: Offset(s.width / 2, s.height * 0.55), width: s.width * 0.8, height: s.height * 0.75);
    c.save();
    c.translate(r.left, r.top);
    c.clipRRect(RRect.fromRectAndRadius(Offset.zero & r.size, const Radius.circular(24)));
    PagePainter(drawing, p, outlineWidth: 6, margin: 0.9).paint(c, r.size);
    c.restore();
    _moon(c, Offset(s.width * 0.88, s.height * 0.12), m * 0.07);
    _zzz(c, r.topRight + Offset(-m * 0.15, m * 0.12), m * 0.06, t);
  });
}

final _machineStory = Story(
  'machines',
  [
    _machine(car, 'It is getting dark. The machines are tired.', 'Стъмва се. Машинките са уморени.'),
    _machine(digger, 'The digger dug all day. Goodnight, digger!', 'Багерът копа цял ден. Лека нощ, багер!'),
    _machine(fireTruck, 'The fire truck is back at the station. Goodnight, fire truck!',
        'Пожарната се прибра в депото. Лека нощ, пожарна!'),
    _machine(bus, 'The bus took everyone home. Goodnight, bus!', 'Автобусът откара всички вкъщи. Лека нощ, автобус!'),
    _machine(tractor, 'The tractor finished in the field. Goodnight, tractor!',
        'Тракторът свърши работа на полето. Лека нощ, трактор!'),
    _machine(train, 'The train is resting at the station. Goodnight, train!',
        'Влакчето почива на гарата. Лека нощ, влакче!'),
    _machine(rocket, 'The rocket flew to the Moon and back. Goodnight, rocket!',
        'Ракетата отлетя до Луната и обратно. Лека нощ, ракета!'),
    StoryPageData('All the machines are asleep. Now it is your turn. Goodnight!',
        'Всички машинки спят. Сега е твой ред. Лека нощ!', (c, s, t) {
      _night(c, s, t);
      final o = _mid(s);
      _moon(c, o, _m(s) * 0.25, glow: 0.3);
      _zzz(c, o + Offset(_m(s) * 0.18, -_m(s) * 0.18), _m(s) * 0.07, t);
    }),
  ],
  (c, s) {
    final d = _coloured(digger);
    final r = Rect.fromCenter(center: _mid(s), width: s.width * 0.9, height: s.height * 0.85);
    c.save();
    c.translate(r.left, r.top);
    PagePainter(d, digger, outlineWidth: 8, margin: 0.9).paint(c, r.size);
    c.restore();
    _moon(c, Offset(s.width * 0.85, s.height * 0.18), _m(s) * 0.1);
  },
);

final List<Story> allStories = [_dinoStory, _machineStory];

/// Picture for the "Stories" button on the start page: an open book and the moon.
void paintStoryIcon(Canvas c, Size s) {
  final m = _m(s), o = _mid(s) + Offset(0, _m(s) * 0.12);
  for (final side in [-1.0, 1.0]) {
    final page = Path()
      ..moveTo(o.dx, o.dy - m * 0.12)
      ..quadraticBezierTo(o.dx + side * m * 0.18, o.dy - m * 0.2, o.dx + side * m * 0.38, o.dy - m * 0.14)
      ..lineTo(o.dx + side * m * 0.38, o.dy + m * 0.18)
      ..quadraticBezierTo(o.dx + side * m * 0.18, o.dy + m * 0.12, o.dx, o.dy + m * 0.2)
      ..close();
    c.drawPath(page, _fill(Color.lerp(_cream, _brown, side < 0 ? 0.15 : 0.3)!));
    for (var i = 0; i < 3; i++) {
      final y = o.dy - m * 0.05 + i * m * 0.07;
      c.drawLine(Offset(o.dx + side * m * 0.08, y), Offset(o.dx + side * m * 0.3, y - m * 0.01),
          _stroke(_brown.withValues(alpha: 0.6), 3));
    }
  }
  _moon(c, o + Offset(0, -m * 0.38), m * 0.12);
}

class StoriesPage extends StatelessWidget {
  const StoriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: GridView.extent(
          maxCrossAxisExtent: 360,
          childAspectRatio: 1.25,
          padding: const EdgeInsets.all(16),
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          children: [
            _GameTile(
              onTap: () => Navigator.of(context).pop(),
              child: const Center(child: Icon(Icons.home_rounded, size: 72, color: kIcon)),
            ),
            for (final st in allStories)
              _GameTile(
                key: Key('story-${st.key}'),
                onTap: () {
                  Audio.play('tap');
                  Navigator.of(context).push(MaterialPageRoute(builder: (_) => StoryScreen(story: st)));
                },
                child: CustomPaint(painter: FnPainter(st.icon)),
              ),
          ],
        ),
      ),
    );
  }
}

class StoryScreen extends StatefulWidget {
  const StoryScreen({super.key, required this.story});
  final Story story;

  @override
  State<StoryScreen> createState() => _StoryScreenState();
}

class _StoryScreenState extends State<StoryScreen> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _controller = PageController();
  double t = 0;
  int page = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((e) => setState(() => t = e.inMicroseconds / 1e6))..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _go(int delta) {
    final p = page + delta;
    if (p < 0 || p >= widget.story.pages.length) return;
    _controller.animateToPage(p, duration: const Duration(milliseconds: 700), curve: Curves.easeInOut);
  }

  @override
  Widget build(BuildContext context) {
    final pages = widget.story.pages;
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: Stack(children: [
              PageView.builder(
                controller: _controller,
                itemCount: pages.length,
                onPageChanged: (i) {
                  setState(() => page = i);
                  Audio.play('page', volume: 0.5);
                },
                itemBuilder: (context, i) => CustomPaint(
                  size: Size.infinite,
                  painter: FnPainter((c, s) => pages[i].draw(c, s, t)),
                ),
              ),
              Positioned(
                left: 10,
                top: 10,
                child: RoundButton(icon: Icons.home_rounded, onTap: () => Navigator.of(context).pop()),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Row(children: [
              Opacity(
                opacity: page > 0 ? 1 : 0.25,
                child: RoundButton(icon: Icons.arrow_back_rounded, onTap: () => _go(-1)),
              ),
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(color: kToolbar, borderRadius: BorderRadius.circular(20)),
                  child: Text(
                    settings.bg ? pages[page].bg : pages[page].en,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 22, height: 1.3, color: _cream, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              Opacity(
                opacity: page < pages.length - 1 ? 1 : 0.25,
                child: RoundButton(icon: Icons.arrow_forward_rounded, onTap: () => _go(1)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
