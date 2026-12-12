// Phone screenshots of the app, drawn by Flutter's own renderer with the real fonts, photos and content.
// Run: flutter test test/screenshots_test.dart --dart-define=SHOTS=/path/to/folder
// Without SHOTS the test still builds every screen and checks it draws without errors.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:soi/audio/engine.dart';
import 'package:soi/data/content.dart';
import 'package:soi/data/downloads.dart';
import 'package:soi/data/issue.dart';
import 'package:soi/data/store.dart';
import 'package:soi/main.dart';
import 'package:soi/app/nav.dart';
import 'package:soi/audio/full_player.dart';
import 'package:soi/audio/sheets.dart';
import 'package:soi/ui/issue/issue_page.dart';
import 'package:soi/ui/home/home_screen.dart';
import 'package:soi/ui/quotes/quotes_screen.dart';
import 'package:soi/ui/search/search_screen.dart';
import 'package:soi/ui/shell.dart';
import 'package:soi/ui/about/about_pages.dart';
import 'package:soi/ui/menu/menu_drawer.dart';
import 'package:soi/ui/profile/profile_screen.dart';
import 'package:soi/ui/profile/sign_in.dart';
import 'package:soi/ui/quiz/quiz_screen.dart';
import 'package:soi/ui/saved/downloads_screen.dart';
import 'package:soi/ui/saved/saved_screen.dart';
import 'package:soi/ui/video/video_screen.dart';
import 'package:soi/ui/welcome/welcome_screen.dart';

const shots = String.fromEnvironment('SHOTS');

Future<void> loadFonts() async {
  Future<void> family(String name, List<String> files) async {
    final l = FontLoader(name);
    for (final f in files) {
      l.addFont(rootBundle.load(f));
    }
    await l.load();
  }

  await family('CitaPro', [
    for (final f in ['Regular', 'Italic', 'Bold', 'BoldItalic', 'Thin', 'ThinItalic']) 'assets/fonts/CitaPro-$f.otf',
  ]);
  await family('Jakarta', [
    for (final w in ['Regular', 'Italic', 'Medium', 'MediumItalic', 'SemiBold', 'SemiBoldItalic', 'Bold', 'BoldItalic', 'ExtraBold', 'ExtraBoldItalic'])
      'fonts/PlusJakartaSans-$w.ttf',
  ]);
}

