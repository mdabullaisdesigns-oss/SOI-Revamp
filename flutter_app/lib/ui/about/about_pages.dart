/// The "sheet pages" from app/src/experience.js: About Spirit of Islam (with Our founder and The SOI team),
/// the designer's page, and Contact us. Each has a nature photo on top and a cream sheet that slides over it.
library;

import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/icons.dart';
import '../../audio/listening_bar.dart';
import '../../app/nav.dart';
import '../../app/theme.dart';
import '../../util/photos.dart';
import '../widgets/common.dart';
import '../widgets/top_scrim.dart';
import 'contact_form.dart';

const _ink = Color(0xFF2D4651);

/// photo on top, back button, then the sheet with a handle
class SheetPage extends StatelessWidget {
  const SheetPage({super.key, required this.photo, required this.children, this.short = false, this.hero, this.scroll});

  final String photo;
  final bool short;
  final Widget? hero;
  final List<Widget> children;
  final ScrollController? scroll;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final h = short ? 220.0 : 300.0;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: SoiColors.sheet,
        body: TopScrim(
          after: h - mq.padding.top - 64,
          overlay: (on) => Positioned(
            top: mq.padding.top + 12,
            left: 14,
            child: Pressable(
              label: 'Back',
              onTap: () => Navigator.of(context).maybePop(),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: on ? Colors.white : Colors.white.withValues(alpha: .22),
                  boxShadow: on ? const [BoxShadow(color: SoiColors.lineSoft, spreadRadius: 1)] : null,
                ),
                child: Center(child: SoiIcon(SoiIcons.chevLeft, size: 22, color: on ? SoiColors.tealDark : Colors.white, stroke: 2)),
              ),
            ),
          ),
          child: SingleChildScrollView(
            controller: scroll,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: h,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Photo(natureAsset(photo), cacheWidth: 1200),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x590A1C25), Color(0x0D0A1C25), Color(0x730A1C25)],
                            stops: [0, .4, 1],
                          ),
                        ),
                      ),
                      if (hero != null) Positioned(left: 0, right: 0, bottom: 54, child: Center(child: hero)),
                    ],
                  ),
                ),
                Transform.translate(
                  offset: const Offset(0, -28),
                  child: Container(
                    decoration: const BoxDecoration(
                      color: SoiColors.sheet,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                    ),
                    padding: const EdgeInsets.fromLTRB(20, 30, 20, 40),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          top: -21,
                          left: 0,
                          right: 0,
                          child: Center(
                            child: Container(
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(color: SoiColors.tealDark.withValues(alpha: .16), borderRadius: BorderRadius.circular(4)),
                            ),
                          ),
                        ),
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [...children, const BarSpace()]),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Widget pgKicker(String t, {Color c = SoiColors.olive}) => Text(t.toUpperCase(), style: kicker(11.5, c: c, em: .14));
Widget pgH1(String t) => Padding(
  padding: const EdgeInsets.only(top: 6, bottom: 14),
  child: Text(t, style: cita(32, h: 1.1, c: SoiColors.tealDark)),
);
Widget pgH2(String t, {Key? key}) => Padding(
  key: key,
  padding: const EdgeInsets.only(top: 30, bottom: 12),
  child: Text(t, style: cita(23, c: SoiColors.tealDark)),
);
Widget pgP(String t, {Color c = _ink, double bottom = 12}) => Padding(
  padding: EdgeInsets.only(bottom: bottom),
  child: Text(t, style: jakarta(15.5, h: 1.65, c: c)),
);

/// the big teal (or outlined) buttons at the end of a page
class PgButton extends StatelessWidget {
  const PgButton(this.label, {super.key, required this.onTap, this.line = false});

  final String label;
  final VoidCallback onTap;
  final bool line;

