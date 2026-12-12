import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app/theme.dart';
import 'data/content.dart';
import 'data/store.dart';
import 'ui/shell.dart';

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
  runApp(SoiApp(store: store, content: content));
}

class SoiApp extends StatelessWidget {
  const SoiApp({super.key, required this.store, required this.content, this.home});

  final Store store;
  final Content content;
  final Widget? home; // screenshots pass a fixed screen

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: store),
        ChangeNotifierProvider.value(value: content),
      ],
      child: MaterialApp(title: 'Spirit of Islam', debugShowCheckedModeBanner: false, theme: soiTheme(), home: home ?? const _Start()),
    );
  }
}

/// Shows the teal launch screen until the bundled content has loaded (a fraction of a second).
class _Start extends StatelessWidget {
  const _Start();

  @override
  Widget build(BuildContext context) {
    final ready = context.select<Content, bool>((c) => c.ready);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: ready ? const AppShell() : const ColoredBox(color: SoiColors.teal, child: SizedBox.expand()),
    );
  }
}
