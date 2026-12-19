/// The covers of the four "How to use SOI" videos: each shows, in a small drawing of the app, what its video
/// teaches (read-along, saving for offline, quizzes, sharing). Drawn in code, so they stay sharp at any size.
library;

import 'package:material_ui/material_ui.dart';

import '../../app/icons.dart';
import '../../app/theme.dart';

class GuideThumb extends StatelessWidget {
  const GuideThumb({super.key, required this.name});

  /// the video's file name, such as guide-1-read-along
  final String name;

  static const _bg = {
    'guide-1-read-along': [SoiColors.teal, SoiColors.tealDeep],
    'guide-2-offline': [Color(0xFF285B52), Color(0xFF14332E)],
    'guide-3-quizzes': [Color(0xFF3A4F6B), Color(0xFF1C2A3D)],
    'guide-4-share': [Color(0xFF5A4E2A), Color(0xFF2B2513)],
  };

  @override
  Widget build(BuildContext context) {
    final bg = _bg[name] ?? const [SoiColors.teal, SoiColors.tealDeep];
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: bg),
      ),
      child: Stack(
        children: [
          // a soft glow behind the drawing
          Positioned(
            left: -40,
            right: -40,
            top: 10,
            height: 200,
            child: DecoratedBox(
              decoration: BoxDecoration(gradient: RadialGradient(colors: [SoiColors.gold.withValues(alpha: .16), SoiColors.gold.withValues(alpha: 0)])),
            ),
          ),
          Positioned(left: 16, right: 16, top: 48, child: _scene()),
        ],
      ),
    );
  }

  Widget _scene() => switch (name) {
    'guide-1-read-along' => const _ReadAlong(),
    'guide-2-offline' => const _Offline(),
    'guide-3-quizzes' => const _Quiz(),
    _ => const _Share(),
  };
}

/// a cream card, like a screen of the app
class _Card extends StatelessWidget {
  const _Card({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: SoiColors.paper,
      borderRadius: BorderRadius.circular(12),
      boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 18, offset: Offset(0, 8), spreadRadius: -6)],
    ),
    child: child,
  );
}

Widget _line(double w, {Color c = const Color(0xFFD9D6C8), double h = 5}) => Container(
  width: w,
  height: h,
  margin: const EdgeInsets.only(bottom: 5),
  decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(99)),
);

Widget _badge(String icon, {Color bg = SoiColors.gold, Color fg = SoiColors.teal, double size = 34, bool filled = false}) => Container(
  width: size,
  height: size,
  decoration: BoxDecoration(
    color: bg,
    shape: BoxShape.circle,
    boxShadow: const [BoxShadow(color: Color(0x59000000), blurRadius: 10, offset: Offset(0, 4))],
  ),
  child: Center(
    child: SoiIcon(icon, size: size * .45, color: fg, stroke: 2.2, filled: filled),
  ),
);

/// text lines with the sentence being read lit in gold, and a play ring
class _ReadAlong extends StatelessWidget {
  const _ReadAlong();

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      _Card(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _line(54, c: SoiColors.olive.withValues(alpha: .55), h: 4),
            const SizedBox(height: 3),
            _line(84, c: SoiColors.tealDark, h: 7),
            const SizedBox(height: 4),
            _line(96),
            Container(
              margin: const EdgeInsets.only(bottom: 5),
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
              decoration: BoxDecoration(color: SoiColors.gold.withValues(alpha: .55), borderRadius: BorderRadius.circular(4)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _line(88, c: SoiColors.tealDark),
                  _line(60, c: SoiColors.tealDark),
                ],
              ),
            ),
            _line(92),
            _line(70),
          ],
        ),
      ),
      Positioned(right: -6, bottom: -14, child: _badge(SoiIcons.play, filled: true)),
    ],
  );
}

/// recordings with download marks, one already on the phone
class _Offline extends StatelessWidget {
  const _Offline();

  @override
  Widget build(BuildContext context) {
    Widget row(bool done) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 14,
            height: 19,
            decoration: BoxDecoration(color: SoiColors.teal.withValues(alpha: .7), borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _line(60, c: SoiColors.tealDark),
                _line(36, h: 4),
              ],
            ),
          ),
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(color: done ? SoiColors.green : const Color(0xFFEDEBE1), shape: BoxShape.circle),
            child: Center(child: SoiIcon(done ? SoiIcons.check : SoiIcons.download, size: 11, color: done ? Colors.white : SoiColors.tealDark, stroke: 2.4)),
          ),
        ],
      ),
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        _Card(child: Column(children: [row(true), row(false), row(false)])),
        Positioned(right: -6, bottom: -16, child: _badge(SoiIcons.download)),
      ],
    );
  }
}

/// a question with the right answer marked and gems won
class _Quiz extends StatelessWidget {
  const _Quiz();

  @override
  Widget build(BuildContext context) {
    Widget answer(bool right) => Container(
      height: 17,
      margin: const EdgeInsets.only(top: 5),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: right ? SoiColors.green : Colors.white,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: right ? SoiColors.green : const Color(0xFFDDDACB)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: _line(right ? 50 : 42, c: right ? Colors.white : const Color(0xFFCFCBBB), h: 4),
            ),
          ),
          if (right) const SoiIcon(SoiIcons.check, size: 10, color: Colors.white, stroke: 2.6),
        ],
      ),
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _line(90, c: SoiColors.tealDark, h: 6),
              _line(62, c: SoiColors.tealDark, h: 6),
              answer(false),
              answer(true),
              answer(false),
            ],
          ),
        ),
        Positioned(
          right: -8,
          top: -14,
          child: Container(
            padding: const EdgeInsets.fromLTRB(8, 5, 10, 5),
            decoration: BoxDecoration(
              color: SoiColors.gold,
              borderRadius: BorderRadius.circular(99),
              boxShadow: const [BoxShadow(color: Color(0x59000000), blurRadius: 10, offset: Offset(0, 4))],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SoiIcon(SoiIcons.gem, size: 13, color: SoiColors.teal, stroke: 2.2),
                const SizedBox(width: 4),
                Text(
                  '+10',
                  style: jakarta(11, w: FontWeight.w800, c: SoiColors.teal),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// an article card with the share mark and three ways to send it
class _Share extends StatelessWidget {
  const _Share();

  @override
  Widget build(BuildContext context) {
    Widget dot(Color c) => Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: c,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
    );
    return Stack(
      clipBehavior: Clip.none,
      children: [
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 34,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(6),
                  gradient: const LinearGradient(colors: [Color(0xFF6E8C7A), Color(0xFF2F5560)]),
                ),
              ),
              const SizedBox(height: 7),
              _line(80, c: SoiColors.tealDark, h: 6),
              _line(94),
              _line(64),
              const SizedBox(height: 4),
              Row(
                children: [
                  dot(const Color(0xFF3E9E6E)),
                  const SizedBox(width: 5),
                  dot(const Color(0xFF4A7FB0)),
                  const SizedBox(width: 5),
                  dot(SoiColors.olive),
                ],
              ),
            ],
          ),
        ),
        Positioned(right: -6, bottom: -14, child: _badge(SoiIcons.shareUp)),
      ],
    );
  }
}
