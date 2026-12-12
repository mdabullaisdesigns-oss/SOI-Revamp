import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../app/icons.dart';

/// A tap target that dips slightly when pressed, as the current app's buttons do (`:active { transform: scale(.97) }`).
class Pressable extends StatefulWidget {
  const Pressable({super.key, required this.child, this.onTap, this.label, this.scale = .97, this.button = true});

  final Widget child;
  final VoidCallback? onTap;
  final String? label;
  final double scale;
  final bool button;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: widget.button,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.onTap == null ? null : (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: widget.onTap,
        child: AnimatedScale(scale: _down ? widget.scale : 1, duration: const Duration(milliseconds: 120), curve: Curves.easeOut, child: widget.child),
      ),
    );
  }
}

/// A section heading with a link on the right ("Latest issue · All issues").
class HRow extends StatelessWidget {
  const HRow(this.title, {super.key, this.link, this.onLink, this.top = 28, this.side = 14});

  final String title;
  final String? link;
  final VoidCallback? onLink;
  final double top, side;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(side + 2, top, side + 2, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: cita(22, w: FontWeight.w700, h: 1.2, c: SoiColors.tealDark),
              ),
            ),
          ),
          if (link != null)
            Pressable(
              onTap: onLink,
              label: link,
              child: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 36),
                  padding: const EdgeInsets.fromLTRB(14, 7, 9, 7),
                  decoration: BoxDecoration(
                    color: SoiColors.teal.withValues(alpha: .09),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: SoiColors.teal.withValues(alpha: .22)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        link!,
                        style: jakarta(13, w: FontWeight.w700, c: SoiColors.tealDark),
                      ),
                      const SizedBox(width: 3),
                      const SoiIcon(SoiIcons.chevRight, size: 16, color: SoiColors.tealDark, stroke: 2.2),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// A bundled picture that fills its box; a soft teal block if it is missing.
class Photo extends StatelessWidget {
  const Photo(this.asset, {super.key, this.fit = BoxFit.cover, this.alignment = Alignment.center, this.scale = 1, this.cacheWidth});

  final String asset;
  final BoxFit fit;
  final Alignment alignment;
  final double scale;
  final int? cacheWidth;

  @override
  Widget build(BuildContext context) {
    final img = Image.asset(
      asset,
      fit: fit,
      alignment: alignment,
      cacheWidth: cacheWidth,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => const ColoredBox(color: SoiColors.teal),
    );
    final shown = scale == 1
        ? img
        : ClipRect(
            child: Transform.scale(scale: scale, alignment: alignment, child: img),
          );
    // A photo fills the space it is given. Inside a Stack or a box with only a height, the picture would
    // otherwise keep its own shape and leave a gap at the side (the issue page showed one on the right).
    return LayoutBuilder(
      builder: (context, box) => box.hasBoundedWidth && box.hasBoundedHeight ? SizedBox(width: box.maxWidth, height: box.maxHeight, child: shown) : shown,
    );
  }
}

/// The dark wash over a photo so white text reads on it: clear down to [from], then [to] at the bottom.
class Veil extends StatelessWidget {
  const Veil({super.key, this.from = .35, this.alpha = .82, this.color = SoiColors.veil});

  final double from, alpha;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: 0),
            color.withValues(alpha: 0),
            color.withValues(alpha: alpha),
          ],
          stops: [0, from, 1],
        ),
      ),
    );
  }
}

/// An issue's magazine cover (`assets/covers/<slug>.webp`), with the website's fallback block.
class Cover extends StatelessWidget {
  const Cover({super.key, required this.slug, required this.period, this.width = 64, this.radius = 4, this.shadow = true});

  final String slug, period;
  final double width, radius;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: width * 1.414,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: SoiColors.teal,
        boxShadow: shadow ? const [BoxShadow(color: Color(0x47000000), blurRadius: 14, offset: Offset(0, 6), spreadRadius: -4)] : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        'assets/covers/$slug.webp',
        fit: BoxFit.cover,
        cacheWidth: (width * 3).round(),
        errorBuilder: (_, _, _) => Padding(
          padding: const EdgeInsets.all(6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Spirit of Islam',
                textAlign: TextAlign.center,
                style: cita(width / 6.5, w: FontWeight.w700, c: Colors.white),
              ),
              const SizedBox(height: 4),
              Text(
                period,
                textAlign: TextAlign.center,
                style: jakarta(width / 9, c: SoiColors.gold),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A horizontal row of cards that runs to the screen edges (`margin: 0 -14px; padding: 0 16px`).
class Bleed extends StatelessWidget {
  const Bleed({super.key, required this.height, required this.itemCount, required this.itemBuilder, this.gap = 12, this.top = 12});

  final double height, gap, top;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: SizedBox(
        height: height,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          physics: const BouncingScrollPhysics(),
          itemCount: itemCount,
          separatorBuilder: (_, _) => SizedBox(width: gap),
          itemBuilder: itemBuilder,
        ),
      ),
    );
  }
}

/// A short message at the bottom ("Saved to this device").
/// how far above the bottom toasts sit; the listening bar raises it while it is showing
double toastBottom = 104;

void toast(BuildContext context, String text) {
  final m = ScaffoldMessenger.maybeOf(context);
  if (m == null) return;
  m.hideCurrentSnackBar();
  m.showSnackBar(
    SnackBar(
      content: Text(text, textAlign: TextAlign.center),
      duration: const Duration(milliseconds: 2200),
      margin: EdgeInsets.fromLTRB(48, 0, 48, toastBottom),
    ),
  );
}

/// A CSS-style box-shadow: drawn only outside the box, so a see-through box (glass, 95 % white) does not
/// show its own shadow through it the way a Flutter BoxShadow would.
class OutsideShadow extends StatelessWidget {
  const OutsideShadow({super.key, required this.shadows, required this.radius, required this.child});

  final List<BoxShadow> shadows;
  final BorderRadius radius;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _OutsideShadowPainter(shadows, radius), child: child);
}

class _OutsideShadowPainter extends CustomPainter {
  _OutsideShadowPainter(this.shadows, this.radius);
  final List<BoxShadow> shadows;
  final BorderRadius radius;

  @override
  void paint(Canvas canvas, Size size) {
    final box = radius.toRRect(Offset.zero & size);
    canvas.save();
    canvas.clipPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect((Offset.zero & size).inflate(200))
        ..addRRect(box),
    );
    for (final s in shadows) {
      canvas.drawRRect(box.shift(s.offset).inflate(s.spreadRadius), s.toPaint());
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OutsideShadowPainter old) => old.shadows != shadows || old.radius != radius;
}

/// The phone's own text size, kept for the article text. The rest of the app follows the phone's
/// text size up to 130 %, so buttons and cards keep their shape; articles grow up to 200 %.
class ReaderScale extends InheritedWidget {
  const ReaderScale({super.key, required this.scaler, required super.child});
  final TextScaler scaler;

  static TextScaler of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<ReaderScale>()?.scaler ?? MediaQuery.textScalerOf(context);

  @override
  bool updateShouldNotify(ReaderScale old) => old.scaler != scaler;
}
