import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// A strip in the page colour behind the status bar, shown once the hero
/// has scrolled away, so text never runs under the clock.
class TopScrim extends StatefulWidget {
  const TopScrim({super.key, required this.after, required this.child, this.color = SoiColors.sheet, this.overlay});
  final double after;
  final Widget child;
  final Color color;

  /// drawn above the strip, told whether the strip shows (a back button that turns dark)
  final Widget Function(bool on)? overlay;

  @override
  State<TopScrim> createState() => _TopScrimState();
}

class _TopScrimState extends State<TopScrim> {
  final _on = ValueNotifier(false);

  @override
  void dispose() {
    _on.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Stack(
      children: [
        NotificationListener<ScrollUpdateNotification>(
          onNotification: (n) {
            if (n.depth == 0 && n.metrics.axis == Axis.vertical) _on.value = n.metrics.pixels > widget.after;
            return false;
          },
          child: widget.child,
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: top + 6,
          child: IgnorePointer(
            child: ValueListenableBuilder<bool>(
              valueListenable: _on,
              builder: (_, on, _) => AnimatedOpacity(
                opacity: on ? 1 : 0,
                duration: const Duration(milliseconds: 180),
                child: ColoredBox(color: widget.color),
              ),
            ),
          ),
        ),
        if (widget.overlay != null)
          Positioned.fill(
            child: ValueListenableBuilder<bool>(
              valueListenable: _on,
              builder: (_, on, _) => AnnotatedRegion(
                value: on ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
                child: Stack(children: [widget.overlay!(on)]),
              ),
            ),
          ),
      ],
    );
  }
}
