part of 'games.dart';

// ---------------------------------------------------------------------------
// Bedtime timer, evening dimming, goodnight screen and the parents' page.
// ---------------------------------------------------------------------------

/// Becomes true when the goodnight screen should show (bedtime timer or parent).
final goodnightNow = ValueNotifier<bool>(false);

const _lockChannel = MethodChannel('kid_drawing/lock');

/// How dark the evening overlay is: nothing before 19:00, slowly darker
/// until 21:00, then stays at the darkest until morning.
double nightDimFor(DateTime now) {
  final h = now.hour + now.minute / 60;
  if (h >= 21 || h < 6) return 0.35;
  if (h >= 19) return (h - 19) / 2 * 0.35;
  return 0;
}

/// Wraps the whole app: counts play time, dims the screen in the evening
/// and shows the goodnight screen when the bedtime timer runs out.
class BedtimeShell extends StatefulWidget {
  const BedtimeShell({super.key, required this.child});
  final Widget child;

  @override
  State<BedtimeShell> createState() => _BedtimeShellState();
}

class _BedtimeShellState extends State<BedtimeShell> with WidgetsBindingObserver {
  Timer? _timer;
  int _seconds = 0;
  int _minutes = settings.timerMinutes;
  double _dim = 0;
  bool _active = true;
  DateTime? _pausedAt;

  double get _targetDim => settings.nightDim ? nightDimFor(DateTime.now()) : 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _dim = _targetDim;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    settings.addListener(_onSettings);
    goodnightNow.addListener(_onGoodnight);
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    settings.removeListener(_onSettings);
    goodnightNow.removeListener(_onGoodnight);
    super.dispose();
  }

  void _onSettings() {
    if (settings.timerMinutes != _minutes) {
      _minutes = settings.timerMinutes;
      _seconds = 0;
    }
    setState(() => _dim = _targetDim);
  }

  void _onGoodnight() {
    if (goodnightNow.value) Audio.play('goodnight', volume: 0.6);
    Audio.sleeping = goodnightNow.value;
    Audio.syncMusic();
    setState(() {});
  }

  void _tick() {
    if (!_active) return;
    _seconds++;
    if (_minutes > 0 && !goodnightNow.value && _seconds >= _minutes * 60) goodnightNow.value = true;
    final d = _targetDim;
    if ((d - _dim).abs() > 0.005) setState(() => _dim = d);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    if (!active && _active) _pausedAt = DateTime.now();
    if (active && !_active && _pausedAt != null) {
      // A long break (e.g. overnight) starts the bedtime timer again.
      if (DateTime.now().difference(_pausedAt!).inMinutes >= 10) {
        _seconds = 0;
        goodnightNow.value = false;
      }
    }
    _active = active;
    if (active) checkForUpdatesQuietly();
    Audio.paused = !active;
    Audio.syncMusic();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        IgnorePointer(
          child: AnimatedContainer(
            duration: const Duration(seconds: 3),
            color: Colors.black.withValues(alpha: _dim),
          ),
        ),
        if (goodnightNow.value)
          GoodnightOverlay(onWake: () {
            _seconds = 0;
            goodnightNow.value = false;
          }),
      ],
    );
  }
}

/// Slowly fades in over ~20 seconds: dark sky, a sleeping moon and
/// "Goodnight!". Only a parent can close it (hold the lock for 3 seconds).
class GoodnightOverlay extends StatefulWidget {
  const GoodnightOverlay({super.key, required this.onWake});
  final VoidCallback onWake;

  @override
  State<GoodnightOverlay> createState() => _GoodnightOverlayState();
}

