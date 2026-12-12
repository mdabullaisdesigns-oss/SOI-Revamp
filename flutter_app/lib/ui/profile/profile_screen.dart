import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/config.dart';
import '../../app/icons.dart';
import '../../app/nav.dart';
import '../../app/theme.dart';
import '../../audio/listening_bar.dart';
import '../../data/auth.dart';
import '../../data/store.dart';
import '../../util/format.dart';
import '../issue/download_ui.dart' show confirmSheet;
import '../../util/photos.dart';
import '../widgets/common.dart';
import '../widgets/top_scrim.dart';
import 'sign_in.dart';

/// Example figures shown until sign-in exists, the same as the current app (screens.js SAMPLE).
class Sample {
  static const name = 'Aisha';
  static const gems = 1240;
  static const rankWeek = 18;
  static const rankAll = 240;
  static const since = 'November 2026';
  static const streak = 12;
  static const finished = 34;
  static const listened = '5 h 20 m';
  static const quiz = '8.2 / 10';
  static const days = [1, 1, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1];
  static const boards = <String, List<(String, String, String)>>{
    'This week': [
      ('1', 'Yusuf', '2,980'),
      ('2', 'Maryam', '2,640'),
      ('3', 'Imran', '2,410'),
      ('…', '', ''),
      ('18', 'Aisha (you)', '1,240'),
      ('19', 'Sana', '1,210'),
    ],
    'This issue': [('1', 'Maryam', '410'), ('2', 'Bilal', '385'), ('3', 'Yusuf', '360'), ('…', '', ''), ('9', 'Aisha (you)', '245'), ('10', 'Hamza', '240')],
    'All time': [
      ('1', 'Imran', '48,200'),
      ('2', 'Yusuf', '45,930'),
      ('3', 'Fatima', '44,100'),
      ('…', '', ''),
      ('240', 'Aisha (you)', '1,240'),
      ('241', 'Zaid', '1,235'),
    ],
  };
  static const earn = [
    ('Finish an article (read or listen)', '+10'),
    ('Each correct quiz answer', '+5'),
    ('Quiz score 7 or more', '+20'),
    ('Daily reading streak', '+5 a day'),
    ('Finish a whole issue', '+50'),
  ];
}

String _comma(int n) => n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

/// Article text size: four steps on top of the phone's own text size, with a sample line.
Future<void> showTextSize(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  backgroundColor: SoiColors.sheet,
  showDragHandle: true,
  builder: (c) {
    const steps = [(0.9, 'Small'), (1.0, 'Normal'), (1.15, 'Large'), (1.3, 'Larger')];
    return Consumer<Store>(
      builder: (c, store, _) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Article text size', style: cita(24, c: SoiColors.tealDark)),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: SoiColors.lineSoft),
              ),
              child: Text(
                'Patience is not weakness: it is the wisdom to wait for the right moment.',
                style: TextStyle(fontFamily: SoiFonts.display, fontSize: 17 * store.readerSize, height: 1.55, color: SoiColors.ink),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                for (final (v, label) in steps)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Pressable(
                        label: '$label text${store.readerSize == v ? ', chosen' : ''}',
                        onTap: () => store.setReaderSize(v),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: store.readerSize == v ? SoiColors.teal : Colors.white,
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: store.readerSize == v ? SoiColors.teal : SoiColors.lineSoft),
                          ),
                          child: Text(
                            label,
                            style: jakarta(13.5, w: FontWeight.w700, c: store.readerSize == v ? Colors.white : SoiColors.tealDark),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text('This changes the text of articles. The phone\'s own text size still applies.', style: jakarta(12.5, h: 1.45, c: SoiColors.muted)),
          ],
        ),
      ),
    );
  },
);

Future<void> _logOut(BuildContext context) async {
  final ok = await confirmSheet(
    context,
    title: 'Log out?',
    text: 'Everything you read stays on this phone. Sign in again at any time to pick up on every device.',
    action: 'Log out',
  );
  if (!ok) return;
  await Auth.instance.signOut();
  if (context.mounted) toast(context, 'You are logged out');
}

