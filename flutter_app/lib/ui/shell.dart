import 'dart:async';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../app/icons.dart';
import '../app/nav.dart';
import '../audio/engine.dart';
import '../audio/listening_bar.dart';
import '../app/theme.dart';
import 'archive/archive_screen.dart';
import 'home/home_screen.dart';
import 'saved/saved_screen.dart';
import 'profile/profile_screen.dart';
import 'widgets/common.dart';

/// The four tabs (Home · Archive · Saved · Profile) under one floating glass bar. Each tab keeps its place
/// when you switch away and back.
class AppShell extends StatefulWidget {
  const AppShell({super.key, this.initialTab = 0, this.now});

  final int initialTab;

  /// fixed time for screenshots
  final DateTime? now;

  static AppShellState? of(BuildContext context) => context.findAncestorStateOfType<AppShellState>();

  @override
  State<AppShell> createState() => AppShellState();
}

class AppShellState extends State<AppShell> {
  /// the shell on screen, so a link anywhere can switch tabs
  static AppShellState? current;

  late int tab = widget.initialTab;
  final savedKey = GlobalKey<SavedScreenState>();

  @override
  void initState() {
    super.initState();
    current = this;
  }

  /// the Saved tab, on Issues, Articles or Quotes
  void showSaved(int segment) {
    go(2);
    savedKey.currentState?.show(segment);
  }

  final _homeScroll = ScrollController();

  void go(int t) {
    if (t == tab && t == 0 && _homeScroll.hasClients) {
      _homeScroll.animateTo(0, duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic); // tap Home again: back to the top
      return;
    }
    setState(() => tab = t);
  }

