import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../ui/pdf/pdf_screen.dart';
import '../ui/archive/archive_screen.dart';
import '../ui/issue/issue_page.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../ui/profile/sign_in.dart';
import '../ui/quotes/quotes_screen.dart';
import '../ui/saved/downloads_screen.dart';
import '../ui/saved/saved_screen.dart';
import '../ui/search/search_screen.dart';
import '../ui/shell.dart';
import '../ui/about/about_pages.dart';
import '../ui/profile/profile_screen.dart';
import '../ui/quiz/quiz_screen.dart';
import '../ui/video/video_screen.dart';
import '../ui/welcome/welcome_screen.dart';
import '../ui/topics/topics_screen.dart';
import 'config.dart';

/// Which screen is on top, so the listening bar knows where to sit (above the tab bar on the tabs screen,
/// at the very bottom elsewhere, hidden on the full player).
class NavWatch extends NavigatorObserver with ChangeNotifier {
  static final NavWatch instance = NavWatch();

  final List<Route<dynamic>> _stack = [];
  final Set<Route<dynamic>> _popups = {};
  String get top => _stack.isEmpty ? '/' : (_stack.last.settings.name ?? '');

  /// a sheet or dialog is open over the page
  bool get popup => _popups.isNotEmpty;

  void _changed() => WidgetsBinding.instance.addPostFrameCallback((_) => notifyListeners());

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PopupRoute) {
      _popups.add(route); // sheets and dialogs do not move the bar
    } else {
      _stack.add(route);
    }
    _changed();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_stack.remove(route) | _popups.remove(route)) _changed();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (_stack.remove(route) | _popups.remove(route)) _changed();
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

/// Where each tap goes.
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

  /// one of the four tabs (0 Home · 1 Archive · 2 Saved · 3 Profile), from anywhere: back to the tabs screen first
  static void tab(int i) {
    key.currentState?.popUntil((r) => r.isFirst);
    AppShellState.current?.go(i);
  }

  static Future<void> archive(BuildContext context, {int? year}) => push(context, ArchiveScreen(year: year), name: 'archive');
  static Future<void> quotes(BuildContext context, {Quote? start}) => push(context, QuotesScreen(start: start), name: 'quotes');

  /// the Saved tab (0 Issues, 1 Articles, 2 Quotes)
  static Future<void> downloads(BuildContext context) => push(context, const DownloadsScreen(), name: 'downloads');

  static Future<void> saved(BuildContext context, {int segment = 0}) async {
    final shell = AppShellState.current;
    if (shell == null) return push(context, SavedScreen(segment: segment), name: 'saved');
    key.currentState?.popUntil((r) => r.isFirst);
    shell.showSaved(segment);
  }

  static Future<void> topics(BuildContext context, {String? topic}) =>
      push(context, topic == null ? const TopicsScreen() : TopicPage(topic: topic), name: topic == null ? 'topics' : 'topic');
  static Future<void> search(BuildContext context, {Kind? scope}) => push(context, SearchScreen(scope: scope), name: 'search');
  static Future<void> gems(BuildContext context) => push(context, const GemsScreen(), name: 'gems');
  static Future<void> quiz(BuildContext context, String slug) => push(context, QuizScreen(slug: slug), name: 'quiz');
  static Future<void> about(BuildContext context, {String? part}) => push(context, AboutScreen(part: part), name: 'about');
  static Future<void> designer(BuildContext context) => push(context, const DesignerScreen(), name: 'designer');
  static Future<void> contact(BuildContext context, {String? topic}) => push(context, ContactScreen(topic: topic), name: 'contact');

  /// the Profile tab (with its sign-in card)
  static Future<void> profile(BuildContext context) async {
    final shell = AppShellState.current;
    if (shell == null) return push(context, const ProfileScreen(), name: 'profile');
    key.currentState?.popUntil((r) => r.isFirst);
    shell.go(3);
  }

  /// the sign-in sheet, or the profile once signed in
  static Future<void> signIn(BuildContext context) => context.read<Store>().signedIn ? profile(context) : showSignIn(context);

  static Future<void> welcome(BuildContext context) => Navigator.of(context).push(
    PageRouteBuilder(
      settings: const RouteSettings(name: 'welcome'),
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (_, _, _) => const WelcomeScreen(),
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
    ),
  );

  static Future<void> video(BuildContext context, String name) => Navigator.of(context).push(
    PageRouteBuilder(
      settings: const RouteSettings(name: 'video'),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, _, _) => VideoScreen(name: name),
      transitionsBuilder: (_, a, _, child) => FadeTransition(
        opacity: a,
        child: ScaleTransition(scale: Tween(begin: .98, end: 1.0).animate(a), child: child),
      ),
    ),
  );

  /// an article on the issue page that is already open behind (the quiz's "Read it in the article")
  static void openArticle(BuildContext context, String slug, String id) {
    final live = IssuePage.find(slug);
    if (live != null) {
      final route = ModalRoute.of(live.context);
      if (route != null && !route.isCurrent) key.currentState?.popUntil((r) => r == route);
      live.focus(id);
      return;
    }
    issue(context, slug, article: id);
  }

  /// the issue's PDF inside the app ([title] such as "Nov–Dec 2026"); a path gets the site's address
  static Future<void> pdf(BuildContext context, String path, {String title = ''}) => push(
    context,
    PdfScreen(url: SoiConfig.abs(path), title: title.isEmpty ? 'PDF' : '$title · PDF'),
    name: 'pdf',
  );

  static Future<void> link(String href) async {
    if (href.isEmpty) return;
    await launchUrl(Uri.parse(SoiConfig.abs(href)), mode: LaunchMode.externalApplication);
  }
}
