import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Parent settings, saved on the phone.
class AppSettings extends ChangeNotifier {
  bool sounds = true;
  bool music = true;
  bool nightDim = true;
  int timerMinutes = 20; // 0 = off
  int alphabetLevel = 0; // which group of five letters comes next
  String lang = PlatformDispatcher.instance.locale.languageCode == 'bg' ? 'bg' : 'en';

  SharedPreferences? _prefs;

  bool get bg => lang == 'bg';
  String tr(String en, String bulgarian) => bg ? bulgarian : en;

  Future<void> load() async {
    try {
      final p = await SharedPreferences.getInstance();
      _prefs = p;
      sounds = p.getBool('sounds') ?? sounds;
      music = p.getBool('music') ?? music;
      nightDim = p.getBool('nightDim') ?? nightDim;
      timerMinutes = p.getInt('timerMinutes') ?? timerMinutes;
      lang = p.getString('lang') ?? lang;
      alphabetLevel = p.getInt('alphabetLevel') ?? alphabetLevel;
    } catch (_) {
      // Keep the defaults.
    }
    notifyListeners();
  }

  void update(void Function() change) {
    change();
    notifyListeners();
    final p = _prefs;
    if (p == null) return;
    p.setBool('sounds', sounds);
    p.setBool('music', music);
    p.setBool('nightDim', nightDim);
    p.setInt('timerMinutes', timerMinutes);
    p.setString('lang', lang);
    p.setInt('alphabetLevel', alphabetLevel);
  }
}

final settings = AppSettings();
