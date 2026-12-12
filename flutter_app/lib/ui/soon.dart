import 'package:material_ui/material_ui.dart';

import '../app/icons.dart';
import '../app/theme.dart';
import 'widgets/common.dart';

/// Stand-in for a screen that is built in a later phase.
class SoonPage extends StatelessWidget {
  const SoonPage({super.key, required this.title, required this.phase, this.note, this.inTab = false});

  final String title;
  final int phase;
  final String? note;
  final bool inTab;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: SoiColors.sheet,
      body: Column(
        children: [
          Container(
            color: SoiColors.teal,
            padding: EdgeInsets.fromLTRB(8, top + 8, 8, 8),
            child: Row(
              children: [
                if (!inTab)
                  Pressable(
                    label: 'Back',
                    onTap: () => Navigator.of(context).maybePop(),
                    child: const SizedBox(
                      width: 42,
                      height: 42,
                      child: Center(child: SoiIcon(SoiIcons.back, color: SoiColors.cream, stroke: 1.75)),
                    ),
                  )
                else
                  const SizedBox(width: 12, height: 42),
                Expanded(
                  child: Text(
                    title,
                    style: jakarta(16, w: FontWeight.w700, c: Colors.white),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 42),
              ],
            ),
          ),
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(32, 0, 32, 110),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: cita(26, w: FontWeight.w700, c: SoiColors.tealDark),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'This screen is built in phase $phase.',
                      textAlign: TextAlign.center,
                      style: jakarta(15, h: 1.5, c: SoiColors.muted),
                    ),
                    if (note != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        note!,
                        textAlign: TextAlign.center,
                        style: jakarta(13, h: 1.5, c: SoiColors.muted),
                      ),
                    ],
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
