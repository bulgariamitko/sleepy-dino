import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sleepy_dino/games.dart';
import 'package:sleepy_dino/main.dart';
import 'package:sleepy_dino/pictures.dart';
import 'package:sleepy_dino/settings.dart';

void main() {
  for (final size in const [Size(390, 844), Size(844, 390), Size(1024, 1366)]) {
    testWidgets('home, colouring and free drawing at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const SleepyDinoApp());
      expect(find.byType(StartPage), findsOneWidget);
      await tester.tap(find.byKey(const Key('start-draw')));
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsOneWidget);

      // Open the first picture (T-Rex) and tap in the middle to fill something.
      await tester.tap(find.byWidgetPredicate((w) =>
          w is CustomPaint && w.painter is PagePainter && (w.painter as PagePainter).picture == tRex));
      await tester.pumpAndSettle();
      final page = tester.widget<DrawingPage>(find.byType(DrawingPage));
      expect(page.picture, tRex);
      final canvas = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is PagePainter).last;
      // Default tool is the brush: dragging adds a stroke.
      await tester.dragFrom(tester.getCenter(canvas), const Offset(40, 20));
      await tester.pump();
      expect(page.drawing.items.whereType<Stroke>().length, 1);
      expect(page.drawing.items.single.region, greaterThanOrEqualTo(0));
      // A stroke started on the background is ignored.
      await tester.dragFrom(tester.getTopLeft(canvas) + const Offset(2, 2), const Offset(40, 20));
      await tester.pump();
      expect(page.drawing.items.length, 1);
      // Switch to fill: tapping the body fills it, tapping the sky does nothing.
      await tester.tap(find.byIcon(Icons.format_color_fill_rounded));
      await tester.pump();
      await tester.tapAt(tester.getCenter(canvas));
      await tester.tapAt(tester.getTopLeft(canvas) + const Offset(2, 2));
      await tester.pump();
      expect(page.drawing.items.whereType<FillAction>().length, 1);
      page.drawing.undo();
      page.drawing.undo();
      expect(page.drawing.items, isEmpty);

      // Back home and into free drawing.
      await tester.tap(find.byIcon(Icons.home_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.brush_rounded).first);
      await tester.pumpAndSettle();
      await tester.dragFrom(const Offset(100, 100), const Offset(60, 40));
      await tester.pump();
    });
  }

  for (final size in const [Size(390, 844), Size(844, 390)]) {
    testWidgets('all games open and react to touches at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const SleepyDinoApp());
      await tester.tap(find.byKey(const Key('start-games')));
      await tester.pumpAndSettle();
      expect(allGames.length, 17);
      for (final g in allGames) {
        final tile = find.byKey(Key('game-${g.name}'));
        await tester.scrollUntilVisible(tile, 100);
        await tester.tap(tile);
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        final c = Offset(size.width / 2, size.height / 2);
        for (final p in [c, c * 0.6, c * 1.4, Offset(size.width * 0.25, size.height * 0.8)]) {
          await tester.tapAt(p);
          await tester.pump(const Duration(milliseconds: 100));
        }
        await tester.dragFrom(Offset(size.width * 0.2, size.height * 0.8), Offset(size.width * 0.5, -size.height * 0.4));
        for (var i = 0; i < 30; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        await tester.tap(find.byIcon(Icons.refresh_rounded));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tap(find.byIcon(Icons.home_rounded));
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump(const Duration(milliseconds: 600));
        expect(find.byType(GamesPage), findsOneWidget);
      }
    });
  }

  testWidgets('finishing a game offers again and next', (tester) async {
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SleepyDinoApp());
    await tester.tap(find.byKey(const Key('start-games')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('game-Sheep')));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const Key('game-next')), findsNothing);
    // Ten sheep jump over the fence.
    for (var i = 0; i < 10; i++) {
      await tester.tapAt(const Offset(400, 200));
      for (var k = 0; k < 44; k++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }
    for (var k = 0; k < 50; k++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byKey(const Key('game-next')), findsOneWidget);
    expect(find.byKey(const Key('game-again')), findsOneWidget);
    await tester.tap(find.byKey(const Key('game-next')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const Key('game-next')), findsNothing);
    // Round two only needs five sheep.
    for (var i = 0; i < 5; i++) {
      await tester.tapAt(const Offset(400, 200));
      for (var k = 0; k < 44; k++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }
    for (var k = 0; k < 50; k++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byKey(const Key('game-next')), findsOneWidget);
  });

  testWidgets('every game can go through several rounds', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final g in allGames) {
      await tester.pumpWidget(MaterialApp(home: g.builder()));
      await tester.pump(const Duration(milliseconds: 200));
      final state = tester.state(find.byWidget(tester.widget(find.byType(g.builder().runtimeType))));
      for (var r = 0; r < 7; r++) {
        (state as dynamic).restart(next: true);
        await tester.pump(const Duration(milliseconds: 100));
        await tester.tapAt(const Offset(195, 420));
        await tester.dragFrom(const Offset(100, 600), const Offset(150, -250));
        await tester.pump(const Duration(milliseconds: 300));
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a new version shows a dot on the gear and an install button', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(() => updateAvailable.value = null);
    expect(isNewerVersion('v1.2.0', '1.1.0'), isTrue);
    expect(isNewerVersion('v1.1.0', '1.1.0'), isFalse);
    expect(isNewerVersion('v1.10.0', '1.9.3'), isTrue);
    await tester.pumpWidget(const SleepyDinoApp());
    expect(find.byKey(const Key('update-dot')), findsNothing);
    updateAvailable.value = const UpdateInfo('v9.0.0', 'https://example.com/a.apk');
    await tester.pump();
    expect(find.byKey(const Key('update-dot')), findsOneWidget);
    final g = await tester.startGesture(tester.getCenter(find.byKey(const Key('parent-gear'))));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 3));
    await g.up();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Install v9.0.0'), 200);
    expect(find.text('Install v9.0.0'), findsOneWidget);
  });

  testWidgets('family alphabet: paste a list, edit a letter, play the game', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(family.letters.clear);
    final n = family.importText('А - баба Ана 👵\nб като дядо Борис\nЬ – магьосник 🧙\nбла\n\nЯ: Ясен');
    expect(n, 3 + 1);
    expect(family.letters[0]!.word, 'баба Ана');
    expect(family.letters[0]!.emoji, '👵');
    expect(family.letters[1]!.word, 'дядо Борис');
    expect(family.letters[27]!.word, 'магьосник');
    expect(family.letters[29]!.word, 'Ясен');
    expect(family.active(2), isNull);
    // The editor shows the words and lets you change one.
    await tester.pumpWidget(const MaterialApp(home: AlphabetEditorPage()));
    await tester.scrollUntilVisible(find.text('баба Ана'), 200, scrollable: find.byType(Scrollable).first);
    await tester.scrollUntilVisible(find.byKey(const Key('family-word-1')), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.enterText(find.byKey(const Key('family-word-1')), 'дядо Борис 2');
    expect(family.letters[1]!.word, 'дядо Борис 2');
    // The game uses the family words.
    await tester.pumpWidget(const MaterialApp(home: AlphabetGame()));
    for (var k = 0; k < 10; k++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.tapAt(const Offset(195, 380));
    for (var k = 0; k < 30; k++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the alphabet starts where it stopped last time', (tester) async {
    addTearDown(() => settings.alphabetLevel = 0);
    settings.alphabetLevel = 2;
    await tester.pumpWidget(const MaterialApp(home: AlphabetGame()));
    final st = tester.state(find.byType(AlphabetGame)) as dynamic;
    expect(st.level, 2);
    expect((st.letters as List<int>).first, 10); // К
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('goodnight stories can be read page by page', (tester) async {
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SleepyDinoApp());
    await tester.tap(find.byKey(const Key('start-stories')));
    await tester.pumpAndSettle();
    for (final story in allStories) {
      await tester.tap(find.byKey(Key('story-${story.key}')));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      for (var i = 0; i < story.pages.length + 1; i++) {
        await tester.tap(find.byIcon(Icons.arrow_forward_rounded));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump(const Duration(seconds: 1));
      }
      expect(find.text(story.pages.last.en), findsOneWidget);
      await tester.tap(find.byIcon(Icons.home_rounded));
      await tester.pump(const Duration(seconds: 1));
    }
  });

  testWidgets('parent page: hold the gear, change settings, goodnight screen', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(() => settings.lang = 'en');
    await tester.pumpWidget(const SleepyDinoApp());
    // A short tap on the gear does nothing.
    await tester.tap(find.byKey(const Key('parent-gear')));
    await tester.pumpAndSettle();
    expect(find.byType(ParentPage), findsNothing);
    // Holding it opens the parents' page.
    final g = await tester.startGesture(tester.getCenter(find.byKey(const Key('parent-gear'))));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 3));
    await g.up();
    await tester.pumpAndSettle();
    expect(find.byType(ParentPage), findsOneWidget);
    await tester.tap(find.text('Български'));
    await tester.pump();
    expect(settings.lang, 'bg');
    await tester.scrollUntilVisible(find.text('Покажи го сега'), 200);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Покажи го сега'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(GoodnightOverlay), findsOneWidget);
    // Children's taps don't go through; holding the lock closes it.
    final h = await tester.startGesture(tester.getCenter(find.byKey(const Key('goodnight-unlock'))));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(GoodnightOverlay), findsOneWidget); // not yet
    await tester.pump(const Duration(seconds: 3));
    await h.up();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(GoodnightOverlay), findsNothing);
  });

  test('evening dimming follows the clock', () {
    expect(nightDimFor(DateTime(2026, 1, 1, 15)), 0);
    expect(nightDimFor(DateTime(2026, 1, 1, 20)), closeTo(0.175, 0.001));
    expect(nightDimFor(DateTime(2026, 1, 1, 23)), 0.35);
    expect(nightDimFor(DateTime(2026, 1, 1, 3)), 0.35);
  });

  test('50 pictures, hit test finds regions', () {
    expect(allPictures.length, 50);
    for (final p in allPictures) {
      expect(p.outlineClips.length, p.regions.length);
    }
    expect(tRex.hitTest(const Offset(790, 295)), tRex.regions.length - 1); // eye
    expect(tRex.hitTest(const Offset(500, 30)), -1); // sky
  });
}
