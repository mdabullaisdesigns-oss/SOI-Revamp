import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../app/icons.dart';
import '../app/theme.dart';
import 'archive/archive_screen.dart';
import 'home/home_screen.dart';
import 'saved/saved_screen.dart';
import 'soon.dart';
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
                const SoonPage(title: 'Profile', phase: 4, inTab: true),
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