Future<void> _delete(BuildContext context) async {
  final ok = await confirmSheet(
    context,
    title: 'Delete your account?',
    text: 'Your account, name and email are removed for good. What you read stays on this phone. This cannot be undone.',
    action: 'Delete account',
  );
  if (!ok) return;
  final msg = await Auth.instance.deleteAccount();
  if (context.mounted) toast(context, msg ?? 'Your account has been deleted');
}

/// The Profile tab: who you are, your gems, shortcuts, your reading and the settings list.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, this.inTab = false});

  final bool inTab;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final signed = context.select<Store, bool>((s) => s.signedIn);
    final acc = context.select<Store, Account?>((s) => s.account);
    final name = acc?.name ?? Sample.name;
    final heroH = mq.padding.top + 316;
    return Scaffold(
      backgroundColor: SoiColors.sheet,
      body: TopScrim(
        after: heroH - 40,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          slivers: [
            SliverToBoxAdapter(
              child: SizedBox(
                height: heroH + 6,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Positioned(left: 0, right: 0, top: 0, height: heroH + 30, child: Photo(PhotoPicker().path('profile'), cacheWidth: 1000)),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: 0,
                      height: heroH + 30,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x66132F3B), Color(0xB3132F3B), Color(0xE6132F3B)],
                          ),
                        ),
                      ),
                    ),
                    if (!inTab)
                      Positioned(
                        left: 14,
                        top: mq.padding.top + 8,
                        child: _GlassBack(onTap: () => Navigator.of(context).maybePop()),
                      ),
                    Positioned(
                      left: 28,
                      right: 28,
                      top: mq.padding.top + 30,
                      child: Column(
                        children: [
                          AccountAvatar(name: signed ? name : 'A', photo: acc?.photo, size: 84, ring: 4),
                          const SizedBox(height: 12),
                          Text(
                            signed ? 'Hi ${name.split(' ').first}' : 'Your profile',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: cita(30, c: Colors.white),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            !signed
                                ? 'Sign in to keep your progress, saved articles and gems on every device.'
                                : acc == null
                                ? 'Reading since ${Sample.since}'
                                : acc.since != null
                                ? 'Reading since ${monthYear(acc.since!)} · ${acc.email}'
                                : acc.email,
                            textAlign: TextAlign.center,
                            style: jakarta(14, h: 1.45, c: Colors.white.withValues(alpha: .9)),
                          ),
                          if (!signed) ...[
                            const SizedBox(height: 16),
                            Pressable(
                              label: 'Sign in',
                              onTap: () => showSignIn(context),
                              child: Container(
                                height: 44,
                                padding: const EdgeInsets.symmetric(horizontal: 26),
                                decoration: BoxDecoration(color: SoiColors.gold, borderRadius: BorderRadius.circular(99)),
                                child: Center(
                                  widthFactor: 1,
                                  child: Text(
                                    'Sign in',
                                    style: jakarta(15, w: FontWeight.w700, c: SoiColors.tealDeep),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Transform.translate(
                offset: const Offset(0, -18),
                child: Container(
                  decoration: const BoxDecoration(
                    color: SoiColors.sheet,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(color: const Color(0xFFD6D3C4), borderRadius: BorderRadius.circular(4)),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const _RankCard(),
                      const SizedBox(height: 12),
                      const _Tiles(),
                      const SizedBox(height: 12),
                      const _Dashboard(),
                      _Group('Reading', [
                        (SoiIcons.sun, 'Article text size', () => showTextSize(context)),
                        (SoiIcons.storage, 'Downloads & storage', () => Nav.downloads(context)),
                      ]),
                      _Group('Spirit of Islam', [
                        (SoiIcons.info, 'About Spirit of Islam', () => Nav.about(context)),
                        (SoiIcons.help, 'How to use SOI', () => Nav.video(context, 'guide-1-read-along')),
                        (SoiIcons.star, 'Rate the app', () => Nav.link('https://play.google.com/store/apps/details?id=in.co.spiritofislam.app')),
                        (SoiIcons.pen, 'Design & development · Md Abullais', () => Nav.designer(context)),
                      ]),
                      if (signed)
                        _Group('Account', [
                          (SoiIcons.logout, 'Log out', () => _logOut(context)),
                          (SoiIcons.close, 'Delete my account', () => _delete(context)),
                        ]),
                      const SizedBox(height: 12),
                      Text(
                        'Spirit of Islam app',
                        textAlign: TextAlign.center,
                        style: jakarta(12.5, c: const Color(0xFF8A9499)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: BarSpace(extra: inTab ? 110 : 30, tabs: inTab),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlassBack extends StatelessWidget {
  const _GlassBack({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    label: 'Back',
    onTap: onTap,
    child: Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: .18), shape: BoxShape.circle),
      child: const Center(child: SoiIcon(SoiIcons.chevLeft, size: 22, color: Colors.white, stroke: 2.2)),
    ),
  );
}

/// `.soi-pf-rank`: gems and rank, opens the leaderboard.
class _RankCard extends StatelessWidget {
  const _RankCard();

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: '${_comma(Sample.gems)} gems, rank ${Sample.rankWeek} this week. Leaderboard',
      onTap: () => Nav.gems(context),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
        decoration: BoxDecoration(color: SoiColors.teal, borderRadius: BorderRadius.circular(18)),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .1), borderRadius: BorderRadius.circular(12)),
              child: const Center(child: SoiIcon(SoiIcons.gem, size: 22, color: SoiColors.gold)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${_comma(Sample.gems)} gems', style: cita(19, c: Colors.white)),
                  const SizedBox(height: 2),
                  Text(
                    'Rank #${Sample.rankWeek} this week',
                    style: jakarta(12.5, w: FontWeight.w600, c: SoiColors.cream.withValues(alpha: .85)),
                  ),
                ],
              ),
            ),
            Text(
              'Leaderboard ›',
              style: jakarta(13, w: FontWeight.w700, c: SoiColors.gold),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tiles extends StatelessWidget {
  const _Tiles();

  @override
  Widget build(BuildContext context) {
    final tiles = <(String, String, VoidCallback)>[
      ('Saved', SoiIcons.saved, () => Nav.saved(context, segment: 1)),
      ('Downloads', SoiIcons.download, () => Nav.downloads(context)),
      ('Quotes', SoiIcons.quoteMark, () => Nav.quotes(context)),
      ('Gems', SoiIcons.gem, () => Nav.gems(context)),
    ];
    // tiles share one row height, so a longer label at large text grows them all evenly
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < tiles.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: Pressable(
                label: tiles[i].$1,
                onTap: tiles[i].$3,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 82),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: SoiColors.lineSoft),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(color: SoiColors.sheet, borderRadius: BorderRadius.circular(10)),
                        child: Center(child: SoiIcon(tiles[i].$2, size: 19, color: SoiColors.tealDark)),
                      ),
                      const SizedBox(height: 7),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            tiles[i].$1,
                            maxLines: 1,
                            style: jakarta(12.5, w: FontWeight.w700, c: SoiColors.tealDark),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SampleTag extends StatelessWidget {
  const _SampleTag(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(color: SoiColors.gold, borderRadius: BorderRadius.circular(99)),
    child: Text(
      text.toUpperCase(),
      style: jakarta(10.5, w: FontWeight.w800, c: SoiColors.tealDeep, ls: .9),
    ),
  );
}

/// "My reading": streak, finished, listened, quiz average and the last 14 days (example figures for now).
class _Dashboard extends StatelessWidget {
  const _Dashboard();

  Widget _stat(String big, String small, {bool main = false}) => Container(
    padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
    decoration: BoxDecoration(color: main ? SoiColors.teal : SoiColors.sheet, borderRadius: BorderRadius.circular(14)),
    // a Wrap lets the small label drop under the number when large text leaves no room beside it
    child: Wrap(
      crossAxisAlignment: WrapCrossAlignment.end,
      spacing: 7,
      children: [
        Text(big, style: cita(22, c: main ? Colors.white : SoiColors.tealDark)),
        Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Text(
            small,
            style: jakarta(11.5, w: FontWeight.w600, c: main ? SoiColors.gold : SoiColors.muted),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: SoiColors.lineSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('My reading', style: cita(21, c: SoiColors.tealDark)),
              ),
              const _SampleTag('Sample'),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _stat('${Sample.streak}', 'day streak', main: true)),
              const SizedBox(width: 8),
              Expanded(child: _stat('${Sample.finished}', 'articles finished')),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _stat(Sample.listened, 'listened')),
              const SizedBox(width: 8),
              Expanded(child: _stat(Sample.quiz, 'quiz average')),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'LAST 14 DAYS',
            style: jakarta(11, w: FontWeight.w800, c: SoiColors.muted, ls: 1),
          ),
          const SizedBox(height: 7),
          Semantics(
            label: 'Reading streak calendar: 13 of the last 14 days',
            child: Row(
              children: [
                for (var i = 0; i < Sample.days.length; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  Expanded(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Sample.days[i] == 1 ? SoiColors.teal : const Color(0xFFE6E3D6),
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text('These are example figures. They become yours once sign-in is switched on.', style: jakarta(12.5, h: 1.45, c: SoiColors.muted)),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.title, this.rows);

  final String title;
  final List<(String, String, VoidCallback)> rows;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 24, 4, 10),
          child: Text(title.toUpperCase(), style: kicker(12, c: SoiColors.olive)),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: SoiColors.lineSoft),
          ),
          child: Column(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) const Divider(height: 1, thickness: 1, color: Color(0xFFEFEDE4), indent: 14, endIndent: 14),
                Pressable(
                  scale: .99,
                  label: rows[i].$2,
                  onTap: rows[i].$3,
                  child: SizedBox(
                    height: 56,
                    child: Row(
                      children: [
                        const SizedBox(width: 14),
                        SoiIcon(rows[i].$1, size: 21, color: rows[i].$2 == 'Log out' ? SoiColors.crimson : SoiColors.tealDark, stroke: 1.6),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            rows[i].$2,
                            style: jakarta(14.5, w: FontWeight.w700, c: rows[i].$2 == 'Log out' ? SoiColors.crimson : SoiColors.tealDark),
                          ),
                        ),
                        const SoiIcon(SoiIcons.chevRight, size: 18, color: Color(0xFF8A9499)),
                        const SizedBox(width: 12),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Gems & leaderboard (`/gems.html`): example figures until sign-in exists.
class GemsScreen extends StatefulWidget {
  const GemsScreen({super.key});

  @override
  State<GemsScreen> createState() => _GemsScreenState();
}

class _GemsScreenState extends State<GemsScreen> {
  String _seg = 'This week';

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return Scaffold(
      backgroundColor: SoiColors.tealDark,
      body: Stack(
        children: [
          ListView(
            padding: EdgeInsets.fromLTRB(16, mq.padding.top + 8, 16, 120 + mq.padding.bottom),
            children: [
              Row(
                children: [
                  _WhiteBtn(icon: SoiIcons.back, label: 'Back', onTap: () => Navigator.of(context).maybePop()),
                  const Spacer(),
                  _WhiteBtn(
                    icon: SoiIcons.share,
                    label: 'Share the app',
                    onTap: () => SharePlus.instance.share(
                      ShareParams(text: 'I read Spirit of Islam, the magazine of Maulana Wahiduddin Khan, on my phone. ${SoiConfig.site}'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'SOI Gems',
                textAlign: TextAlign.center,
                style: cita(40, w: FontWeight.w700, c: SoiColors.gold),
              ),
              const SizedBox(height: 10),
              Text(
                Sample.name.toUpperCase(),
                textAlign: TextAlign.center,
                style: jakarta(15, c: SoiColors.gold, ls: 5),
              ),
              const SizedBox(height: 8),
              Text(
                'Reading since ${Sample.since}',
                textAlign: TextAlign.center,
                style: jakarta(14, c: SoiColors.cream.withValues(alpha: .9)),
              ),
              const SizedBox(height: 8),
              const Center(child: _SampleTag('Sample data – real points come with sign-in')),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .08), borderRadius: BorderRadius.circular(20)),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: SoiColors.teal,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: SoiColors.gold.withValues(alpha: .5)),
                      ),
                      child: const Center(child: SoiIcon(SoiIcons.gemSolid, size: 26, color: SoiColors.gold, filled: true)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total gems',
                            style: jakarta(18, w: FontWeight.w700, c: Colors.white),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Rank #${Sample.rankWeek} this week · #${Sample.rankAll} all time',
                            style: jakarta(13, h: 1.4, c: SoiColors.cream.withValues(alpha: .85)),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _comma(Sample.gems),
                      style: cita(30, w: FontWeight.w700, c: SoiColors.gold),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  for (final l in Sample.boards.keys)
                    Expanded(
                      child: Semantics(
                        selected: l == _seg,
                        button: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(() => _seg = l),
                          child: Container(
                            height: 46,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              border: Border(bottom: BorderSide(color: l == _seg ? SoiColors.gold : SoiColors.cream.withValues(alpha: .2), width: 2)),
                            ),
                            child: Text(
                              l,
                              style: jakarta(14, w: FontWeight.w600, c: l == _seg ? Colors.white : SoiColors.cream.withValues(alpha: .7)),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              for (final r in Sample.boards[_seg]!) _BoardRow(r),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: .06), borderRadius: BorderRadius.circular(20)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'How to earn gems ',
                            style: cita(20, w: FontWeight.w700, c: Colors.white),
                          ),
                          TextSpan(
                            text: 'PROPOSED',
                            style: jakarta(11, w: FontWeight.w600, c: SoiColors.gold, ls: .9),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final e in Sample.earn)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: SoiColors.cream.withValues(alpha: .12))),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(e.$1, style: jakarta(14, c: SoiColors.cream)),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              e.$2,
                              style: jakarta(14, w: FontWeight.w700, c: SoiColors.gold),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          Positioned(
            left: 20,
            right: 20,
            bottom: 20 + mq.padding.bottom,
            child: Pressable(
              label: 'Keep reading',
              onTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
              child: Container(
                height: 58,
                decoration: BoxDecoration(color: SoiColors.gold, borderRadius: BorderRadius.circular(16)),
                alignment: Alignment.center,
                child: Text(
                  'Keep reading',
                  style: jakarta(17, w: FontWeight.w800, c: SoiColors.tealDeep),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WhiteBtn extends StatelessWidget {
  const _WhiteBtn({required this.icon, required this.label, required this.onTap});
  final String icon, label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    label: label,
    onTap: onTap,
    child: Container(
      width: 44,
      height: 44,
      decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
      child: Center(child: SoiIcon(icon, size: 20, color: SoiColors.tealDark, stroke: 2)),
    ),
  );
}

class _BoardRow extends StatelessWidget {
  const _BoardRow(this.r);
  final (String, String, String) r;

  @override
  Widget build(BuildContext context) {
    final you = r.$2.contains('you');
    return Container(
      margin: const EdgeInsets.only(top: 2),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: you ? SoiColors.gold.withValues(alpha: .14) : null,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: you ? SoiColors.gold.withValues(alpha: .4) : Colors.transparent),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 30,
            child: Text(
              r.$1,
              textAlign: TextAlign.center,
              style: cita(17, w: FontWeight.w700, c: SoiColors.gold),
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(color: Color(0xFF2A5566), shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text(
              r.$2.isEmpty ? '·' : r.$2[0],
              style: jakarta(15, w: FontWeight.w700, c: Colors.white),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              r.$2,
              style: jakarta(16, w: FontWeight.w600, c: Colors.white),
            ),
          ),
          Text(
            r.$3,
            style: jakarta(16, w: FontWeight.w700, c: SoiColors.gold),
          ),
        ],
      ),
    );
  }
}
