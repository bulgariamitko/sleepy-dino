import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'audio.dart';
import 'games.dart';
import 'pictures.dart';
import 'settings.dart';

/// Warm, very dark background (no blue tint) – easy on the eyes at bedtime.
const Color kBackground = Color(0xFF140E08);
const Color kToolbar = Color(0xFF221810);
const Color kToolbarItem = Color(0xFF3A2A1C);
const Color kIcon = Color(0xFFE8C9A0);
const Color kOutline = Color(0xFFD9BE96);

/// Night-friendly palette: soft, muted warm colours – no blue / purple at all.
const List<Color> kPalette = [
  Color(0xFFA9C98A), // soft sage green (default)
  Color(0xFF6E9A55), // moss green
  Color(0xFFF2D58A), // butter yellow
  Color(0xFFF4AE88), // peach
  Color(0xFFE07A72), // soft coral red
  Color(0xFFF0A8B8), // soft pink
  Color(0xFFB98563), // light brown
  Color(0xFFF3E3C8), // cream (instead of white)
];
const Color kDefaultColor = Color(0xFFA9C98A);

const List<double> kBrushSizes = [8, 18, 36];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  await settings.load();
  await family.load();
  runApp(const SleepyDinoApp());
  Audio.init();
  checkForUpdatesQuietly();
}

class SleepyDinoApp extends StatelessWidget {
  const SleepyDinoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sleepy Dino',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: kBackground,
        // Warm colours only – no blue or purple anywhere in the widgets.
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFA9C98A),
          onPrimary: Color(0xFF3A2A1C),
          secondary: Color(0xFFF4AE88),
          onSecondary: Color(0xFF3A2A1C),
          tertiary: Color(0xFFF2D58A),
          surface: kBackground,
          onSurface: Color(0xFFF3E3C8),
        ),
      ),
      builder: (context, child) => BedtimeShell(child: child!),
      home: const StartPage(),
    );
  }
}

// ---------------------------------------------------------------------------
// Drawing model
// ---------------------------------------------------------------------------

enum Tool { fill, pen, rainbow, star, heart, eraser }

abstract class DrawItem {
  /// The picture part this item is kept inside (-1 = no clipping).
  int get region => -1;
  void paint(Canvas canvas);
}

/// Colouring a region of a picture (-1 = the background).
class FillAction extends DrawItem {
  FillAction(this.region, this.color);
  @override
  final int region;
  final Color color;
  @override
  void paint(Canvas canvas) {}
}

class Stroke extends DrawItem {
  Stroke({required this.color, required this.width, this.rainbow = false, this.region = -1});

  @override
  final int region;

  final Color color;
  final double width;
  final bool rainbow;
  final List<Offset> points = [];

  /// Rainbow that stays in warm hues: pink → red → orange → yellow → green and back.
  static Color warmRainbow(int i) {
    const double minHue = -30; // pink (330°)
    const double maxHue = 110; // yellow-green
    const double range = maxHue - minHue;
    final double t = (i * 4.0) % (range * 2);
    final double h = t < range ? minHue + t : maxHue - (t - range);
    return HSVColor.fromAHSV(1, (h + 360) % 360, 0.55, 0.92).toColor();
  }

  @override
  void paint(Canvas canvas) {
    if (points.isEmpty) return;
    final paint = Paint()
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;

    if (points.length == 1) {
      paint
        ..style = PaintingStyle.fill
        ..color = rainbow ? warmRainbow(0) : color;
      canvas.drawCircle(points.first, width / 2, paint);
      return;
    }

    if (rainbow) {
      for (int i = 1; i < points.length; i++) {
        paint.color = warmRainbow(i);
        canvas.drawLine(points[i - 1], points[i], paint);
      }
    } else {
      paint.color = color;
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (int i = 1; i < points.length - 1; i++) {
        final mid = (points[i] + points[i + 1]) / 2;
        path.quadraticBezierTo(points[i].dx, points[i].dy, mid.dx, mid.dy);
      }
      path.lineTo(points.last.dx, points.last.dy);
      canvas.drawPath(path, paint);
    }
  }
}

class Stamp extends DrawItem {
  Stamp(this.position, this.color, this.size, this.tool, {this.region = -1});

  @override
  final int region;