class _GoodnightOverlayState extends State<GoodnightOverlay> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double t = 0;
  final stars = _Stars(60, maxY: 1);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((e) => setState(() => t = e.inMicroseconds / 1e6))..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _paint(Canvas c, Size s) {
    final fade = Curves.easeInOut.transform(math.min(1.0, t / 20));
    c.drawRect(Offset.zero & s, _fill(Colors.black.withValues(alpha: 0.35 + 0.6 * fade)));
    c.saveLayer(Offset.zero & s, Paint()..color = Colors.black.withValues(alpha: fade));
    c.drawRect(Offset.zero & s, _fill(kBackground.withValues(alpha: 0.6)));
    stars.paint(c, s, t, bright: 0.8);
    final m = math.min(s.width, s.height);
    final o = Offset(s.width / 2, s.height * 0.42);
    _moon(c, o, m * 0.2, glow: 0.18);
    _zzz(c, o + Offset(m * 0.15, -m * 0.12), m * 0.07, t);
    _text(c, settings.tr('Goodnight!', 'Лека нощ!'), Offset(s.width / 2, s.height * 0.78), m * 0.09,
        _cream.withValues(alpha: 0.85));
    c.restore();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      Listener(
        behavior: HitTestBehavior.opaque,
        child: CustomPaint(painter: FnPainter(_paint)),
      ),
      Positioned(
        right: 24,
        bottom: 24,
        child: SafeArea(
          child: HoldButton(
            key: const Key('goodnight-unlock'),
            icon: Icons.lock_rounded,
            seconds: 3,
            onDone: widget.onWake,
          ),
        ),
      ),
    ]);
  }
}

/// A button that only works when held down (so a small child won't trigger it).
class HoldButton extends StatefulWidget {
  const HoldButton({super.key, required this.icon, required this.onDone, this.seconds = 2.5, this.size = 56});
  final IconData icon;
  final VoidCallback onDone;
  final double seconds;
  final double size;

  @override
  State<HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<HoldButton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: (widget.seconds * 1000).round()),
  )..addStatusListener((s) {
      if (s == AnimationStatus.completed) {
        _c.value = 0;
        widget.onDone();
      }
    });

  // The button may already be gone (e.g. the goodnight screen closed).
  void _release() {
    if (mounted) _c.value = 0;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) {
        if (mounted) _c.forward(from: 0);
      },
      onPointerUp: (_) => _release(),
      onPointerCancel: (_) => _release(),
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(fit: StackFit.expand, children: [
            CircularProgressIndicator(
              value: _c.value,
              strokeWidth: 5,
              color: _sage,
              backgroundColor: kToolbarItem.withValues(alpha: 0.6),
            ),
            Icon(widget.icon, color: kIcon.withValues(alpha: 0.45), size: widget.size * 0.5),
          ]),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Parents' page
// ---------------------------------------------------------------------------

