import 'package:material_ui/material_ui.dart';

import '../../app/icons.dart';
import '../../app/theme.dart';
import 'common.dart';

/// The round white 44 px buttons over photos and in the top bar (back, share, save).
class RoundBtn extends StatelessWidget {
  const RoundBtn({super.key, required this.icon, required this.label, this.onTap, this.size = 44, this.on = false, this.border = false, this.iconSize = 22});

  final String icon, label;
  final VoidCallback? onTap;
  final double size, iconSize;
  final bool on, border;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: label,
      onTap: onTap,
      scale: .92,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: on ? SoiColors.teal : Colors.white,
          border: border ? Border.all(color: SoiColors.lineSoft) : null,
          boxShadow: const [BoxShadow(color: Color(0x2612323E), blurRadius: 14, offset: Offset(0, 4), spreadRadius: -6)],
        ),
        child: SoiIcon(icon, size: iconSize, color: on ? SoiColors.gold : SoiColors.tealDark, stroke: 2),
      ),
    );
  }
}

/// The small on/off switch (22×13 in the listening bar, larger in the player).
class SoiSwitch extends StatelessWidget {
  const SoiSwitch({
    super.key,
    required this.on,
    this.width = 22,
    this.height = 13,
    this.knobOn = SoiColors.gold,
    this.offColor = const Color(0xFFC9C5B6),
    this.onColor = SoiColors.teal,
  });

  final bool on;
  final double width, height;
  final Color knobOn, offColor, onColor;

  @override
  Widget build(BuildContext context) {
    final k = height - 4;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: width,
      height: height,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(color: on ? onColor : offColor, borderRadius: BorderRadius.circular(height)),
      child: AnimatedAlign(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        alignment: on ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: k,
          height: k,
          decoration: BoxDecoration(shape: BoxShape.circle, color: on ? knobOn : Colors.white),
        ),
      ),
    );
  }
}

/// The "back 10" and "forward 10" buttons: a circular arrow with the number inside.
class SkipBtn extends StatelessWidget {
  const SkipBtn({super.key, required this.forward, required this.onTap, this.size = 34, this.color = SoiColors.tealDark, this.seconds = 10});

  final bool forward;
  final VoidCallback? onTap;
  final double size;
  final Color color;
  final int seconds;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: forward ? 'Forward $seconds seconds' : 'Back $seconds seconds',
      onTap: onTap,
      scale: .9,
      child: SizedBox(
        width: size + 12,
        height: size + 12,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SoiIcon(forward ? SoiIcons.fwd10 : SoiIcons.back10, size: size, color: color, stroke: 2),
            Padding(
              padding: EdgeInsets.only(top: size * .08),
              child: Text(
                '$seconds',
                style: jakarta(size * .3, w: FontWeight.w800, c: color, h: 1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The big round teal play / pause button.
class PlayBtn extends StatelessWidget {
  const PlayBtn({super.key, required this.playing, required this.onTap, this.size = 60, this.loading = false});

  final bool playing, loading;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: playing ? 'Pause' : 'Play',
      onTap: onTap,
      scale: .94,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: SoiColors.teal,
          boxShadow: [BoxShadow(color: SoiColors.teal.withValues(alpha: .35), blurRadius: size * .4, offset: Offset(0, size * .14), spreadRadius: -size * .12)],
        ),
        child: loading
            ? SizedBox(
                width: size * .36,
                height: size * .36,
                child: const CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
              )
            : Padding(
                padding: EdgeInsets.only(left: playing ? 0 : size * .05),
                child: SoiIcon(playing ? SoiIcons.pause : SoiIcons.play, size: size * .36, color: Colors.white, filled: true),
              ),
      ),
    );
  }
}