  @override
  Widget build(BuildContext context) => Pressable(
    scale: .98,
    label: label,
    onTap: onTap,
    child: Container(
      height: 52,
      decoration: BoxDecoration(
        color: line ? null : SoiColors.teal,
        borderRadius: BorderRadius.circular(16),
        border: line ? Border.all(color: SoiColors.teal, width: 1.5) : null,
      ),
      child: Center(
        child: Text(
          label,
          style: jakarta(15, w: FontWeight.w700, c: line ? SoiColors.teal : Colors.white),
        ),
      ),
    ),
  );
}

// ------------------------------------------------------------------ About

class AboutScreen extends StatefulWidget {
  /// how "What does it cover?" is laid out: 0 a numbered list (the default), 1 a grid of tiles, 2 teal swipe cards
  static int coverStyle = 0;

  const AboutScreen({super.key, this.part});

  /// 'founder' or 'team' scrolls there after the page opens
  final String? part;

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  final _scroll = ScrollController();
  final _founder = GlobalKey(), _team = GlobalKey();

  static const cover = [
    ('Islamic Teachings', 'Understanding the Quran, Sunnah and the fundamental principles of Islam.', 'n06'),
    ('God-Realization', 'Reflecting on the Creator, the purpose of life and the signs of God in the universe.', 'n46'),
    ('Spiritual Development', 'Purification of the heart, sincerity, humility and strengthening one’s relationship with God.', 'n47'),
    ('Global Peace', 'Promoting tolerance, forgiveness, peaceful coexistence and harmony among communities.', 'n04'),
    ('Personality Development', 'Cultivating positive thinking, patience, wisdom and intellectual maturity.', 'n49'),
    ('Contemporary Issues', 'Exploring modern challenges, science, society and human relationships in the light of Islamic teachings.', 'n14'),
    ('Life and the Hereafter', 'Reflecting on life’s purpose, accountability, death and the eternal life to come.', 'n41'),
  ];
  static const team = [
    ('Editor-in-Chief', 'Prof. Farida Khanam'),
    ('Publisher', 'Fathima Sarah'),
    ('Editorial Director', 'Dr. Naghma Siddiqi'),
    ('Senior Editor', 'Mohammad Usman'),
    ('Deputy Editor', 'Subia Kauser'),
    ('Advisor', 'Inayathullah Umri'),
    ('Advisor', 'Prof. Zaheeruddin'),
  ];