class ParentPage extends StatelessWidget {
  const ParentPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final s = settings;
        final tr = s.tr;
        final android = defaultTargetPlatform == TargetPlatform.android;
        return Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
              children: [
                Row(children: [
                  RoundButton(icon: Icons.home_rounded, onTap: () => Navigator.of(context).pop()),
                  const SizedBox(width: 16),
                  Flexible(child: Text(tr('For parents', 'За родители'), style: _h1)),
                ]),
                _Section(
                  tr('Language', 'Език'),
                  child: _Choices<String>(
                    const {'en': 'English', 'bg': 'Български'},
                    s.lang,
                    (v) => s.update(() => s.lang = v),
                  ),
                ),
                _Section(
                  tr('Sound effects', 'Звуци'),
                  child: _OnOff(s.sounds, (v) => s.update(() => s.sounds = v)),
                ),
                _Section(
                  tr('Lullaby music', 'Приспивна музика'),
                  child: _OnOff(s.music, (v) => s.update(() => s.music = v)),
                ),
                _Section(
                  tr('Bedtime timer', 'Таймер за сън'),
                  note: tr('After this much play time a calm "Goodnight" screen slowly appears. '
                      'Hold the lock button for 3 seconds to close it.',
                      'След толкова време игра бавно се появява спокоен екран „Лека нощ“. '
                      'Задръжте бутона с катинарчето 3 секунди, за да го затворите.'),
                  child: _Choices<int>(
                    {0: tr('Off', 'Изкл.'), 10: '10 min', 15: '15 min', 20: '20 min', 30: '30 min', 45: '45 min'},
                    s.timerMinutes,
                    (v) => s.update(() => s.timerMinutes = v),
                  ),
                ),
                _Section(
                  tr('Evening dimming', 'Вечерно затъмняване'),
                  note: tr('From 19:00 the screen slowly gets darker, darkest after 21:00.',
                      'От 19:00 екранът постепенно потъмнява, най-тъмен е след 21:00.'),
                  child: _OnOff(s.nightDim, (v) => s.update(() => s.nightDim = v)),
                ),
                _Section(
                  tr('Lock the app', 'Заключване на приложението'),
                  note: android
                      ? tr('Android will ask to pin the app, so the child can\'t leave it. '
                          'To unlock: come back here and tap "Unlock", or hold Back + Overview.',
                          'Android ще попита дали да закачи приложението, така детето не може да излезе. '
                          'За отключване: върнете се тук и натиснете „Отключи“ или задръжте Назад + Последни.')
                      : tr('On iPhone use Guided Access: Settings → Accessibility → Guided Access, '
                          'then triple-click the side button inside the app.',
                          'На iPhone използвайте „Управляван достъп“: Настройки → Достъпност → '
                          'Управляван достъп, после натиснете три пъти страничния бутон в приложението.'),
                  child: android
                      ? Wrap(spacing: 12, runSpacing: 12, children: [
                          _Pill(tr('Lock', 'Заключи'), false, () => _lock('lock')),
                          _Pill(tr('Unlock', 'Отключи'), false, () => _lock('unlock')),
                        ])
                      : const SizedBox.shrink(),
                ),
                _Section(
                  tr('Goodnight screen', 'Екран „Лека нощ“'),
                  child: _Pill(tr('Show it now', 'Покажи го сега'), false, () {
                    Navigator.of(context).pop();
                    goodnightNow.value = true;
                  }),
                ),
                _Section(
                  tr('My alphabet', 'Моята азбука'),
                  note: tr('Your own words, photos and voice for the Bulgarian alphabet game.',
                      'Ваши думи, снимки и глас за играта с българската азбука.'),
                  child: _Pill(tr('Edit', 'Промени'), false, () {
                    Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AlphabetEditorPage()));
                  }),
                ),
                const _UpdateSection(),
              ],
            ),
          ),
        );
      },
    );
  }

  static Future<void> _lock(String method) async {
    try {
      await _lockChannel.invokeMethod(method);
    } catch (_) {}
  }
}

const _h1 = TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: _cream);

class _Section extends StatelessWidget {
  const _Section(this.title, {required this.child, this.note});
  final String title;
  final String? note;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: kToolbar, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: _cream)),
        if (note != null) ...[
          const SizedBox(height: 6),
          Text(note!, style: TextStyle(fontSize: 15, color: _cream.withValues(alpha: 0.65), height: 1.35)),
        ],
        const SizedBox(height: 12),
        child,
      ]),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.label, this.selected, this.onTap);
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? _sage : kToolbarItem,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(label,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: selected ? _ink : _cream)),
      ),
    );
  }
}

class _Choices<T> extends StatelessWidget {
  const _Choices(this.options, this.value, this.onPick);
  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onPick;

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 10, runSpacing: 10, children: [
      for (final e in options.entries) _Pill(e.value, e.key == value, () => onPick(e.key)),
    ]);
  }
}

class _OnOff extends StatelessWidget {
  const _OnOff(this.value, this.onChanged);
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) =>
      _Choices<bool>({true: settings.tr('On', 'Вкл.'), false: settings.tr('Off', 'Изкл.')}, value, onChanged);
}
