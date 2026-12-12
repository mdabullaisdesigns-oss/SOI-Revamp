import 'package:material_ui/material_ui.dart';

import '../ui/soon.dart';

/// Where each tap goes. Screens that arrive in a later phase open a short "coming in phase N" page for now,
/// so every button on Home already leads somewhere.
class Nav {
  static Future<void> push(BuildContext context, Widget page) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));

  static Future<void> issue(BuildContext context, String slug, {String? article, double? at, String? tab}) =>
      push(context, SoonPage(title: 'Issue page', phase: 2, note: 'The issue page with Read & Listen, audio, quiz and PDF.'));

  static Future<void> archive(BuildContext context) => push(context, const SoonPage(title: 'Archive', phase: 3));
  static Future<void> quotes(BuildContext context) => push(context, const SoonPage(title: 'Quotes', phase: 3));
  static Future<void> saved(BuildContext context) => push(context, const SoonPage(title: 'Saved', phase: 3));
  static Future<void> topics(BuildContext context, {String? topic}) => push(context, SoonPage(title: topic ?? 'Topics', phase: 3));
  static Future<void> search(BuildContext context) => push(context, const SoonPage(title: 'Search', phase: 3));
  static Future<void> gems(BuildContext context) => push(context, const SoonPage(title: 'Gems & quiz', phase: 4));
  static Future<void> about(BuildContext context) => push(context, const SoonPage(title: 'About Spirit of Islam', phase: 4));
  static Future<void> contact(BuildContext context) => push(context, const SoonPage(title: 'Contact', phase: 4));
  static Future<void> signIn(BuildContext context) =>
      push(context, const SoonPage(title: 'Sign in', phase: 4, note: 'Sign-in itself comes with Firebase later; Phase 4 adds the profile and sign-in card.'));
  static Future<void> welcome(BuildContext context) => push(context, const SoonPage(title: 'Welcome tour', phase: 4));
  static Future<void> video(BuildContext context, String name) => push(context, const SoonPage(title: 'How to use SOI', phase: 4));
  static Future<void> pdf(BuildContext context, String url) => push(context, const SoonPage(title: 'PDF', phase: 2));
}