/// decode every picture on screen so it shows in the shot
Future<void> settleImages(WidgetTester tester) async {
  for (var round = 0; round < 3; round++) {
    final providers = <ImageProvider>{};
    for (final e in find.byType(Image).evaluate()) {
      providers.add((e.widget as Image).image);
    }
    final ctx = tester.element(find.byType(MaterialApp));
    await tester.runAsync(() async {
      for (final p in providers) {
        await precacheImage(p, ctx, onError: (_, _) {});
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pump(const Duration(seconds: 2)); // let the tweens finish
}

Future<void> shot(WidgetTester tester, String name) async {
  await settleImages(tester);
  if (shots.isEmpty) return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('phone')));
  await tester.runAsync(() async {
    final img = await boundary.toImage(pixelRatio: tester.view.devicePixelRatio);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    final f = File('$shots/$name.png');
    await f.parent.create(recursive: true);
    await f.writeAsBytes(png!.buffer.asUint8List());
  });
}

/// a plain phone status bar over the top, so the shots read like the phone's own
class StatusBar extends StatelessWidget {
  const StatusBar({super.key, required this.child});
  final Widget child;

  /// dark text over light screens
  static final dark = ValueNotifier(false);

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder(valueListenable: dark, builder: (context, d, _) => _build(d ? const Color(0xFF173A48) : Colors.white));

  Widget _build(Color ink) => Stack(
    children: [
      child,
      Positioned(
        left: 0,
        right: 0,
        top: 0,
        height: 44,
        child: IgnorePointer(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26),
            child: Row(
              children: [
                Text(
                  '9:41',
                  style: TextStyle(fontFamily: 'Jakarta', fontSize: 15, fontWeight: FontWeight.w600, color: ink, decoration: TextDecoration.none),
                ),
                const Spacer(),
                for (final w in [3.0, 3.0, 3.0, 3.0]) Container(width: w, height: 6 + w * 1.6, margin: const EdgeInsets.only(left: 2), color: ink),
                const SizedBox(width: 8),
                Container(
                  width: 24,
                  height: 11,
                  decoration: BoxDecoration(
                    border: Border.all(color: ink, width: 1.2),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  padding: const EdgeInsets.all(1.5),
                  child: ColoredBox(color: ink),
                ),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}

Future<(AudioEngine, IssueStore)> openApp(WidgetTester tester, {required DateTime now, Map<String, Object> prefs = const {}}) async {
  tester.view.physicalSize = const Size(1170, 2532); // a 390 × 844 phone at 3×
  tester.view.devicePixelRatio = 3;
  tester.view.padding = const FakeViewPadding(top: 47 * 3, bottom: 34 * 3);
  tester.view.viewPadding = const FakeViewPadding(top: 47 * 3, bottom: 34 * 3);
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(prefs);
  Downloads.instance.forget();
  final store = await Store.open();
  final content = Content();
  await tester.runAsync(content.load);
  final issues = IssueStore();
  final engine = AudioEngine(store, issues);
  StatusBar.dark.value = false;
  await tester.pumpWidget(
    RepaintBoundary(
      key: const ValueKey('phone'),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: StatusBar(
          child: SoiApp(
            store: store,
            content: content,
            issues: issues,
            engine: engine,
            home: AppShell(now: now),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return (engine, issues);
}

/// opens an issue page the way a tap does, once its text is read
Future<IssueData> openIssue(WidgetTester tester, IssueStore issues, String slug, {String? article, String? tab}) async {
  final d = (await tester.runAsync(() => issues.load(slug)))!;
  Nav.key.currentState!.push(IssuePage.route(slug, article: article, tab: tab));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pump(const Duration(milliseconds: 1200));
  return d;
}

Future<void> scrollPageBy(WidgetTester tester, double dy) async {
  final s = tester.state<ScrollableState>(find.descendant(of: find.byType(CustomScrollView).last, matching: find.byType(Scrollable)).first);
  s.position.jumpTo((s.position.pixels + dy).clamp(0, s.position.maxScrollExtent));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> scrollHomeTo(WidgetTester tester, double y) async {
  final s = tester.state<ScrollableState>(find.byType(Scrollable).first);
  s.position.jumpTo(y.clamp(0, s.position.maxScrollExtent));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await loadFonts();
  });

  testWidgets('Home, first open, morning', (tester) async {
    await openApp(tester, now: DateTime(2026, 12, 12, 8, 30));
    await shot(tester, '01-home-top-morning');
    final max = tester.state<ScrollableState>(find.byType(Scrollable).first).position.maxScrollExtent;
    var y = 0.0;
    var k = 2;
    while (y < max) {
      y += 640;
      await scrollHomeTo(tester, y);
      await shot(tester, '${k.toString().padLeft(2, '0')}-home-scroll');
      k++;
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home with an article in progress, evening', (tester) async {
    final progress = {
      'slug': '2026-11',
      'id': 'the-universe-as-gift',
      'title': 'The Universe as Gift',
      'label': 'Issue 133 · Nov–Dec 2026',
      't': 131.0,
      'dur': 320.0,
      'frac': .41,
      'min': 5,
    };
    await openApp(tester, now: DateTime(2026, 12, 12, 18, 40), prefs: {'soiProgress': jsonEncode(progress), 'soiGreetN': 2});
    await shot(tester, '20-home-evening-continue');
    await scrollHomeTo(tester, 520);
    await shot(tester, '21-home-evening-continue-scroll');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home at night and in the afternoon', (tester) async {
    await openApp(tester, now: DateTime(2026, 12, 12, 23, 10), prefs: {'soiGreetN': 1});
    await shot(tester, '30-home-night');
    await tester.pumpWidget(const SizedBox());
    await openApp(tester, now: DateTime(2026, 12, 12, 14, 5), prefs: {'soiGreetN': 3});
    await shot(tester, '31-home-afternoon');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Tabs and the Your reading panels', (tester) async {
    await openApp(tester, now: DateTime(2026, 12, 12, 8, 30));
    await tester.tap(find.text('For you'), warnIfMissed: false);
    await tester.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 3));
    final y = tester.getTopLeft(find.text('Your reading')).dy;
    await scrollHomeTo(tester, y - 120);
    await shot(tester, '40-your-reading-for-you');
    await tester.tap(find.text('Topics').last, warnIfMissed: false);
    await tester.pump(const Duration(seconds: 1));
    await shot(tester, '41-your-reading-topics');
    await tester.tap(find.bySemanticsLabel('Archive').last, warnIfMissed: false);
    await tester.pump(const Duration(seconds: 1));
    await shot(tester, '42-archive-tab');
    expect(tester.takeException(), isNull);
  });

  // ------------------------------------------------------------------ Phase 2
  testWidgets('Issue page', (tester) async {
    final (_, issues) = await openApp(tester, now: DateTime(2026, 12, 12, 8, 30));
    await openIssue(tester, issues, '2026-11');
    await shot(tester, '50-issue-top');
    await scrollPageBy(tester, 560);
    StatusBar.dark.value = true;
    await shot(tester, '51-issue-articles');
    expect(tester.takeException(), isNull);
  });

  testWidgets('An article open, and read along', (tester) async {
    final (engine, issues) = await openApp(tester, now: DateTime(2026, 12, 12, 8, 30), prefs: {'soiAudioFollow': '1'});
    final d = await openIssue(tester, issues, '2026-11', article: 'the-superior-solution');
    StatusBar.dark.value = true;
    await shot(tester, '52-article-open');
    await scrollPageBy(tester, 420);
    await shot(tester, '53-article-text');
    engine.preview(d, d.article('the-superior-solution')!, at: 44);
    await tester.pump(const Duration(milliseconds: 600));
    await scrollPageBy(tester, 300);
    await shot(tester, '54-read-along-highlight');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Audio only, the listening bar and the countdown', (tester) async {
    final (engine, issues) = await openApp(tester, now: DateTime(2026, 12, 12, 8, 30));
    final d = await openIssue(tester, issues, '2026-11', tab: 'audio');
    engine.preview(d, d.article('the-superior-solution')!, at: 62);
    await tester.pump(const Duration(milliseconds: 600));
    await scrollPageBy(tester, 560);
    StatusBar.dark.value = true;
    await shot(tester, '55-audio-only-bar');
    // paused: the slim bar, and the way home comes back when scrolling up
    engine.preview(d, d.article('the-superior-solution')!, at: 62, isPlaying: false);
    await tester.pump(const Duration(milliseconds: 600));
    await scrollPageBy(tester, -140);
    await tester.pump(const Duration(milliseconds: 600));
    await shot(tester, '55b-paused-slim-bar-way-home');
    await tester.tap(find.byKey(const ValueKey('btn')));
    await tester.pump(const Duration(milliseconds: 600));
    await shot(tester, '55c-menu-bar-open');
    await tester.tap(find.byKey(const ValueKey('dock-hide')));
    await tester.pump(const Duration(milliseconds: 600));
    engine.preview(d, d.article('the-superior-solution')!, at: 180, isPlaying: false, countdownIn: 3);
    await tester.pump(const Duration(milliseconds: 600));
    await shot(tester, '56-autoplay-countdown');
    engine.cancelCountdown();
    Nav.key.currentState!.pop();
    await tester.pump(const Duration(milliseconds: 800));
    StatusBar.dark.value = false;
    engine.preview(d, d.article('the-universe-as-gift')!, at: 95);
    await tester.pump(const Duration(milliseconds: 600));
    await shot(tester, '57-home-with-bar');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Full player, read along and speed', (tester) async {
    final (engine, issues) = await openApp(tester, now: DateTime(2026, 12, 12, 8, 30));
    final d = (await tester.runAsync(() => issues.load('2026-11')))!;
    engine.preview(d, d.article('the-superior-solution')!, at: 38);
    await tester.pump();
    openFullPlayer();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    StatusBar.dark.value = true;
    await shot(tester, '60-full-player');
    final store = engine.store;
    store.playerWords = true;
    await tester.pump(const Duration(milliseconds: 800));
    await shot(tester, '61-full-player-read-along');
    showSpeedSheet(Nav.key.currentContext!, engine);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await shot(tester, '62-speed');
    expect(tester.takeException(), isNull);
  });

  // ------------------------------------------------------------------ Phase 3
  testWidgets('Archive', (tester) async {
    await openApp(
      tester,
      now: DateTime(2026, 12, 12, 8, 30),
      prefs: {'soiRead': '{"2026-11":{"the-superior-solution":1,"the-universe-as-gift":1},"2026-09":{"a":1}}'},
    );
    StatusBar.dark.value = true;
    AppShell.of(tester.element(find.byType(HomeScreen)))!.go(1);
    await tester.pump(const Duration(milliseconds: 500));
    await shot(tester, '70-archive-top');
    await scrollPageBy(tester, 700);
    await shot(tester, '71-archive-years');
    final chip = find.descendant(of: find.byType(SingleChildScrollView), matching: find.text('2015'));
    await tester.ensureVisible(chip);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(chip);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await shot(tester, '72-archive-2015');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Topics', (tester) async {
    await openApp(tester, now: DateTime(2026, 12, 12, 8, 30), prefs: {'soiRead': '{"2026-11":{"the-superior-solution":1}}'});
    StatusBar.dark.value = true;
    Nav.topics(Nav.key.currentContext!);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await shot(tester, '73-topics');
    Nav.topics(Nav.key.currentContext!, topic: 'Patience');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    StatusBar.dark.value = false;
    await shot(tester, '74-topic-patience');
    StatusBar.dark.value = true;
    await scrollPageBy(tester, 420);
    await shot(tester, '75-topic-list');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Search', (tester) async {
    await openApp(tester, now: DateTime(2026, 12, 12, 8, 30));
    StatusBar.dark.value = true;
    Nav.key.currentState!.push(MaterialPageRoute(builder: (_) => const SearchScreen(query: '')));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 600));
    await shot(tester, '76-search');
    Nav.key.currentState!.push(MaterialPageRoute(builder: (_) => const SearchScreen(query: 'patience')));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 600));
    await shot(tester, '77-search-patience');
    Nav.key.currentState!.push(
      MaterialPageRoute(
        builder: (_) => const SearchScreen(query: '41:34', scope: Kind.quran),
      ),
    );
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(milliseconds: 600));
    await shot(tester, '78-search-quran');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Quotes', (tester) async {
    await openApp(tester, now: DateTime(2026, 12, 12, 8, 30));
    StatusBar.dark.value = false;
    Nav.key.currentState!.push(MaterialPageRoute(builder: (_) => QuotesScreen(now: DateTime(2026, 12, 12))));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await shot(tester, '80-quotes');
    await tester.tap(find.bySemanticsLabel('Next quote'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await scrollPageBy(tester, 560);
    await shot(tester, '81-quotes-actions-list');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Saved', (tester) async {
    await openApp(
      tester,
      now: DateTime(2026, 12, 12, 8, 30),
      prefs: {
        'soiRead': '{"2026-11":{"the-superior-solution":1,"the-universe-as-gift":1,"x":1,"y":1,"z":1},"2026-09":{"a":1}}',
        'soiSavedArticles':
            '[{"slug":"2026-11","id":"the-superior-solution","title":"The Superior Solution","label":"Issue 133 · Nov–Dec 2026","min":3,"audio":true}]',
        'soiSavedQuotes': '[{"t":"Patience is not inaction. Patience is the virtue needed for systematic, planned action.","s":"2014-11","a":"x","at":"The Way of Patience","n":23,"p":"November 2014"},{"t":"Gratitude is the greatest form of worship.","s":"2026-11","a":"y","at":"A Grateful Heart","n":133,"p":"November–December 2026"}]',
      },
    );
    StatusBar.dark.value = true;
    AppShell.of(tester.element(find.byType(HomeScreen)))!.showSaved(0);
    await tester.pump(const Duration(milliseconds: 500));
    await shot(tester, '82-saved-issues');
    AppShell.of(tester.element(find.byType(HomeScreen, skipOffstage: false)))!.showSaved(1);
    await tester.pump(const Duration(milliseconds: 500));
    await shot(tester, '83-saved-articles');
    AppShell.of(tester.element(find.byType(HomeScreen, skipOffstage: false)))!.showSaved(2);
    await tester.pump(const Duration(milliseconds: 500));
    await shot(tester, '84-saved-quotes');
    expect(tester.takeException(), isNull);
  });

  Future<void> open(WidgetTester tester, Widget page, {String name = 'page'}) async {
    Nav.key.currentState!.push(
      MaterialPageRoute(
        builder: (_) => page,
        settings: RouteSettings(name: name),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
  }

  Future<void> scrollTo(WidgetTester tester, double y) async {
    final all = tester.stateList<ScrollableState>(find.byType(Scrollable)).where((s) => s.position.axis == Axis.vertical).toList();
    all.sort((a, b) => b.position.maxScrollExtent.compareTo(a.position.maxScrollExtent));
    final s = all.first;
    s.position.jumpTo(y.clamp(0, s.position.maxScrollExtent));
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('Menu', (tester) async {
    await openApp(tester, now: DateTime(2026, 12, 12, 14, 30));
    showSoiMenu(tester.element(find.byType(HomeScreen)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await shot(tester, '90-menu');
    final s = tester.state<ScrollableState>(find.byType(Scrollable).last);
    s.position.jumpTo(s.position.maxScrollExtent);
    await tester.pump(const Duration(milliseconds: 300));
    await shot(tester, '91-menu-end');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Profile and gems', (tester) async {
    await openApp(tester, now: DateTime(2026, 12, 12, 14, 30));
    AppShell.of(tester.element(find.byType(HomeScreen)))!.go(3);
    await tester.pump(const Duration(milliseconds: 600));
    await shot(tester, '92-profile');
    final s = tester.state<ScrollableState>(find.descendant(of: find.byType(ProfileScreen), matching: find.byType(Scrollable)).first);
    s.position.jumpTo(700);
    await tester.pump(const Duration(milliseconds: 300));
    StatusBar.dark.value = true;
    await shot(tester, '93-profile-dashboard');
    s.position.jumpTo(s.position.maxScrollExtent);
    await tester.pump(const Duration(milliseconds: 300));
    await shot(tester, '94-profile-settings');
    StatusBar.dark.value = false;
    await open(tester, const GemsScreen(), name: 'gems');
    await shot(tester, '95-gems');
    await scrollTo(tester, 700);
    await shot(tester, '96-gems-board');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Sign-in and the signed-in profile', (tester) async {
    await openApp(tester, now: DateTime(2026, 12, 12, 14, 30));
    final ctx = tester.element(find.byType(HomeScreen));
    unawaited(showSignIn(ctx));
    await tester.pump(const Duration(milliseconds: 600));
    await shot(tester, '150-sign-in-sheet');
    Nav.key.currentState!.pop();
    await tester.pump(const Duration(milliseconds: 500));
    await open(tester, const EmailSignIn(), name: 'signin');
    await shot(tester, '151-email-sign-in');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Signed in: home, menu, profile, text size', (tester) async {
    final acc = jsonEncode({'name': 'Abullais Khan', 'email': 'reader@example.com', 'photo': null, 'since': '2026-03-01T00:00:00.000'});
    await openApp(tester, now: DateTime(2026, 12, 12, 14, 30), prefs: {'soiAccount': acc});
    await shot(tester, '152-home-signed-in');
    AppShell.of(tester.element(find.byType(HomeScreen)))!.go(3);
    await tester.pump(const Duration(milliseconds: 600));
    await shot(tester, '153-profile-signed-in');
    final s = tester.state<ScrollableState>(find.descendant(of: find.byType(ProfileScreen), matching: find.byType(Scrollable)).first);
    s.position.jumpTo(s.position.maxScrollExtent);
    await tester.pump(const Duration(milliseconds: 300));
    await shot(tester, '154-profile-account');
    unawaited(showTextSize(tester.element(find.byType(ProfileScreen))));
    await tester.pump(const Duration(milliseconds: 600));
    await shot(tester, '155-text-size');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Quiz', (tester) async {
    final (_, issues) = await openApp(tester, now: DateTime(2026, 12, 12, 14, 30));
    final d = (await tester.runAsync(() => issues.load('2026-11')))!;
    StatusBar.dark.value = true;
    await open(tester, const QuizScreen(slug: '2026-11', clock: false), name: 'quiz');
    await shot(tester, '97-quiz-intro');
    await tester.tap(find.text('Begin the quiz'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text(d.quiz[0].options[0].$1));
    await tester.pump(const Duration(milliseconds: 300));
    await shot(tester, '98-quiz-question');
    await tester.tap(find.text('Check'));
    await tester.pump(const Duration(milliseconds: 600));
    await shot(tester, '99-quiz-right');
    for (var k = 1; k < d.quiz.length; k++) {
      await tester.tap(find.text('Continue').last);
      await tester.pump(const Duration(milliseconds: 400));
      final pick = k == 2 ? (d.quiz[k].answer + 1) % d.quiz[k].options.length : d.quiz[k].answer;
      await tester.tap(find.text(d.quiz[k].options[pick].$1));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Check'));
      await tester.pump(const Duration(milliseconds: 500));
      if (k == 2) await shot(tester, '100-quiz-wrong');
    }
    await tester.tap(find.text('See my result'));
    await tester.pump(const Duration(milliseconds: 1800));
    await shot(tester, '101-quiz-result');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Welcome tour', (tester) async {
    await openApp(tester, now: DateTime(2026, 12, 12, 14, 30));
    for (var k = 0; k <= 5; k++) {
      await open(tester, WelcomeScreen(start: k, auto: false), name: 'welcome');
      await shot(tester, '10${2 + k}-welcome-$k');
      Nav.key.currentState!.pop();
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('About, designer, contact', (tester) async {
    await openApp(tester, now: DateTime(2026, 12, 12, 14, 30));
    await open(tester, const AboutScreen(), name: 'about');
    await shot(tester, '108-about');
    StatusBar.dark.value = true;
    await scrollTo(tester, 640);
    await shot(tester, '109-about-cover');
    await scrollTo(tester, 1500);
    await shot(tester, '110-about-founder');
    await scrollTo(tester, 99999);
    await shot(tester, '111-about-team');
    StatusBar.dark.value = false;
    await open(tester, const DesignerScreen(), name: 'designer');
    await shot(tester, '112-designer');
    await open(tester, const ContactScreen(topic: 'Feedback or a suggestion'), name: 'contact');
    await shot(tester, '113-contact');
    StatusBar.dark.value = true;
    await scrollTo(tester, 520);
    await shot(tester, '114-contact-form');
    StatusBar.dark.value = false;
    expect(tester.takeException(), isNull);
  });

  testWidgets('About: three layouts for What does it cover?', (tester) async {
    await openApp(tester, now: DateTime(2026, 12, 12, 14, 30));
    for (final (k, name) in [(0, 'a-list'), (1, 'b-grid'), (2, 'c-cards')]) {
      AboutScreen.coverStyle = k;
      await open(tester, const AboutScreen(), name: 'about');
      StatusBar.dark.value = true;
      await scrollTo(tester, 590);
      await shot(tester, '109$name');
      Nav.key.currentState!.pop();
      await tester.pump(const Duration(milliseconds: 600));
    }
    AboutScreen.coverStyle = 0;
    StatusBar.dark.value = false;
    expect(tester.takeException(), isNull);
  });

  testWidgets('Video', (tester) async {
    await openApp(tester, now: DateTime(2026, 12, 12, 14, 30));
    await open(tester, const VideoScreen(name: 'guide-1-read-along', stream: false), name: 'video');
    await shot(tester, '115-video');
    expect(tester.takeException(), isNull);
  });

  // ------------------------------------------------------------------ Phase 5
  testWidgets('Downloads', (tester) async {
    final (_, issues) = await openApp(tester, now: DateTime(2026, 12, 12, 8, 30));
    final d = (await tester.runAsync(() => issues.load('2026-11')))!;
    final l = d.withAudio;
    SavedAudio saved(int i, int mb) =>
        SavedAudio(url: l[i].audio!, slug: d.slug, id: l[i].id, title: l[i].title, period: d.period, bytes: mb * 104858, at: 1000 - i);
    Downloads.instance.pretend([saved(0, 21), saved(1, 34), saved(2, 18)], busy: {l[3].audio!: .45});
    await openIssue(tester, issues, '2026-11', tab: 'audio');
    await scrollPageBy(tester, 560);
    StatusBar.dark.value = true;
    await shot(tester, '120-audio-download-all');
    Nav.key.currentState!.pop();
    await tester.pump(const Duration(milliseconds: 800));
    await openIssue(tester, issues, '2026-11', article: l[0].id);
    await shot(tester, '121-listen-card-saved');
    Nav.key.currentState!.pop();
    await tester.pump(const Duration(milliseconds: 800));
    await open(tester, const DownloadsScreen(), name: 'downloads');
    await shot(tester, '122-downloads');
    Downloads.instance.forget();
    Nav.key.currentState!.pop();
    await tester.pump(const Duration(milliseconds: 800));
    await open(tester, const DownloadsScreen(), name: 'downloads');
    await shot(tester, '123-downloads-empty');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Large text: every main screen at the phone\'s largest size', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final (engine, issues) = await openApp(tester, now: DateTime(2026, 12, 12, 8, 30));
    final home = tester.element(find.byType(HomeScreen));
    await shot(tester, '130-large-home');
    await scrollTo(tester, 900);
    await shot(tester, '131-large-home-lower');
    final d = await openIssue(tester, issues, '2026-11', article: 'the-superior-solution');
    await shot(tester, '132-large-article');
    await scrollPageBy(tester, 600);
    await shot(tester, '133-large-article-text');
    Nav.key.currentState!.pop();
    await tester.pump(const Duration(milliseconds: 800));
    await openIssue(tester, issues, '2026-11', tab: 'audio');
    await scrollPageBy(tester, 560);
    await shot(tester, '134-large-audio');
    engine.preview(d, d.article('the-superior-solution')!, at: 38);
    await tester.pump();
    openFullPlayer();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await shot(tester, '135-large-player');
    Nav.key.currentState!.popUntil((r) => r.isFirst);
    await tester.pump(const Duration(milliseconds: 800));
    for (final (name, page) in <(String, Widget)>[
      ('136-large-profile', const ProfileScreen()),
      ('137-large-gems', const GemsScreen()),
      ('138-large-quiz', const QuizScreen(slug: '2026-11', clock: false)),
      ('139-large-about', const AboutScreen()),
      ('140-large-contact', const ContactScreen(topic: 'Feedback or a suggestion')),
      ('141-large-downloads', const DownloadsScreen()),
      ('142-large-search', const SearchScreen()),
      ('143-large-quotes', const QuotesScreen()),
      ('144-large-welcome', const WelcomeScreen(start: 5, auto: false)),
    ]) {
      await open(tester, page, name: name);
      await shot(tester, name);
      Nav.key.currentState!.popUntil((r) => r.isFirst);
      await tester.pump(const Duration(milliseconds: 800));
    }
    showSoiMenu(home);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await shot(tester, '145-large-menu');
    expect(tester.takeException(), isNull);
  });

  testWidgets('TalkBack: every button on the main screens has a spoken name', (tester) async {
    final handle = tester.ensureSemantics();
    final (engine, issues) = await openApp(tester, now: DateTime(2026, 12, 12, 8, 30));
    final home = tester.element(find.byType(HomeScreen));
    final misses = <String>[];
    Future<void> check(String where) async {
      final r = await labeledTapTargetGuideline.evaluate(tester);
      if (!r.passed) misses.add('$where: ${r.reason}');
    }

    await check('home');
    final d = await openIssue(tester, issues, '2026-11', article: 'the-superior-solution');
    await check('article');
    Nav.key.currentState!.pop();
    await tester.pump(const Duration(milliseconds: 800));
    await openIssue(tester, issues, '2026-11', tab: 'audio');
    await check('audio tab');
    engine.preview(d, d.article('the-superior-solution')!, at: 38);
    await tester.pump();
    await check('listening bar');
    openFullPlayer();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 800));
    await check('player');
    Nav.key.currentState!.popUntil((r) => r.isFirst);
    await tester.pump(const Duration(milliseconds: 800));
    for (final (name, page) in <(String, Widget)>[
      ('profile', const ProfileScreen()),
      ('gems', const GemsScreen()),
      ('quiz', const QuizScreen(slug: '2026-11', clock: false)),
      ('about', const AboutScreen()),
      ('contact', const ContactScreen(topic: 'Feedback or a suggestion')),
      ('downloads', const DownloadsScreen()),
      ('saved', const SavedScreen()),
      ('search', const SearchScreen()),
      ('quotes', const QuotesScreen()),
      ('welcome', const WelcomeScreen(start: 5, auto: false)),
    ]) {
      await open(tester, page, name: name);
      await check(name);
      Nav.key.currentState!.popUntil((r) => r.isFirst);
      await tester.pump(const Duration(milliseconds: 800));
    }
    showSoiMenu(home);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await check('menu');
    handle.dispose();
    expect(misses, isEmpty, reason: misses.join('\n'));
  });
}
