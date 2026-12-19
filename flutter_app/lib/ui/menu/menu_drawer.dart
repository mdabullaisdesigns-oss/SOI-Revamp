import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/icons.dart';
import '../../app/nav.dart';
import '../../app/theme.dart';
import '../../data/content.dart';
import '../../data/store.dart';
import '../profile/sign_in.dart' show AccountAvatar;
import '../../util/photos.dart';
import '../home/home_screen.dart' show SoiLogo;
import '../widgets/common.dart';

/// The menu (`#soi-app-drawer`): slides in from the left over a dark wash, with the sign-in card,
/// Read · You · Spirit of Islam, and the design credit.
Future<void> showSoiMenu(BuildContext context) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close menu',
    barrierColor: const Color(0x800C1C23),
    transitionDuration: const Duration(milliseconds: 300),
    pageBuilder: (c, _, _) => const _Drawer(),
    transitionBuilder: (c, a, _, child) {
      final t = CurvedAnimation(parent: a, curve: const Cubic(.2, .8, .2, 1));
      return SlideTransition(
        position: Tween(begin: const Offset(-1, 0), end: Offset.zero).animate(t),
        child: child,
      );
    },
  );
}

class _Drawer extends StatelessWidget {
  const _Drawer();

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final w = (mq.size.width * .86).clamp(0.0, 360.0);
    final acc = context.select<Store, Account?>((s) => s.account);
    final latest = context.read<Content>().latest;

    // close the menu first, then go
    void go(void Function(BuildContext ctx) to) {
      final nav = Nav.key.currentContext ?? context;
      Navigator.of(context).pop();
      to(nav);
    }

    Widget group(String title, List<(String, void Function(BuildContext))> links, {bool line = true}) => Container(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      decoration: BoxDecoration(
        border: line ? Border(bottom: BorderSide(color: SoiColors.cream.withValues(alpha: .15))) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title.toUpperCase(), style: kicker(12, c: SoiColors.gold, em: .14)),
          const SizedBox(height: 6),
          for (final l in links)
            Pressable(
              scale: .98,
              label: l.$1,
              onTap: () => go(l.$2),
              child: SizedBox(
                height: 43,
                width: double.infinity,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(l.$1, style: jakarta(17, c: SoiColors.cream)),
                ),
              ),
            ),
        ],
      ),
    );

    return Align(
      alignment: Alignment.centerLeft,
      child: Material(
        color: SoiColors.tealDark,
        child: SizedBox(
          width: w,
          height: double.infinity,
          child: ListView(
            padding: EdgeInsets.fromLTRB(0, 0, 0, mq.padding.bottom + 24),
            children: [
              _Head(top: mq.padding.top, onClose: () => Navigator.of(context).pop()),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 20),
                    if (acc != null)
                      Pressable(
                        label: 'Your profile, ${acc.name}',
                        onTap: () => go((c) => Nav.profile(c)),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(color: Colors.white.withValues(alpha: .07), borderRadius: BorderRadius.circular(20)),
                          child: Row(
                            children: [
                              AccountAvatar(name: acc.name, photo: acc.photo, size: 48),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      acc.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: cita(19, c: Colors.white),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      acc.email,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: jakarta(12.5, c: SoiColors.cream.withValues(alpha: .75)),
                                    ),
                                  ],
                                ),
                              ),
                              const SoiIcon(SoiIcons.chevRight, size: 18, color: SoiColors.gold, stroke: 2),
                            ],
                          ),
                        ),
                      )
                    else
                      Pressable(
                        label: 'Your SOI, on every device. Sign in',
                        onTap: () => go((c) => Nav.signIn(c)),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: Stack(
                            children: [
                              Positioned.fill(child: Photo(PhotoPicker().path('menu-sign', small: true), cacheWidth: 700)),
                              const Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [Color(0xE6173A48), Color(0x99173A48)],
                                    ),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Your SOI, on every device', style: cita(21, h: 1.2, c: Colors.white)),
                                    const SizedBox(height: 8),
                                    Text(
                                      'Sign in to keep your reading progress, saved articles, quotes and gems safe.',
                                      style: jakarta(13, h: 1.45, c: SoiColors.cream.withValues(alpha: .9)),
                                    ),
                                    const SizedBox(height: 14),
                                    Container(
                                      height: 40,
                                      padding: const EdgeInsets.symmetric(horizontal: 18),
                                      decoration: BoxDecoration(color: SoiColors.gold, borderRadius: BorderRadius.circular(99)),
                                      child: Center(
                                        widthFactor: 1,
                                        child: Text(
                                          'Sign in',
                                          style: jakarta(14, w: FontWeight.w700, c: SoiColors.tealDeep),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    group('Read', [
                      ('Latest issue', (c) => latest == null ? Nav.archive(c) : Nav.issue(c, latest.slug)),
                      ('Archive · every issue', (c) => Nav.archive(c)),
                      ('Quotes', (c) => Nav.quotes(c)),
                      ('Search', (c) => Nav.search(c)),
                    ]),
                    group('You', [
                      ('Saved', (c) => Nav.saved(c)),
                      ('Gems', (c) => Nav.gems(c)),
                      ('Your profile & progress', (c) => Nav.profile(c)),
                      ('Welcome tour', (c) => Nav.welcome(c)),
                    ]),
                    group('Spirit of Islam', [
                      ('About Spirit of Islam', (c) => Nav.about(c)),
                      ('Our founder', (c) => Nav.about(c, part: 'founder')),
                      ('The SOI team', (c) => Nav.about(c, part: 'team')),
                      ('Contact us', (c) => Nav.contact(c)),
                    ]),
                    const SizedBox(height: 22),
                    Pressable(
                      label: 'App designed and developed by Md Abullais',
                      onTap: () => go((c) => Nav.designer(c)),
                      child: Column(
                        children: [
                          Text('App designed & developed by', style: jakarta(12.5, c: SoiColors.cream.withValues(alpha: .6))),
                          const SizedBox(height: 3),
                          Text(
                            'Md Abullais',
                            style: jakarta(13.5, w: FontWeight.w700, c: SoiColors.cream.withValues(alpha: .85)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The top of the menu: a clear gap under the status bar, the close button in the corner, and the pigeon logo
/// centred under it with the tagline.
class _Head extends StatelessWidget {
  const _Head({required this.top, required this.onClose});
  final double top;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(22, top + 10, 14, 0),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: Pressable(
              label: 'Close menu',
              onTap: onClose,
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  border: Border.all(color: SoiColors.cream.withValues(alpha: .25)),
                  shape: BoxShape.circle,
                ),
                child: const Center(child: SoiIcon(SoiIcons.close, size: 19, color: SoiColors.cream, stroke: 1.9)),
              ),
            ),
          ),
          const SizedBox(height: 2),
          const SoiLogo(height: 58),
          const SizedBox(height: 12),
          Text('READ · LISTEN · REFLECT', style: kicker(10.5, c: SoiColors.gold, em: .22)),
          const SizedBox(height: 22),
          Container(height: 1, margin: const EdgeInsets.only(right: 8), color: SoiColors.cream.withValues(alpha: .15)),
        ],
      ),
    );
  }
}
