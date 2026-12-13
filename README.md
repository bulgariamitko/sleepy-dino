# Sleepy Dino 🦕🌙

A calm bedtime app for small children (made for a 3-year-old), built with Flutter for Android and iOS.

Everything is dark and warm, with **no blue light**, slow animations, no timers and no losing.
Characters close their eyes and float little "z"s.

## What's inside

- **Colouring** – 50 dinosaurs and vehicles to fill with soft colours; colour stays inside the lines.
- **17 sleepy games** – lights off, counting sheep, bubbles, stars and dot-to-dot, fireflies, peekaboo,
  memory, shapes, fish, dinos to bed, drive home, Bulgarian alphabet (with voice), brushing teeth,
  tidying toys, picture puzzle, star piano and hatching eggs.
  When a game is finished, **↻** plays it again and **→** plays a slightly different round.
- **Goodnight stories** in English and Bulgarian.
- **For parents** (hold the gear button on the start screen):
  language, sounds and lullaby, bedtime timer with a "Goodnight" screen, evening dimming,
  app lock (Android screen pinning) and **Check for updates**.

## Install on Android

1. On the phone, open the [latest release](../../releases/latest) and download `SleepyDino.apk`.
2. Open it and allow "Install unknown apps" for your browser when Android asks.
3. Later, update from inside the app: hold the gear → **Check for updates**.

On iPhone the app has to be built and installed from a Mac with Xcode (`flutter run --release`).

## Build it yourself

```sh
flutter pub get
flutter test
flutter build apk --release
```

## Publishing an update

1. Raise `version:` in `pubspec.yaml` and `kAppVersion` in `lib/update.dart`.
2. Build the APK on the same computer (Android only accepts updates signed with the same key).
3. `gh release create v1.2.0 build/app/outputs/flutter-apk/app-release.apk#SleepyDino.apk --title "Sleepy Dino 1.2.0"`

Installed apps find the new release through the GitHub API.

## Credits

- Pictures, games and sounds were made in code for this app.
- The lullaby is the traditional tune "Twinkle, Twinkle, Little Star".
- The Bulgarian alphabet voice is AI-generated (OpenAI text-to-speech).
