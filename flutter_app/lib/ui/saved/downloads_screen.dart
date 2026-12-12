/// Recordings saved on this phone: how much space they take, play or remove each one, or remove them all.
library;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/icons.dart';
import '../../app/nav.dart';
import '../../app/theme.dart';
import '../../audio/listening_bar.dart';
import '../../data/downloads.dart';
import '../issue/download_ui.dart';
import '../widgets/common.dart';
import '../widgets/light_bar.dart';

class DownloadsScreen extends StatelessWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final d = context.watch<Downloads>();
    final l = d.all;
    final top = MediaQuery.paddingOf(context).top;
    return darkStatus(
      Scaffold(
        backgroundColor: pageBg,
        body: Stack(
          children: [
            CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(20, top + 74, 20, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            'Downloads',
                            style: cita(32, w: FontWeight.w700, h: 1.15, c: SoiColors.tealDark),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l.isEmpty
                              ? 'Every issue’s text is already on this phone. Recordings you download play without internet.'
                              : '${l.length} recording${l.length == 1 ? '' : 's'} · ${sizeLabel(d.totalBytes)} on this phone',
                          style: jakarta(14, h: 1.5, c: SoiColors.muted),
                        ),
                        const SizedBox(height: 18),
                      ],
                    ),
                  ),
                ),
                if (l.isEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverToBoxAdapter(
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SoiIcon(SoiIcons.download, size: 22, color: SoiColors.teal, stroke: 2),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text.rich(
                                TextSpan(
                                  style: jakarta(14, h: 1.55, c: SoiColors.tealDark),
                                  children: [
                                    const TextSpan(text: 'No recordings saved yet. Open an article and press the '),
                                    TextSpan(
                                      text: 'download arrow',
                                      style: jakarta(14, w: FontWeight.w700, c: SoiColors.tealDark),
                                    ),
                                    const TextSpan(text: ' beside Speed and Sleep, or '),
                                    TextSpan(
                                      text: 'Download all',
                                      style: jakarta(14, w: FontWeight.w700, c: SoiColors.tealDark),
                                    ),
                                    const TextSpan(text: ' on an issue’s Audio only tab.'),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else ...[
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    sliver: SliverList.separated(
                      itemCount: l.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) => _Row(s: l[i]),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                    sliver: SliverToBoxAdapter(
                      child: Pressable(
                        label: 'Remove all recordings',
                        onTap: () async {
                          final yes = await confirmSheet(
                            context,
                            title: 'Remove all recordings?',
                            text: 'This frees ${sizeLabel(d.totalBytes)}. The articles stay; their recordings play with internet again.',
                            action: 'Remove all',
                          );
                          if (yes) {
                            await d.removeAll();
                            if (context.mounted) toast(context, 'All recordings removed');
                          }
                        },
                        child: Container(
                          height: 50,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: SoiColors.tealDark, width: 1.6),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Remove all recordings',
                            style: jakarta(15, w: FontWeight.w700, c: SoiColors.tealDark),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                const SliverToBoxAdapter(child: BarSpace(extra: 40)),
              ],
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: LightBar(title: '', onBack: () => Navigator.of(context).maybePop()),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.s});
  final SavedAudio s;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: '${s.title}, ${s.period}, ${sizeLabel(s.bytes)}. Open the article',
      scale: .985,
      onTap: () => Nav.openArticle(context, s.slug, s.id),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: Row(
          children: [
            Cover(slug: s.slug, period: s.period, width: 40, radius: 3),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: cita(16.5, h: 1.25, c: SoiColors.tealDark),
                  ),
                  const SizedBox(height: 4),
                  Text('${s.period} · ${sizeLabel(s.bytes)}', style: jakarta(12.5, c: SoiColors.muted)),
                ],
              ),
            ),
            Pressable(
              label: 'Remove ${s.title} from this phone',
              onTap: () async {
                await context.read<Downloads>().remove(s.url);
                if (context.mounted) toast(context, 'Removed from this phone');
              },
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Center(child: SoiIcon(SoiIcons.close, size: 18, color: SoiColors.muted, stroke: 2)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