  final Offset position;
  final Color color;
  final double size;
  final Tool tool;

  @override
  void paint(Canvas canvas) {
    final paint = Paint()
      ..color = color
      ..isAntiAlias = true;
    final path = tool == Tool.star
        ? starPath(position, size)
        : heartPath(position, size);
    canvas.drawPath(path, paint);
  }
}

Path starPath(Offset c, double r) {
  final path = Path();
  const points = 5;
  final inner = r * 0.45;
  for (int i = 0; i < points * 2; i++) {
    final radius = i.isEven ? r : inner;
    final angle = -math.pi / 2 + i * math.pi / points;
    final p = c + Offset(math.cos(angle) * radius, math.sin(angle) * radius);
    i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
  }
  return path..close();
}

Path heartPath(Offset c, double r) {
  final w = r * 2;
  final x = c.dx - r;
  final y = c.dy - r * 0.85;
  return Path()
    ..moveTo(c.dx, y + w * 0.3)
    ..cubicTo(x + w * 0.5, y, x, y, x, y + w * 0.35)
    ..cubicTo(x, y + w * 0.6, x + w * 0.3, y + w * 0.75, c.dx, y + w * 0.95)
    ..cubicTo(x + w * 0.7, y + w * 0.75, x + w, y + w * 0.6, x + w, y + w * 0.35)
    ..cubicTo(x + w, y, x + w * 0.5, y, c.dx, y + w * 0.3)
    ..close();
}

class Drawing extends ChangeNotifier {
  final List<DrawItem> items = [];

  /// History of removed batches so "clear" can be undone too.
  final List<List<DrawItem>> _cleared = [];
  final List<bool> _actionIsClear = [];

  void add(DrawItem item) {
    items.add(item);
    _actionIsClear.add(false);
    notifyListeners();
  }

  void changed() => notifyListeners();

  void clear() {
    if (items.isEmpty) return;
    _cleared.add(List.of(items));
    items.clear();
    _actionIsClear.add(true);
    notifyListeners();
  }

  void undo() {
    if (_actionIsClear.isEmpty) return;
    if (_actionIsClear.removeLast()) {
      items.addAll(_cleared.removeLast());
    } else if (items.isNotEmpty) {
      items.removeLast();
    }
    notifyListeners();
  }
}

/// How a 1000x800 picture is placed inside the available space.
class PictureFit {
  PictureFit(Size size, {double margin = 0.95}) {
    scale = math.min(size.width / kPicW, size.height / kPicH) * margin;
    offset = Offset(
      (size.width - kPicW * scale) / 2,
      (size.height - kPicH * scale) / 2,
    );
  }
  late final double scale;
  late final Offset offset;

  Offset toPicture(Offset screen) => (screen - offset) / scale;
}

class PagePainter extends CustomPainter {
  PagePainter(this.drawing, this.picture, {this.outlineWidth = 7, this.margin = 0.95, this.background = true})
      : super(repaint: drawing);

  final Drawing drawing;
  final LinePicture? picture;
  final double outlineWidth;
  final double margin;
  final bool background;

  @override
  void paint(Canvas canvas, Size size) {
    final pic = picture;

    // Work out the current colour of every region.
    final fills = <int, Color>{};
    for (final item in drawing.items) {
      if (item is FillAction) fills[item.region] = item.color;
    }

    if (background) canvas.drawRect(Offset.zero & size, Paint()..color = kBackground);

    if (pic == null) {
      for (final item in drawing.items) {
        item.paint(canvas);
      }
      return;
    }

    final fit = PictureFit(size, margin: margin);
    canvas.save();
    canvas.translate(fit.offset.dx, fit.offset.dy);
    canvas.scale(fit.scale);

    final fillPaint = Paint()..isAntiAlias = true;
    for (int i = 0; i < pic.regions.length; i++) {
      final c = fills[i];
      if (c != null) canvas.drawPath(pic.regions[i], fillPaint..color = c);
    }

    // Brush strokes and stamps go between the fills and the outlines.
    // Each one stays inside the part where it started ("inside the lines"),
    // and never covers the parts drawn on top of that part.
    for (final item in drawing.items) {
      if (item is FillAction) continue;
      final r = item.region;
      if (r < 0) continue;
      canvas.save();
      canvas.clipPath(pic.regions[r]);
      canvas.clipPath(pic.outlineClips[r]);
      item.paint(canvas);
      canvas.restore();
    }

    final outline = Paint()
      ..color = kOutline
      ..style = PaintingStyle.stroke
      ..strokeWidth = outlineWidth
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    for (int i = 0; i < pic.regions.length; i++) {
      canvas.save();
      canvas.clipPath(pic.outlineClips[i]);
      canvas.drawPath(pic.regions[i], outline);
      canvas.restore();
    }
    for (final d in pic.details) {
      canvas.drawPath(d, outline);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant PagePainter old) =>
      old.drawing != drawing || old.picture != picture;
}

// ---------------------------------------------------------------------------
// Home screen: pick a picture
// ---------------------------------------------------------------------------

/// Drawings live for the whole time the app is open.
final Drawing blankDrawing = Drawing();
final Map<LinePicture, Drawing> pictureDrawings = {
  for (final p in allPictures) p: Drawing(),
};

/// First screen: three big buttons – draw, bedtime games, goodnight stories.
/// The small gear (hold for 2.5 s) opens the parents' page.
class StartPage extends StatelessWidget {
  const StartPage({super.key});

