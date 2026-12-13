// "My alphabet": each family can give every letter its own word (grandma's
// name, a favourite toy...), a photo and a recording of their own voice.
// Everything is saved only on this phone.
part of 'games.dart';

class FamilyLetter {
  FamilyLetter({this.word = '', this.emoji = '', this.photo, this.voice});
  String word, emoji;
  String? photo, voice;

  bool get isEmpty => word.trim().isEmpty && photo == null && voice == null;

  Map<String, dynamic> toJson() => {'word': word, 'emoji': emoji, 'photo': photo, 'voice': voice};
  factory FamilyLetter.fromJson(Map<String, dynamic> j) => FamilyLetter(
      word: j['word'] as String? ?? '',
      emoji: j['emoji'] as String? ?? '',
      photo: j['photo'] as String?,
      voice: j['voice'] as String?);
}

class FamilyAlphabet extends ChangeNotifier {
  bool enabled = true;
  final Map<int, FamilyLetter> letters = {};
  SharedPreferences? _prefs;

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      _prefs = p;
      final raw = p.getString('familyAlphabet');
      if (raw != null) {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        enabled = j['enabled'] as bool? ?? true;
        final ls = j['letters'] as Map<String, dynamic>? ?? {};
        letters
          ..clear()
          ..addAll({for (final e in ls.entries) int.parse(e.key): FamilyLetter.fromJson(e.value as Map<String, dynamic>)});
      }
    } catch (_) {}
    notifyListeners();
  }

  void save() {
    notifyListeners();
    letters.removeWhere((_, l) => l.isEmpty && l.emoji.isEmpty);
    _prefs?.setString(
        'familyAlphabet',
        jsonEncode({
          'enabled': enabled,
          'letters': {for (final e in letters.entries) '${e.key}': e.value.toJson()},
        }));
  }

  FamilyLetter of(int i) => letters.putIfAbsent(i, FamilyLetter.new);

  /// The family's version of letter [i], if they made one and it is switched on.
  FamilyLetter? active(int i) {
    final l = letters[i];
    return enabled && l != null && !l.isEmpty ? l : null;
  }

  Future<Directory> folder() async {
    final d = Directory('${(await getApplicationDocumentsDirectory()).path}/alphabet');
    if (!d.existsSync()) d.createSync(recursive: true);
    return d;
  }

  /// Reads lines like "Б - дядо Борис 👴" or "Б като дядо Борис".
  /// Returns how many letters were filled in.
  int importText(String text) {
    var n = 0;
    for (var line in text.split('\n')) {
      line = line.trim();
      if (line.isEmpty) continue;
      final first = line.substring(0, 1).toUpperCase();
      final i = bgLetters.indexWhere((l) => l.upper == first);
      if (i < 0 || (line.length > 1 && !RegExp(r'[\s\-–—:.,=]').hasMatch(line[1]))) continue;
      var rest = line.substring(1).trim().replaceFirst(RegExp(r'^[-–—:.,=]+'), '').trim();
      rest = rest.replaceFirst(RegExp(r'^(като|kato)\s+', caseSensitive: false), '').trim();
      // Emoji at the end of the line.
      final runes = rest.runes.toList();
      var cut = runes.length;
      while (cut > 0 && (runes[cut - 1] >= 0x2190 || runes[cut - 1] == 0x200D || runes[cut - 1] == 0x20)) {
        cut--;
      }
      final word = String.fromCharCodes(runes.take(cut)).trim();
      final emoji = String.fromCharCodes(runes.skip(cut)).trim();
      if (word.isEmpty && emoji.isEmpty) continue;
      final l = of(i);
      if (word.isNotEmpty) l.word = word;
      if (emoji.isNotEmpty) l.emoji = emoji;
      n++;
    }
    save();
    return n;
  }
}

final family = FamilyAlphabet();

// ---------------------------------------------------------------------------
// Editor on the parents' page
// ---------------------------------------------------------------------------

class AlphabetEditorPage extends StatefulWidget {
  const AlphabetEditorPage({super.key});
  @override
  State<AlphabetEditorPage> createState() => _AlphabetEditorState();
}

