import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app/nav.dart';
import 'app/theme.dart';
import 'audio/engine.dart';
import 'audio/listening_bar.dart';
import 'data/auth.dart';
import 'data/content.dart';
import 'data/downloads.dart';
import 'data/issue.dart';
import 'data/store.dart';
import 'ui/shell.dart';
import 'ui/widgets/common.dart';
import 'ui/welcome/welcome_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
    ),
  );
  final store = await Store.open();
  final content = Content();
  content.load();
  final issues = IssueStore();
  final engine = AudioEngine(store, issues);
  runApp(SoiApp(store: store, content: content, issues: issues, engine: engine));
  await Auth.instance.init(store); // Firebase sign-in, when this build has its settings
  await Downloads.instance.init(); // recordings saved for offline, before the player looks for them
  await engine.init(); // the player, lock-screen controls, and what was playing last time
}

class SoiApp extends StatelessWidget {
  const SoiApp({super.key, required this.store, required this.content, required this.issues, required this.engine, this.home});

  final Store store;
  final Content content;
  final IssueStore issues;
  final AudioEngine engine;
  final Widget? home; // screenshots pass a fixed screen

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: store),
        ChangeNotifierProvider.value(value: content),
        Provider.value(value: issues),
        ChangeNotifierProvider.value(value: engine),
        ChangeNotifierProvider.value(value: Downloads.instance),
      ],
      child: MaterialApp(
        title: 'Spirit of Islam',
        debugShowCheckedModeBanner: false,
        theme: soiTheme(),
        navigatorKey: Nav.key,
        navigatorObservers: [NavWatch.instance],
        // the listening bar lives above every screen, so it never disappears or restarts between screens
        // the phone's text size: up to 200 % for article text, up to 130 % for everything else
        builder: (context, child) => ReaderScale(
          scaler: TextScaler.linear(
            MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 2).scale(100) / 100 * context.select<Store, double>((s) => s.readerSize),
          ),
          child: MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: Stack(children: [?child, const ListeningBar(), const HomeDock()])),
        ),
        home: home ?? const _Start(),
      ),
    );
  }
}

/// Shows the teal launch screen until the bundled content has loaded (a fraction of a second), then Home,
/// with the welcome tour over it on first launch.
class _Start extends StatelessWidget {
  const _Start();

  @override
  Widget build(BuildContext context) {
    final ready = context.select<Content, bool>((c) => c.ready);
    final welcomed = context.select<Store, bool>((s) => s.welcomed);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: !ready
          ? const ColoredBox(color: SoiColors.teal, child: SizedBox.expand())
          : Stack(
              children: [
                const AppShell(),
                // the welcome tour on first launch, over Home; it fades away once done
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 500),
                  child: welcomed ? const SizedBox.shrink() : WelcomeScreen(onDone: () {}),
                ),
              ],
            ),
    );
  }
}
