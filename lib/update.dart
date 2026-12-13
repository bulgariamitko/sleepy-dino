// "Check for updates" on the parents' page (Android). New versions are
// published as GitHub releases with the APK attached; the app downloads the
// APK and hands it to Android's installer, which asks the parent to confirm.
part of 'games.dart';

/// Keep in step with `version:` in pubspec.yaml.
const kAppVersion = '1.1.0';
const kUpdateRepo = 'bulgariamitko/sleepy-dino';

/// "1.10.2" > "1.9.0".
bool isNewerVersion(String latest, String current) {
  List<int> parse(String v) =>
      v.replaceFirst(RegExp('^v'), '').split('+').first.split('.').map((x) => int.tryParse(x) ?? 0).toList();
  final a = parse(latest), b = parse(current);
  for (var i = 0; i < math.max(a.length, b.length); i++) {
    final x = i < a.length ? a[i] : 0, y = i < b.length ? b[i] : 0;
    if (x != y) return x > y;
  }
  return false;
}

class _UpdateSection extends StatefulWidget {
  const _UpdateSection();
  @override
  State<_UpdateSection> createState() => _UpdateSectionState();
}

class _UpdateSectionState extends State<_UpdateSection> {
  String? status;
  String? apkUrl, latest;
  bool busy = false;

  String tr(String en, String bg) => settings.tr(en, bg);

  Future<void> check() async {
    setState(() {
      busy = true;
      status = tr('Checking…', 'Проверка…');
      apkUrl = null;
    });
    try {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
      final req = await client.getUrl(Uri.parse('https://api.github.com/repos/$kUpdateRepo/releases/latest'));
      req.headers.set('Accept', 'application/vnd.github+json');
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      client.close();
      if (res.statusCode != 200) throw 'HTTP ${res.statusCode}';
      final json = jsonDecode(body) as Map<String, dynamic>;
      final tag = json['tag_name'] as String;
      final asset = (json['assets'] as List).cast<Map<String, dynamic>>().firstWhere(
          (a) => (a['name'] as String).endsWith('.apk'),
          orElse: () => {});
      latest = tag;
      if (isNewerVersion(tag, kAppVersion) && asset.isNotEmpty) {
        apkUrl = asset['browser_download_url'] as String;
        status = tr('New version $tag is ready.', 'Има нова версия $tag.');
      } else {
        status = tr('You have the newest version.', 'Имате най-новата версия.');
      }
    } catch (_) {
      status = tr('Could not check. Is the internet on?', 'Неуспешна проверка. Има ли интернет?');
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> install() async {
    final url = apkUrl;
    if (url == null) return;
    setState(() {
      busy = true;
      status = tr('Downloading…', 'Изтегляне…');
    });
    try {
      await _lockChannel.invokeMethod('installUpdate', {'url': url});
      status = tr('Follow the steps from Android to install.', 'Следвайте стъпките на Android за инсталиране.');
    } catch (_) {
      status = tr('Download failed. Try again later.', 'Изтеглянето не успя. Опитайте по-късно.');
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final android = defaultTargetPlatform == TargetPlatform.android;
    return _Section(
      tr('App updates', 'Обновяване'),
      note: android
          ? '${tr('Version', 'Версия')} $kAppVersion. ${status ?? ''}'
          : tr('Version $kAppVersion. On iPhone, new versions are installed from the computer.',
              'Версия $kAppVersion. На iPhone новите версии се инсталират от компютъра.'),
      child: !android
          ? const SizedBox.shrink()
          : Wrap(spacing: 12, runSpacing: 12, children: [
              _Pill(tr('Check for updates', 'Провери за нова версия'), false, busy ? () {} : check),
              if (apkUrl != null) _Pill(tr('Install $latest', 'Инсталирай $latest'), true, busy ? () {} : install),
            ]),
    );
  }
}