class _AlphabetEditorState extends State<AlphabetEditorPage> {
  final words = List.generate(bgLetters.length, (i) => TextEditingController(text: family.letters[i]?.word ?? ''));
  final emojis = List.generate(bgLetters.length, (i) => TextEditingController(text: family.letters[i]?.emoji ?? ''));
  AudioRecorder? recorder;
  int? recording;

  String tr(String en, String bg) => settings.tr(en, bg);

  @override
  void dispose() {
    for (final c in [...words, ...emojis]) {
      c.dispose();
    }
    recorder?.dispose();
    if (recording != null) {
      Audio.paused = false;
      Audio.syncMusic();
    }
    super.dispose();
  }

  void _delete(String? path) {
    if (path == null) return;
    try {
      File(path).deleteSync();
    } catch (_) {}
  }

  Future<void> pickPhoto(int i, ImageSource source) async {
    try {
      final x = await ImagePicker().pickImage(source: source, maxWidth: 900, maxHeight: 900, imageQuality: 85);
      if (x == null) return;
      final dir = await family.folder();
      final path = '${dir.path}/photo_${i}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await File(x.path).copy(path);
      final l = family.of(i);
      _delete(l.photo);
      l.photo = path;
      family.save();
      setState(() {});
    } catch (_) {
      _snack(tr('Could not get the photo.', 'Снимката не можа да се вземе.'));
    }
  }

  Future<void> toggleRecord(int i) async {
    try {
      final rec = recorder ??= AudioRecorder();
      if (recording == i) {
        final path = await rec.stop();
        recording = null;
        Audio.paused = false;
        Audio.syncMusic();
        if (path != null) {
          final l = family.of(i);
          if (l.voice != path) _delete(l.voice);
          l.voice = path;
          family.save();
          Audio.sayFile(path, force: true);
        }
      } else {
        if (recording != null) await rec.stop();
        if (!await rec.hasPermission()) {
          _snack(tr('Please allow the microphone.', 'Моля, разрешете микрофона.'));
          return;
        }
        // Quiet the lullaby so it isn't recorded too.
        Audio.paused = true;
        Audio.syncMusic();
        final dir = await family.folder();
        await rec.start(const RecordConfig(encoder: AudioEncoder.aacLc, numChannels: 1),
            path: '${dir.path}/voice_${i}_${DateTime.now().millisecondsSinceEpoch}.m4a');
        recording = i;
      }
    } catch (_) {
      recording = null;
      _snack(tr('Recording did not work.', 'Записът не успя.'));
    }
    if (mounted) setState(() {});
  }

  void play(int i) {
    final l = family.letters[i];
    final v = l?.voice;
    if (v != null) {
      Audio.sayFile(v, force: true);
    } else if (l != null && l.word.trim().isNotEmpty) {
      Audio.speakBg('${bgLetters[i].sound}... ${l.word}', force: true).then((ok) {
        if (!ok) {
          _snack(tr('This phone has no Bulgarian voice – please record your own.',
              'Телефонът няма български глас – запишете своя.'));
        }
      });
    }
  }

  void clear(int i) {
    final l = family.letters.remove(i);
    _delete(l?.photo);
    _delete(l?.voice);
    words[i].clear();
    emojis[i].clear();
    family.save();
    setState(() {});
  }