  @override
  void dispose() {
    if (current == this) current = null;
    _homeScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => tab = 0); // Android back on another tab goes to Home first
      },
      child: Scaffold(
        backgroundColor: SoiColors.sheet,
        extendBody: true,
        body: Stack(
          children: [
            IndexedStack(
              index: tab,
              children: [
                HomeScreen(scroll: _homeScroll, now: widget.now),
                const ArchiveScreen(inTab: true),
                SavedScreen(key: savedKey),
                const ProfileScreen(inTab: true),
              ],
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: TabBarGlass(tab: tab, onTab: go),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tab {
  const _Tab(this.label, this.icon);
  final String label, icon;
}

const _tabs = [_Tab('Home', SoiIcons.home), _Tab('Archive', SoiIcons.archive), _Tab('Saved', SoiIcons.saved), _Tab('Profile', SoiIcons.profile)];

/// `#soi-app-tabs`: a white glass pill floating 12 px above the bottom; the open tab grows into a teal pill with its name.
class TabBarGlass extends StatelessWidget {
  const TabBarGlass({super.key, required this.tab, required this.onTab});

  final int tab;
  final ValueChanged<int> onTab;

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, 12 + safe),
      child: OutsideShadow(
        radius: BorderRadius.circular(99),
        shadows: const [BoxShadow(color: Color(0x7310262F), blurRadius: 34, offset: Offset(0, 14), spreadRadius: -14)],
        child: ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              height: 66,
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .78),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: Colors.white.withValues(alpha: .6), width: .5),
              ),
              child: Row(
                children: [
                  for (var i = 0; i < _tabs.length; i++)
                    AnimatedFlex(
                      flex: i == tab ? 19 : 10,
                      child: _TabButton(tab: _tabs[i], on: i == tab, onTap: () => onTab(i)),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Expanded whose share of the row eases when it changes.
class AnimatedFlex extends StatelessWidget {
  const AnimatedFlex({super.key, required this.flex, required this.child});
  final int flex;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: flex.toDouble()),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      builder: (_, v, c) => Expanded(flex: (v * 10).round(), child: c!),
      child: child,
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({required this.tab, required this.on, required this.onTap});
  final _Tab tab;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: on,
      label: tab.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          height: 52,
          decoration: BoxDecoration(
            color: on ? SoiColors.teal : Colors.transparent,
            borderRadius: BorderRadius.circular(99),
            boxShadow: on ? const [BoxShadow(color: Color(0xB310262F), blurRadius: 18, offset: Offset(0, 8), spreadRadius: -10)] : null,
          ),
          child: ClipRect(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SoiIcon(tab.icon, size: 23, color: on ? Colors.white : SoiColors.tabGrey, stroke: 1.8),
                if (on) ...[
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      tab.label,
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      softWrap: false,
                      style: jakarta(13, w: FontWeight.w700, c: Colors.white),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The way home from inside an issue: a small round button at the bottom left that opens into the four tabs.
/// It rides just above the listening bar (never on it), slips away while you scroll down to read and comes
/// back when you scroll up, and folds itself up again after a few seconds.
class HomeDock extends StatefulWidget {
  const HomeDock({super.key});

  /// set by the issue page while the reader scrolls down
  static final away = ValueNotifier<bool>(false);

  /// the screens that show it
  static const routes = {'issue'};

  @override
  State<HomeDock> createState() => _HomeDockState();
}

class _HomeDockState extends State<HomeDock> {
  bool _open = false;
  Timer? _fold;

  @override
  void initState() {
    super.initState();
    HomeDock.away.addListener(_onAway);
    NavWatch.instance.addListener(_onAway);
  }

  void _onAway() {
    if (_open && (HomeDock.away.value || !HomeDock.routes.contains(NavWatch.instance.top))) _setOpen(false);
  }

  void _setOpen(bool v) {
    _fold?.cancel();
    if (v) _fold = Timer(const Duration(seconds: 6), () => _setOpen(false));
    if (mounted && v != _open) setState(() => _open = v);
  }

  @override
  void dispose() {
    _fold?.cancel();
    HomeDock.away.removeListener(_onAway);
    NavWatch.instance.removeListener(_onAway);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = context.watch<AudioEngine>();
    return ListenableBuilder(
      listenable: Listenable.merge([NavWatch.instance, HomeDock.away]),
      builder: (context, _) {
        final nav = NavWatch.instance;
        final show = HomeDock.routes.contains(nav.top) && !nav.popup && !HomeDock.away.value && MediaQuery.viewInsetsOf(context).bottom == 0;
        final safe = MediaQuery.paddingOf(context).bottom;
        final bottom = safe + 14 + (barShown(context, e) ? barHeight(e) + 10 : 0);
        return AnimatedPositioned(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          left: 14,
          right: 14,
          bottom: show ? bottom : bottom - 30,
          child: IgnorePointer(
            ignoring: !show,
            child: AnimatedOpacity(
              opacity: show ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              child: Material(
                type: MaterialType.transparency,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  transitionBuilder: (c, a) => FadeTransition(
                    opacity: a,
                    child: ScaleTransition(scale: Tween(begin: .9, end: 1.0).animate(a), alignment: Alignment.centerLeft, child: c),
                  ),
                  layoutBuilder: (cur, prev) => Stack(alignment: Alignment.centerLeft, children: [...prev, ?cur]),
                  child: _open ? _tabsPill() : Align(key: const ValueKey('btn-row'), alignment: Alignment.centerLeft, child: _button()),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _glass({Key? key, required Widget child, double? width}) => OutsideShadow(
    key: key,
    radius: BorderRadius.circular(99),
    shadows: const [BoxShadow(color: Color(0x7310262F), blurRadius: 28, offset: Offset(0, 12), spreadRadius: -14)],
    child: ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          width: width,
          height: 62,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .86),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: SoiColors.track),
          ),
          child: child,
        ),
      ),
    ),
  );

  Widget _button() => Semantics(
    key: const ValueKey('btn'),
    button: true,
    label: 'Show the menu bar',
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _setOpen(true),
      child: _glass(
        width: 62,
        child: const Center(child: SoiIcon(SoiIcons.home, size: 23, color: SoiColors.tealDark, stroke: 1.9)),
      ),
    ),
  );

  Widget _tabsPill() => _glass(
    key: const ValueKey('tabs'),
    child: Row(
      children: [
        for (var i = 0; i < _tabs.length; i++)
          Expanded(
            flex: i == 0 ? 17 : 10,
            child: _TabButton(
              tab: _tabs[i],
              on: i == 0,
              onTap: () {
                _setOpen(false);
                Nav.tab(i);
              },
            ),
          ),
        Semantics(
          key: const ValueKey('dock-hide'),
          button: true,
          label: 'Hide the menu bar',
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _setOpen(false),
            child: const SizedBox(
              width: 46,
              height: 52,
              child: Center(child: SoiIcon(SoiIcons.chevDown, size: 20, color: SoiColors.tabGrey, stroke: 2)),
            ),
          ),
        ),
      ],
    ),
  );
}