  @override
  void initState() {
    super.initState();
    final part = widget.part;
    if (part != null) {
      Future.delayed(const Duration(milliseconds: 380), () {
        final c = (part == 'team' ? _team : _founder).currentContext;
        if (c == null || !mounted || !c.mounted) return;
        final top = MediaQuery.paddingOf(context).top;
        final box = c.findRenderObject() as RenderBox;
        final y = box.localToGlobal(Offset.zero).dy + _scroll.offset - top - 50;
        _scroll.animateTo(y.clamp(0, _scroll.position.maxScrollExtent), duration: const Duration(milliseconds: 500), curve: Curves.easeOutCubic);
      });
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Widget _card(Widget child, {EdgeInsets pad = const EdgeInsets.all(18), double r = 20}) => Container(
    width: double.infinity,
    padding: pad,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(r),
      border: Border.all(color: SoiColors.lineSoft),
    ),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    return SheetPage(
      photo: 'n36',
      scroll: _scroll,
      hero: Semantics(
        label: 'Spirit of Islam',
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/brand/Peogen-logo.png', height: 54, filterQuality: FilterQuality.medium),
            const SizedBox(width: 12),
            Container(width: 1.5, height: 46, color: Colors.white.withValues(alpha: .45)),
            const SizedBox(width: 12),
            SvgPicture.asset('assets/brand/soi-mark-white.svg', height: 46),
          ],
        ),
      ),
      children: [
        pgKicker('About us'),
        pgH1('Spirit of Islam Magazine'),
        pgP(
          'Spirit of Islam (SOI) is an English-language magazine based on the teachings, writings and intellectual approach of the late Maulana Wahiduddin Khan (1925–2021), a renowned Islamic scholar and founder of the Centre for Peace and Spirituality (CPS International).',
        ),
        pgP(
          'The magazine aims to present the true spirit of Islam in a contemporary, thoughtful and accessible manner, drawing inspiration from the Quran and the Sunnah. It seeks to develop a deeper understanding of religion by encouraging reflection, reason, spirituality and positive thinking.',
        ),
        pgH2('What does it cover?'),
        CoverTopics(items: cover, style: AboutScreen.coverStyle),
        const SizedBox(height: 26),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: SoiColors.teal, borderRadius: BorderRadius.circular(22)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              pgKicker('Our vision', c: SoiColors.gold),
              const SizedBox(height: 10),
              pgP(
                'Through its articles and thought-provoking insights, Spirit of Islam seeks to inspire readers to become spiritually awakened, intellectually developed and positive-minded individuals who contribute towards a peaceful and better society.',
                c: SoiColors.cream,
                bottom: 10,
              ),
              pgP(
                'The magazine is intended not only for Muslims but also for anyone interested in understanding Islam, spirituality, peace and the purpose of human existence.',
                c: SoiColors.cream,
                bottom: 0,
              ),
            ],
          ),
        ),
        pgH2('Our founder', key: _founder),
        _card(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Maulana Wahiduddin Khan', style: cita(20, c: SoiColors.tealDark)),
              const SizedBox(height: 2),
              Text(
                '1925–2021',
                style: jakarta(12, w: FontWeight.w600, c: SoiColors.muted),
              ),
              const SizedBox(height: 10),
              pgP(
                'Born in Azamgarh, Uttar Pradesh. Trained in classical Islamic learning, he went on to study modern science and thought on his own, and spent his life showing that faith and reason do not conflict. In 1976 he started Al-Risala, an Urdu monthly, and in 2001 he founded the Centre for Peace and Spirituality (CPS International). He wrote more than two hundred books, among them a translation of and commentary on the Quran.',
              ),
              pgP(
                'He received the Padma Bhushan in 2000 and the Padma Vibhushan in 2021. His central message, that peace is the heart of Islam and that patience and positive thinking can turn every problem into an opportunity, is the message this magazine carries on.',
                bottom: 0,
              ),
            ],
          ),
        ),
        pgH2('The SOI team', key: _team),
        pgP('Spirit of Islam is prepared by a team trained and guided by Maulana Wahiduddin Khan.', c: SoiColors.muted),
        LayoutBuilder(
          builder: (_, box) {
            final w = (box.maxWidth - 10) / 2;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final t in team)
                  SizedBox(
                    width: w,
                    child: _card(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.$1,
                            style: jakarta(11, w: FontWeight.w600, ls: .44, c: SoiColors.olive),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            t.$2,
                            style: jakarta(14, w: FontWeight.w600, h: 1.3, c: SoiColors.tealDark),
                          ),
                        ],
                      ),
                      pad: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      r: 16,
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: Text(
            'Spirit of Islam, Bengaluru, Karnataka, India',
            textAlign: TextAlign.center,
            style: jakarta(13.5, h: 1.65, c: SoiColors.muted),
          ),
        ),
        const SizedBox(height: 18),
        PgButton('Browse the archive', onTap: () => Nav.archive(context)),
        const SizedBox(height: 10),
        PgButton('Contact us', line: true, onTap: () => Nav.contact(context)),
      ],
    );
  }
}

// ------------------------------------------------------------------ the designer

class DesignerScreen extends StatelessWidget {
  const DesignerScreen({super.key});

  @override
  Widget build(BuildContext context) => SheetPage(
    photo: 'n44',
    short: true,
    children: [
      pgKicker('About this app'),
      pgH1('Made with care'),
      pgP(
        'The Spirit of Islam website and app were designed and developed by Md Abullais, with the aim of presenting the beautiful message of Islam to people everywhere, in a way that is easy to read, listen to and share.',
      ),
      pgP('Have a suggestion, a comment, or a feature you would like to see? Your message helps make Spirit of Islam better.'),
      const SizedBox(height: 6),
      PgButton('Send a suggestion', onTap: () => Nav.contact(context, topic: 'Feedback or a suggestion')),
    ],
  );
}