  void _snack(String s) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  }

  Future<void> pasteList() async {
    final ctl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kToolbar,
        title: Text(tr('Paste a list', 'Поставете списък'), style: const TextStyle(color: _cream)),
        content: SizedBox(
          width: 420,
          child: TextField(
            controller: ctl,
            maxLines: 12,
            style: const TextStyle(color: _cream),
            decoration: InputDecoration(
              hintText: 'А - баба Ана 👵\nБ - дядо Борис 👴\n...',
              hintStyle: TextStyle(color: _cream.withValues(alpha: 0.4)),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Cancel', 'Отказ'))),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('Add', 'Добави'))),
        ],
      ),
    );
    if (ok != true) return;
    final n = family.importText(ctl.text);
    for (var i = 0; i < bgLetters.length; i++) {
      words[i].text = family.letters[i]?.word ?? '';
      emojis[i].text = family.letters[i]?.emoji ?? '';
    }
    setState(() {});
    _snack(tr('$n letters filled in.', 'Попълнени букви: $n.'));
  }

  Widget letterRow(int i) {
    final l = family.letters[i];
    final photo = l?.photo;
    final isRec = recording == i;
    Widget icon(IconData ic, VoidCallback f, {Color color = kIcon, String? key}) =>
        IconButton(key: key == null ? null : Key(key), onPressed: f, icon: Icon(ic, color: color, size: 28));
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 6),
      decoration: BoxDecoration(color: kToolbar, borderRadius: BorderRadius.circular(18)),
      child: Column(children: [
        Row(children: [
          SizedBox(
            width: 52,
            child: Text('${bgLetters[i].upper}${bgLetters[i].lower}',
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: _butter)),
          ),
          Expanded(
            child: TextField(
              key: Key('family-word-$i'),
              controller: words[i],
              style: const TextStyle(fontSize: 19, color: _cream),
              decoration: InputDecoration(
                hintText: bgLetters[i].word,
                hintStyle: TextStyle(color: _cream.withValues(alpha: 0.3)),
                isDense: true,
              ),
              onChanged: (v) {
                family.of(i).word = v;
                family.save();
              },
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 48,
            child: TextField(
              controller: emojis[i],
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 22),
              decoration: InputDecoration(
                hintText: bgLetters[i].emoji,
                hintStyle: const TextStyle(color: Color(0x55F3E3C8)),
                isDense: true,
              ),
              onChanged: (v) {
                family.of(i).emoji = v.trim();
                family.save();
              },
            ),
          ),
          if (photo != null)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: CircleAvatar(radius: 22, backgroundImage: FileImage(File(photo))),
            ),
        ]),
        Row(children: [
          icon(Icons.photo_library_rounded, () => pickPhoto(i, ImageSource.gallery)),
          icon(Icons.photo_camera_rounded, () => pickPhoto(i, ImageSource.camera)),
          icon(isRec ? Icons.stop_circle_rounded : Icons.mic_rounded, () => toggleRecord(i),
              color: isRec ? _coral : kIcon, key: 'family-mic-$i'),
          if (l != null && (l.voice != null || l.word.trim().isNotEmpty)) icon(Icons.play_arrow_rounded, () => play(i)),
          const Spacer(),
          if (l != null) icon(Icons.delete_outline_rounded, () => clear(i), color: _cream.withValues(alpha: 0.5)),
        ]),
        if (isRec)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
                tr('Recording… say for example "${bgLetters[i].sound}… ${l?.word.isNotEmpty == true ? l!.word : bgLetters[i].word}", then tap stop.',
                    'Записва… кажете например „${bgLetters[i].sound}… ${l?.word.isNotEmpty == true ? l!.word : bgLetters[i].word}“ и натиснете стоп.'),
                style: const TextStyle(color: _coral, fontSize: 15)),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
          children: [
            Row(children: [
              RoundButton(icon: Icons.arrow_back_rounded, onTap: () => Navigator.of(context).pop()),
              const SizedBox(width: 16),
              Flexible(child: Text(tr('My alphabet', 'Моята азбука'), style: _h1)),
            ]),
            _Section(
              tr('Use my alphabet', 'Използвай моята азбука'),
              note: tr(
                  'Give letters your own words – family names work great: "Б – дядо Борис". '
                  'Add a photo and record your voice. Empty letters keep the normal pictures. '
                  'Everything stays only on this phone.',
                  'Дайте на буквите свои думи – имената на близките са чудесни: „Б – дядо Борис“. '
                  'Добавете снимка и запишете гласа си. Празните букви остават с обичайните картинки. '
                  'Всичко остава само на този телефон.'),
              child: _OnOff(family.enabled, (v) {
                family.enabled = v;
                family.save();
                setState(() {});
              }),
            ),
            _Section(
              tr('Fill in many at once', 'Попълнете наведнъж'),
              note: tr('One letter per line, for example: Б - дядо Борис 👴',
                  'По една буква на ред, например: Б - дядо Борис 👴'),
              child: _Pill(tr('Paste a list', 'Поставете списък'), false, pasteList),
            ),
            for (var i = 0; i < bgLetters.length; i++) letterRow(i),
          ],
        ),
      ),
    );
  }
}
