/// "Reading speed" and "Sleep timer": small sheets with words, so nobody has to guess what "1×" means.
library;

import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../ui/widgets/common.dart';
import 'engine.dart';

String rateLabel(double r) => '${r == r.roundToDouble() ? r.toInt() : r}×';

Future<void> showSpeedSheet(BuildContext context, AudioEngine e) {
  const opts = [(.75, 'Slower'), (1.0, 'Normal'), (1.25, 'A little faster'), (1.5, 'Faster'), (2.0, 'Twice as fast')];
  return _sheet(context, 'Reading speed', [for (final o in opts) (rateLabel(o.$1), o.$2, e.rate == o.$1, () => e.setRate(o.$1))]);
}

Future<void> showSleepSheet(BuildContext context, AudioEngine e) {
  final opts = [
    (Sleep.off, 'Off', 'Keep playing', null),
    (Sleep.m10, '10 minutes', 'Stop playing after 10 minutes', 'Stops in 10 minutes'),
    (Sleep.m20, '20 minutes', 'Stop playing after 20 minutes', 'Stops in 20 minutes'),
    (Sleep.m30, '30 minutes', 'Stop playing after 30 minutes', 'Stops in 30 minutes'),
    (Sleep.endOfArticle, 'End of this article', 'Stop when this article ends', 'Stops at the end of this article'),
  ];
  return _sheet(context, 'Sleep timer', [
    for (final o in opts)
      (
        o.$2,
        o.$3,
        e.sleep == o.$1,
        () {
          e.setSleep(o.$1);
          if (o.$4 != null) toast(context, o.$4!);
        },
      ),
  ]);
}

Future<void> _sheet(BuildContext context, String title, List<(String, String, bool, VoidCallback)> rows) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x66071A22),
    builder: (ctx) => SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: SoiColors.lineSoft, borderRadius: BorderRadius.circular(4)),
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 12),
              child: Text(title, style: cita(22, c: SoiColors.tealDark)),
            ),
            for (final r in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Pressable(
                  label: '${r.$1}, ${r.$2}',
                  onTap: () {
                    Navigator.of(ctx).pop();
                    r.$4();
                  },
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    decoration: BoxDecoration(color: r.$3 ? SoiColors.teal : SoiColors.sheet, borderRadius: BorderRadius.circular(16)),
                    child: Row(
                      children: [
                        Text(
                          r.$1,
                          style: jakarta(15, w: FontWeight.w700, c: r.$3 ? Colors.white : SoiColors.tealDark),
                        ),
                        const Spacer(),
                        Text(r.$2, style: jakarta(13, c: r.$3 ? SoiColors.gold : SoiColors.muted)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
