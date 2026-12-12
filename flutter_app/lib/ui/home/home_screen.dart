import '../../audio/listening_bar.dart';

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/icons.dart';
import '../../app/nav.dart';
import '../../app/theme.dart';
import '../../data/content.dart';
import '../../data/store.dart';
import '../../util/format.dart';
import '../../util/photos.dart';
import '../widgets/common.dart';
import 'home_sections.dart';
import 'quote_spot.dart';
import 'your_reading.dart';

/// Lines under "Assalamu alaikum" (GREET in app/src/screens.js); the heading already says good morning or evening.
const greetLines = {
  Tod.dawn: [
    'Start the day with one good thought.',
    'A short read to set the tone of your day.',
    'Morning is the best time to reflect. Today’s pick is ready.',
    'Begin with gratitude; the rest follows.',
  ],
  Tod.day: [
    'A five-minute pause with a good read?',
    'A thoughtful break in the middle of the day.',
    'Something worth sharing is waiting for you.',
    'Listen to an article while you work.',
  ],
  Tod.eve: [
    'Slow down with an article to unwind.',
    'Let the day end on a reflective note.',
    'A calm read after a long day.',
    'An evening thought is waiting for you.',
  ],
  Tod.night: [
    'A peaceful thought before you rest.',
    'Quiet hours are good for reflection.',
    'Listen to an article and let the day settle.',
    'One gentle read, then sleep well.',
  ],
};

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.scroll, this.now});

  final ScrollController scroll;

  /// fixed time for screenshots; the real app uses the clock
  final DateTime? now;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final photos = PhotoPicker();
  bool solid = false;
  late final int greetN;
  late DateTime now = widget.now ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    greetN = context.read<Store>().takeGreetN();
    widget.scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    widget.scroll.removeListener(_onScroll);
    super.dispose();
  }

  void _onScroll() {
    final s = widget.scroll.hasClients && widget.scroll.offset > 24;
    if (s != solid) setState(() => solid = s);
  }

  String _greeting(Store store) {
    // the greeting set uses 21:00 for evening (the sky turns at 20:00)
    final h = now.hour;
    final set =
        greetLines[h < 5
            ? Tod.night
            : h < 12
            ? Tod.dawn
            : h < 17
            ? Tod.day
            : h < 21
            ? Tod.eve
            : Tod.night]!;
    final p = store.progress;
    if (p != null && p.title.isNotEmpty && greetN % 3 == 2) return 'Pick up “${p.title}” where you left off.';
    return set[greetN % set.length];
  }

  @override
  Widget build(BuildContext context) {
    final content = context.watch<Content>();
    final store = context.watch<Store>();
    final tod = todFor(now);
    final latest = content.latest;
    return Stack(
      children: [
        RefreshIndicator(
          color: SoiColors.teal,
          edgeOffset: MediaQuery.paddingOf(context).top + 60,
          onRefresh: () async => setState(() => now = widget.now ?? DateTime.now()),
          child: SingleChildScrollView(
            controller: widget.scroll,
            physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            padding: const EdgeInsets.only(bottom: 96 + 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Sky(tod: tod, now: now, greeting: _greeting(store)),
                const QuickCircles(),
                const TopicTrail(),
                if (latest != null) ...[
                  if (store.progress != null) ContinueCard(progress: store.progress!),
                  LatestIssue(issue: latest, photos: photos),
                  DayPath(issue: latest),
                  const YourReading(),
                  QuoteSpot(now: now),
                  const GuideRow(),
                ],
                const BarSpace(tabs: true), // room for the listening bar above the tab bar
              ],
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: HomeTopBar(tod: tod, solid: solid),
        ),
      ],
    );
  }
}

/// The floating bar over the sky: menu · logo · gems · Sign in. Turns solid once you scroll.
class HomeTopBar extends StatelessWidget {
  const HomeTopBar({super.key, required this.tod, required this.solid});

  final Tod tod;
  final bool solid;

