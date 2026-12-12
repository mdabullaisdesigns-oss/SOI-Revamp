import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../ui/issue/issue_page.dart';
import '../ui/soon.dart';
import 'config.dart';

/// Which screen is on top, so the listening bar knows where to sit (above the tab bar on the tabs screen,
/// at the very bottom elsewhere, hidden on the full player).
class NavWatch extends NavigatorObserver with ChangeNotifier {
  static final NavWatch instance = NavWatch();

  final List<Route<dynamic>> _stack = [];
  String get top => _stack.isEmpty ? '/' : (_stack.last.settings.name ?? '');

  void _changed() => WidgetsBinding.instance.addPostFrameCallback((_) => notifyListeners());

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute) return; // sheets and dialogs do not move the bar
    _stack.add(route);
    _changed();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_stack.remove(route)) _changed();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_stack.remove(route)) _changed();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final i = oldRoute == null ? -1 : _stack.indexOf(oldRoute);
    if (i >= 0 && newRoute != null) {
      _stack[i] = newRoute;
    } else if (newRoute != null) {
      _stack.add(newRoute);
    }
    _changed();
  }
}

/// Where each tap goes. Screens that arrive in a later phase open a short "coming in phase N" page for now,
/// so every button already leads somewhere.
class Nav {
  static final key = GlobalKey<NavigatorState>();

  static Future<void> push(BuildContext context, Widget page, {String? name}) => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => page,
      settings: RouteSettings(name: name ?? page.runtimeType.toString()),
    ),
  );

  /// The issue page. [article] opens that article; [follow] also scrolls to the sentence being read;
  /// [at] (seconds) gets the article's recording ready at that point when nothing else is playing.
  static Future<void> issue(BuildContext context, String slug, {String? article, double? at, String? tab, bool follow = false}) =>
      Navigator.of(context).push(IssuePage.route(slug, article: article, at: at, tab: tab, follow: follow));

  /// The listening bar: open the article that is playing, at the sentence being read. If that issue's page is
  /// already open somewhere behind, go back to it instead of opening a second copy.
  static void openPlaying(String slug, String id) {
    final nav = key.currentState;
    if (nav == null) return;
    final live = IssuePage.find(slug);
    if (live != null) {
      final route = ModalRoute.of(live.context);
      if (route != null && !route.isCurrent) nav.popUntil((r) => r == route);
      live.focus(id, follow: true);
      return;
    }
    nav.push(IssuePage.route(slug, article: id, follow: true));
  }

  static Future<void> archive(BuildContext context) => push(context, const SoonPage(title: 'Archive', phase: 3));
  static Future<void> quotes(BuildContext context) => push(context, const SoonPage(title: 'Quotes', phase: 3));
  static Future<void> saved(BuildContext context) => push(context, const SoonPage(title: 'Saved', phase: 3));
  static Future<void> topics(BuildContext context, {String? topic}) => push(context, SoonPage(title: topic ?? 'Topics', phase: 3));
  static Future<void> search(BuildContext context) => push(context, const SoonPage(title: 'Search', phase: 3));
  static Future<void> gems(BuildContext context) => push(context, const SoonPage(title: 'Gems & quiz', phase: 4));
  static Future<void> quiz(BuildContext context, String slug) => push(
    context,
    const SoonPage(title: 'Quiz', phase: 4, note: 'The issue quiz with its timer, gems and answers.'),
    name: 'quiz',
  );
  static Future<void> about(BuildContext context) => push(context, const SoonPage(title: 'About Spirit of Islam', phase: 4));
  static Future<void> contact(BuildContext context) => push(context, const SoonPage(title: 'Contact', phase: 4));
  static Future<void> signIn(BuildContext context) =>
      push(context, const SoonPage(title: 'Sign in', phase: 4, note: 'Sign-in itself comes with Firebase later; Phase 4 adds the profile and sign-in card.'));
  static Future<void> welcome(BuildContext context) => push(context, const SoonPage(title: 'Welcome tour', phase: 4));
  static Future<void> video(BuildContext context, String name) => push(context, const SoonPage(title: 'How to use SOI', phase: 4));

  /// The magazine PDF opens in the phone's own PDF viewer or browser.
  static Future<void> pdf(BuildContext context, String path) => link(path);

  static Future<void> link(String href) async {
    if (href.isEmpty) return;
    final abs = href.startsWith('http') || href.startsWith('mailto:') || href.startsWith('tel:');
    await launchUrl(Uri.parse(abs ? href : '${SoiConfig.site}$href'), mode: LaunchMode.externalApplication);
  }
}