// ------------------------------------------------------------------ Contact

class ContactScreen extends StatelessWidget {
  const ContactScreen({super.key, this.topic});

  final String? topic;

  @override
  Widget build(BuildContext context) => SheetPage(
    photo: 'n20',
    short: true,
    children: [
      pgKicker('Contact us'),
      pgH1('How may we help you?'),
      pgP('A question about an article, feedback or a suggestion: we read every message and reply by email.', c: SoiColors.muted),
      const SizedBox(height: 8),
      ContactForm(topic: topic),
    ],
  );
}

/// "What does it cover?": the seven subjects, without photos. Three layouts; the numbered list is the default.
class CoverTopics extends StatelessWidget {
  const CoverTopics({super.key, required this.items, this.style = 0});
  final List<(String, String, String)> items;
  final int style;

  @override
  Widget build(BuildContext context) => switch (style) {
    1 => _grid(),
    2 => _cards(context),
    _ => _list(),
  };

  static String _n(int k) => (k + 1).toString().padLeft(2, '0');

  /// A: a contents list, like the table of contents of a magazine
  Widget _list() => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: SoiColors.lineSoft),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 18),
    child: Column(
      children: [
        for (var k = 0; k < items.length; k++)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              border: k == items.length - 1 ? null : const Border(bottom: BorderSide(color: SoiColors.lineSoft)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 40,
                  child: Text(_n(k), style: cita(22, h: 1.05, c: SoiColors.gold)),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(items[k].$1, style: cita(18.5, h: 1.2, c: SoiColors.tealDark)),
                      const SizedBox(height: 5),
                      Text(
                        items[k].$2,
                        style: jakarta(13.5, w: FontWeight.w500, h: 1.5, c: _ink),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );

  /// B: two columns of tiles, the last one full width
  Widget _grid() {
    Widget tile(int k) => Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: SoiColors.lineSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: SoiColors.teal, borderRadius: BorderRadius.circular(11)),
            child: Text(
              _n(k),
              style: jakarta(12.5, w: FontWeight.w800, c: SoiColors.gold),
            ),
          ),
          const SizedBox(height: 12),
          Text(items[k].$1, style: cita(17.5, h: 1.2, c: SoiColors.tealDark)),
          const SizedBox(height: 6),
          Text(
            items[k].$2,
            style: jakarta(12.5, w: FontWeight.w500, h: 1.5, c: _ink),
          ),
        ],
      ),
    );
    final rows = <Widget>[];
    for (var k = 0; k < items.length; k += 2) {
      rows.add(
        Padding(
          padding: EdgeInsets.only(bottom: k + 2 < items.length ? 10 : 0),
          child: k + 1 < items.length
              ? IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: tile(k)),
                      const SizedBox(width: 10),
                      Expanded(child: tile(k + 1)),
                    ],
                  ),
                )
              : SizedBox(width: double.infinity, child: tile(k)),
        ),
      );
    }
    return Column(children: rows);
  }

  /// C: today's swipe cards, in the brand teal instead of photos
  Widget _cards(BuildContext context) => SizedBox(
    height: 186,
    child: OverflowBox(
      maxWidth: MediaQuery.of(context).size.width,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, k) => Container(
          width: 228,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [SoiColors.teal, SoiColors.tealDark]),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_n(k), style: cita(30, h: 1, c: SoiColors.gold)),
              const Spacer(),
              Text(items[k].$1, style: cita(19, h: 1.15, c: Colors.white)),
              const SizedBox(height: 6),
              Text(
                items[k].$2,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: jakarta(12.5, w: FontWeight.w500, h: 1.45, c: SoiColors.cream.withValues(alpha: .88)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