  static const _solid = {Tod.dawn: Color(0xEB173A48), Tod.eve: Color(0xEB173A48), Tod.day: Color(0xF01F5A73), Tod.night: Color(0xF00B1E27)};

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final narrow = MediaQuery.sizeOf(context).width <= 360;
    final bar = AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      padding: EdgeInsets.fromLTRB(8, top + 8, 8, 8),
      color: solid ? _solid[tod] : Colors.transparent,
      child: Row(
        children: [
          _IconBtn(icon: SoiIcons.menu, label: 'Menu', onTap: () => showMenuSoon(context)),
          const SizedBox(width: 4),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: SoiLogo(height: narrow ? 30 : 36),
            ),
          ),
          _IconBtn(icon: SoiIcons.gem, label: 'Gems', color: SoiColors.gold, onTap: () => Nav.gems(context)),
          const SizedBox(width: 4),
          Pressable(
            label: 'Sign in',
            onTap: () => Nav.signIn(context),
            child: Container(
              height: 36,
              padding: EdgeInsets.symmetric(horizontal: narrow ? 11 : 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: SoiColors.gold, borderRadius: BorderRadius.circular(99)),
              child: Text(
                'Sign in',
                style: jakarta(narrow ? 12 : 13, w: FontWeight.w700, c: SoiColors.tealDark),
              ),
            ),
          ),
        ],
      ),
    );
    if (!solid) return bar;
    return OutsideShadow(
      radius: BorderRadius.zero,
      shadows: const [BoxShadow(color: Color(0x80000000), blurRadius: 20, offset: Offset(0, 8), spreadRadius: -14)],
      child: ClipRect(
        child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16), child: bar),
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  const _IconBtn({required this.icon, required this.label, required this.onTap, this.color = SoiColors.cream});
  final String icon, label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => Pressable(
    label: label,
    onTap: onTap,
    scale: .92,
    child: SizedBox(
      width: 42,
      height: 42,
      child: Center(child: SoiIcon(icon, size: 24, color: color, stroke: 1.75)),
    ),
  );
}

/// The magazine logo: the dove, a thin rule, the SOI mark (assets/brand, as the current app).
class SoiLogo extends StatelessWidget {
  const SoiLogo({super.key, this.height = 36});
  final double height;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Spirit of Islam',
      image: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset('assets/brand/Peogen-logo.png', height: height, filterQuality: FilterQuality.medium),
          const SizedBox(width: 9),
          Container(width: 1, height: height * 28 / 36, color: SoiColors.cream.withValues(alpha: .35)),
          const SizedBox(width: 9),
          SvgPicture.asset('assets/brand/soi-mark-white.svg', height: height * 31 / 36),
        ],
      ),
    );
  }
}

/// Until the menu arrives (phase 4), the menu button explains what it will hold.
void showMenuSoon(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: SoiColors.sheet,
    showDragHandle: true,
    builder: (c) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Menu',
            style: cita(24, w: FontWeight.w700, c: SoiColors.tealDark),
          ),
          const SizedBox(height: 8),
          Text(
            'The menu with the sign-in card, About, Our founder, SOI team, Contact and the design credit is built in phase 4.',
            style: jakarta(14, h: 1.5, c: SoiColors.muted),
          ),
        ],
      ),
    ),
  );
}

/// `.soi-h-sky`: the greeting under a sky that follows the time of day (dawn, day, evening, night).
class Sky extends StatelessWidget {
  const Sky({super.key, required this.tod, required this.now, required this.greeting});

  final Tod tod;
  final DateTime now;
  final String greeting;

  static const _grad = {
    Tod.dawn: ([Color(0xFF173A48), Color(0xFF2A6177), Color(0xFF6E97A3), Color(0xFFE9B98A)], [0.0, .38, .70, 1.0]),
    Tod.day: ([Color(0xFF1F5A73), Color(0xFF3E86A0), Color(0xFF8FC1CF)], [0.0, .60, 1.0]),
    Tod.eve: ([Color(0xFF173A48), Color(0xFF2E5363), Color(0xFF8D7A6A), Color(0xFFC98A5B)], [0.0, .45, .80, 1.0]),
    Tod.night: ([Color(0xFF0B1E27), Color(0xFF173A48), Color(0xFF204E60)], [0.0, .70, 1.0]),
  };