  @override
  Widget build(BuildContext context) {
    void go(Widget page) {
      Audio.play('tap');
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    }

    return PopScope(
      canPop: false, // the Back button can't close the app by accident
      child: Scaffold(
        body: SafeArea(
          child: Stack(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
              child: LayoutBuilder(builder: (context, c) {
                final wide = c.maxWidth > c.maxHeight;
                const gap = SizedBox(width: 20, height: 20);
                return Flex(
                  direction: wide ? Axis.horizontal : Axis.vertical,
                  children: [
                    Expanded(
                      child: _Tile(
                        key: const Key('start-draw'),
                        onTap: () => go(const HomePage()),
                        child: Stack(children: [
                          Positioned.fill(
                            child: CustomPaint(
                              painter:
                                  PagePainter(pictureDrawings[tRex]!, tRex, outlineWidth: 10, margin: 0.8),
                            ),
                          ),
                          const Positioned(
                            right: 12,
                            bottom: 12,
                            child: Icon(Icons.brush_rounded, size: 52, color: kIcon),
                          ),
                        ]),
                      ),
                    ),
                    gap,
                    Expanded(
                      child: _Tile(
                        key: const Key('start-games'),
                        onTap: () => go(const GamesPage()),
                        child: CustomPaint(painter: FnPainter(paintNightIcon), size: Size.infinite),
                      ),
                    ),
                    gap,
                    Expanded(
                      child: _Tile(
                        key: const Key('start-stories'),
                        onTap: () => go(const StoriesPage()),
                        child: CustomPaint(painter: FnPainter(paintStoryIcon), size: Size.infinite),
                      ),
                    ),
                  ],
                );
              }),
            ),
            Positioned(
              right: 0,
              top: 0,
              child: Stack(clipBehavior: Clip.none, children: [
                HoldButton(
                  key: const Key('parent-gear'),
                  icon: Icons.settings_rounded,
                  size: 44,
                  onDone: () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => const ParentPage())),
                ),
                // A soft glowing dot when a new version can be installed.
                ValueListenableBuilder(
                  valueListenable: updateAvailable,
                  builder: (context, info, _) => info == null
                      ? const SizedBox.shrink()
                      : const Positioned(
                          right: 6,
                          top: 6,
                          child: IgnorePointer(
                            child: DecoratedBox(
                              key: Key('update-dot'),
                              decoration: BoxDecoration(
                                color: Color(0xFFF2D58A),
                                shape: BoxShape.circle,
                                boxShadow: [BoxShadow(color: Color(0x88F2D58A), blurRadius: 10)],
                              ),
                              child: SizedBox(width: 14, height: 14),
                            ),
                          ),
                        ),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Gallery of colouring pages.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    void open(LinePicture? picture) {
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => DrawingPage(
          picture: picture,
          drawing: picture == null ? blankDrawing : pictureDrawings[picture]!,
        ),
      ));
    }

    return Scaffold(
      body: SafeArea(
        child: GridView.extent(
          maxCrossAxisExtent: 320,
          childAspectRatio: kPicW / kPicH,
          padding: const EdgeInsets.all(16),
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          children: [
            _Tile(
              onTap: () => Navigator.of(context).pop(),
              child: const Center(child: Icon(Icons.home_rounded, size: 72, color: kIcon)),
            ),
            _Tile(
              onTap: () => open(null),
              child: const Center(
                child: Icon(Icons.brush_rounded, size: 72, color: kIcon),
              ),
            ),
            for (final p in allPictures)
              _Tile(
                onTap: () => open(p),
                child: CustomPaint(
                  painter: PagePainter(pictureDrawings[p]!, p, outlineWidth: 14, margin: 0.85),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({super.key, required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Container(
          decoration: BoxDecoration(
            color: kToolbar,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: kToolbarItem, width: 3),
          ),
          child: child,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Drawing / colouring screen
// ---------------------------------------------------------------------------

class DrawingPage extends StatefulWidget {
  const DrawingPage({super.key, required this.picture, required this.drawing});

  final LinePicture? picture;
  final Drawing drawing;

  @override
  State<DrawingPage> createState() => _DrawingPageState();
}

class _DrawingPageState extends State<DrawingPage> {
  final Map<int, Stroke> _activeStrokes = {}; // multi-finger support
  Tool tool = Tool.pen;
  Color color = kDefaultColor;
  double brushSize = kBrushSizes[1];
  Size _canvasSize = Size.zero;

  Drawing get drawing => widget.drawing;
  bool get coloring => widget.picture != null;

  /// Scale between screen pixels and picture units (1 for free drawing).
  double get _scale => coloring ? PictureFit(_canvasSize).scale : 1;
  Offset _toLocal(Offset p) => coloring ? PictureFit(_canvasSize).toPicture(p) : p;

  void _down(PointerDownEvent e) {
    final pos = _toLocal(e.localPosition);
    // On a colouring page, everything stays inside the touched part.
    final region = coloring ? widget.picture!.hitTest(pos) : -1;
    if (coloring && region < 0) return; // background can't be coloured
    switch (tool) {
      case Tool.fill:
        drawing.add(FillAction(region, color));
        HapticFeedback.selectionClick();
        Audio.play('plop', volume: 0.5);
      case Tool.star:
      case Tool.heart:
        drawing.add(Stamp(pos, color, (brushSize * 1.6 + 14) / _scale, tool, region: region));
        HapticFeedback.lightImpact();
        Audio.twinkle();
      case Tool.pen:
      case Tool.rainbow:
      case Tool.eraser:
        final stroke = Stroke(
          color: tool == Tool.eraser ? kBackground : color,
          width: (tool == Tool.eraser ? brushSize * 2.2 : brushSize) / _scale,
          rainbow: tool == Tool.rainbow,
          region: region,
        )..points.add(pos);
        _activeStrokes[e.pointer] = stroke;
        drawing.add(stroke);
    }
  }

  void _move(PointerMoveEvent e) {
    final stroke = _activeStrokes[e.pointer];
    if (stroke == null) return;
    final pos = _toLocal(e.localPosition);
    if ((pos - stroke.points.last).distance * _scale < 1.5) return;
    stroke.points.add(pos);
    drawing.changed();
  }

  void _up(PointerEvent e) => _activeStrokes.remove(e.pointer);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: OrientationBuilder(
          builder: (context, orientation) {
            final landscape = orientation == Orientation.landscape;
            final canvas = Expanded(
              child: ClipRect(
                child: LayoutBuilder(builder: (context, constraints) {
                  _canvasSize = constraints.biggest;
                  return Listener(
                    onPointerDown: _down,
                    onPointerMove: _move,
                    onPointerUp: _up,
                    onPointerCancel: _up,
                    child: CustomPaint(
                      painter: PagePainter(drawing, widget.picture),
                      size: Size.infinite,
                    ),
                  );
                }),
              ),
            );
            final toolbar = _Toolbar(
              vertical: landscape,
              tools: coloring
                  ? const [Tool.pen, Tool.fill, Tool.rainbow, Tool.star, Tool.heart]
                  : const [Tool.pen, Tool.rainbow, Tool.star, Tool.heart, Tool.eraser],
              tool: tool,
              color: color,
              brushSize: brushSize,
              onTool: (t) => setState(() => tool = t),
              onColor: (c) => setState(() {
                color = c;
                if (tool == Tool.eraser) tool = Tool.pen;
              }),
              onSize: (s) => setState(() => brushSize = s),
              onUndo: drawing.undo,
              onClear: drawing.clear,
              onHome: () => Navigator.of(context).pop(),
            );
            return landscape
                ? Row(children: [canvas, toolbar])
                : Column(children: [canvas, toolbar]);
          },
        ),
      ),
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.vertical,
    required this.tools,
    required this.tool,
    required this.color,
    required this.brushSize,
    required this.onTool,
    required this.onColor,
    required this.onSize,
    required this.onUndo,
    required this.onClear,
    required this.onHome,
  });

  final bool vertical;
  final List<Tool> tools;
  final Tool tool;
  final Color color;
  final double brushSize;
  final ValueChanged<Tool> onTool;
  final ValueChanged<Color> onColor;
  final ValueChanged<double> onSize;
  final VoidCallback onUndo;
  final VoidCallback onClear;
  final VoidCallback onHome;

  Widget _toolIcon(Tool t) {
    switch (t) {
      case Tool.fill:
        return Icon(Icons.format_color_fill_rounded, color: color, size: 32);
      case Tool.pen:
        return Icon(Icons.brush_rounded, color: color, size: 30);
      case Tool.rainbow:
        return const _RainbowIcon();
      case Tool.star:
        return Icon(Icons.star_rounded, color: color, size: 32);
      case Tool.heart:
        return Icon(Icons.favorite_rounded, color: color, size: 30);
      case Tool.eraser:
        return const Icon(Icons.auto_fix_normal_rounded, color: kIcon, size: 30);
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget group(List<Widget> children) => Flex(
          direction: vertical ? Axis.vertical : Axis.horizontal,
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: children,
        );

    final colors = group([
      for (final c in kPalette)
        _ColorDot(
          color: c,
          selected: c == color && tool != Tool.eraser,
          onTap: () => onColor(c),
        ),
    ]);

    final buttons = group([
      _ToolButton(
        selected: false,
        onTap: onHome,
        child: const Icon(Icons.home_rounded, color: kIcon, size: 32),
      ),
      for (final t in tools)
        _ToolButton(
          selected: tool == t,
          onTap: () => onTool(t),
          child: _toolIcon(t),
        ),
      for (final s in kBrushSizes)
        _ToolButton(
          selected: brushSize == s,
          onTap: () => onSize(s),
          child: Container(
            width: 6 + s * 0.6,
            height: 6 + s * 0.6,
            decoration: const BoxDecoration(color: kIcon, shape: BoxShape.circle),
          ),
        ),
      _ToolButton(
        selected: false,
        onTap: onUndo,
        child: const Icon(Icons.undo_rounded, color: kIcon, size: 30),
      ),
      _ToolButton(
        selected: false,
        onTap: onClear,
        child: const Icon(Icons.delete_rounded, color: kIcon, size: 30),
      ),
    ]);

    final content = [
      Expanded(child: FittedBox(child: colors)),
      Expanded(child: FittedBox(child: buttons)),
    ];

    return Container(
      color: kToolbar,
      padding: const EdgeInsets.all(6),
      child: vertical
          ? SizedBox(width: 128, child: Row(children: content))
          : SizedBox(height: 128, child: Column(children: content)),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({required this.color, required this.selected, required this.onTap});

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 60,
        height: 60,
        alignment: Alignment.center,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: selected ? 54 : 42,
          height: selected ? 54 : 42,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? kIcon : Colors.transparent,
              width: 4,
            ),
          ),
        ),
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({required this.selected, required this.onTap, required this.child});

  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 54,
        height: 54,
        margin: const EdgeInsets.all(3),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? kToolbarItem : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? kIcon.withValues(alpha: 0.6) : Colors.transparent,
            width: 2,
          ),
        ),
        child: child,
      ),
    );
  }
}

class _RainbowIcon extends StatelessWidget {
  const _RainbowIcon();

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (rect) => LinearGradient(
        colors: [for (int i = 0; i < 36; i += 6) Stroke.warmRainbow(i)],
      ).createShader(rect),
      child: const Icon(Icons.brush_rounded, color: Colors.white, size: 30),
    );
  }
}