  static const _part = {Tod.dawn: 'Good morning', Tod.day: 'Good afternoon', Tod.eve: 'Good evening', Tod.night: 'Good night'};

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final g = _grad[tod]!;
    final dark = tod == Tod.eve || tod == Tod.night;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: g.$1, stops: g.$2),
        ),
        child: Stack(
          children: [
            if (dark) const Positioned.fill(child: Stars()),
            Positioned(right: 26, top: 70 + top, child: dark ? const Moon() : const Sun()),
            Padding(
              padding: EdgeInsets.fromLTRB(20, 78 + top, 20, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    longDate(now),
                    style: jakarta(12, w: FontWeight.w500, c: Colors.white.withValues(alpha: .85), ls: 12 * .06),
                  ),
                  const SizedBox(height: 8),
                  Semantics(
                    header: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${_part[tod]},', style: jakarta(17, c: Colors.white.withValues(alpha: .85))),
                        const SizedBox(height: 4),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 270),
                          child: Text('Assalamu alaikum', style: cita(34, h: 1.08, c: Colors.white)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(greeting, style: jakarta(14, h: 1.5, c: Colors.white.withValues(alpha: .88))),
                  const SizedBox(height: 18),
                  Pressable(
                    label: 'Search articles, topics and the Quran',
                    onTap: () => Nav.search(context),
                    child: OutsideShadow(
                      radius: BorderRadius.circular(99),
                      shadows: const [BoxShadow(color: Color(0x80000000), blurRadius: 30, offset: Offset(0, 14), spreadRadius: -14)],
                      child: Container(
                        height: 50,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .95), borderRadius: BorderRadius.circular(99)),
                        child: Row(
                          children: [
                            const SoiIcon(SoiIcons.search, size: 20, color: SoiColors.teal, stroke: 2),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Search articles, topics, Quran 51:56…',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: jakarta(14, c: SoiColors.muted),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class Sun extends StatelessWidget {
  const Sun({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 54,
    height: 54,
    child: OverflowBox(
      maxWidth: 154,
      maxHeight: 154,
      child: Container(
        width: 154,
        height: 154,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [Color(0x59F6D98A), Color(0x40F6D98A), Color(0x00F6D98A)], stops: [.35, .5, 1]),
        ),
        alignment: Alignment.center,
        child: Container(
          width: 54,
          height: 54,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(center: Alignment(-.3, -.3), colors: [Color(0xFFFFF6D6), Color(0xFFF6D98A), Color(0xFFE9B866)], stops: [0, .6, 1]),
          ),
        ),
      ),
    ),
  );
}

/// a crescent: a pale disc with a smaller offset disc cut out of it
class Moon extends StatelessWidget {
  const Moon({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox(width: 46, height: 46, child: CustomPaint(painter: _MoonPainter()));
}

class _MoonPainter extends CustomPainter {
  const _MoonPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2, c = Offset(r, r);
    final moon = Path()..addOval(Rect.fromCircle(center: c, radius: r));
    final bite = Path()..addOval(Rect.fromCircle(center: c + const Offset(11, -7), radius: r));
    final crescent = Path.combine(PathOperation.difference, moon, bite);
    canvas.drawPath(
      crescent,
      Paint()
        ..color = const Color(0x59F4E7B0)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    canvas.drawPath(crescent, Paint()..color = const Color(0xFFF4E7B0));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// nine small stars that twinkle in the evening and at night
class Stars extends StatefulWidget {
  const Stars({super.key});

  @override
  State<Stars> createState() => _StarsState();
}

class _StarsState extends State<Stars> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
  static const _at = [(12.0, 18.0), (28.0, 9.0), (46.0, 22.0), (62.0, 12.0), (74.0, 34.0), (88.0, 48.0), (8.0, 40.0), (54.0, 4.0), (36.0, 36.0)];

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return ExcludeSemantics(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, _) => CustomPaint(painter: _StarsPainter(still ? .25 : _c.value)),
        ),
      ),
    );
  }
}

class _StarsPainter extends CustomPainter {
  _StarsPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < _StarsState._at.length; i++) {
      final (x, y) = _StarsState._at[i];
      final a = .35 + .65 * (.5 + .5 * math.sin((t + i * .37) * 2 * math.pi));
      canvas.drawCircle(Offset(size.width * x / 100, size.height * y / 100), 1, Paint()..color = Colors.white.withValues(alpha: a));
    }
  }

  @override
  bool shouldRepaint(_StarsPainter old) => old.t != t;
}
