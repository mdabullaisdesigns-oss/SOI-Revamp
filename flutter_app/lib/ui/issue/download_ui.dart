/// The pieces that save recordings for listening without internet: the Download chip in an article's
/// listening card, the "Download all" card on an issue's Audio tab, and the small mark on a saved row.
library;

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/icons.dart';
import '../../app/nav.dart';
import '../../app/theme.dart';
import '../../data/downloads.dart';
import '../../data/issue.dart';
import '../widgets/common.dart';

BuildContext _root(BuildContext c) => Nav.key.currentContext ?? c;

/// Download, cancel, or offer to remove one article's recording.
Future<void> downloadArticle(BuildContext context, IssueData issue, Article a) async {
  final d = context.read<Downloads>();
  final url = a.audio ?? '';
  if (url.isEmpty) return;
  if (d.progress(url) != null) {
    d.cancel(url);
    toast(context, 'Download stopped');
    return;
  }
  if (d.isSaved(url)) {
    final yes = await confirmSheet(
      context,
      title: 'Remove this recording?',
      text: '“${a.title}” is saved on this phone. Removing it frees space; you can still listen with internet.',
      action: 'Remove from this phone',
    );
    if (yes) {
      await d.remove(url);
      if (context.mounted) toast(context, 'Removed from this phone');
    }
    return;
  }
  toast(context, 'Downloading for offline…');
  final c = _root(context);
  final ok = await d.fetch(url: url, slug: issue.slug, id: a.id, title: a.title, period: issue.period);
  if (!c.mounted) return;
  if (ok) {
    toast(c, 'Saved on this phone');
  } else if (!d.isSaved(url)) {
    toast(c, 'No internet – try again later');
  }
}

/// A small white sheet that asks once before something is removed.
Future<bool> confirmSheet(BuildContext context, {required String title, required String text, required String action}) async {
  final r = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0x66071A22),
    builder: (ctx) => SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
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
            const SizedBox(height: 16),
            Text(title, style: cita(22, c: SoiColors.tealDark)),
            const SizedBox(height: 8),
            Text(text, style: jakarta(14, h: 1.5, c: SoiColors.muted)),
            const SizedBox(height: 18),
            _SheetBtn(label: action, danger: true, onTap: () => Navigator.of(ctx).pop(true)),
            const SizedBox(height: 8),
            _SheetBtn(label: 'Keep it', onTap: () => Navigator.of(ctx).pop(false)),
          ],
        ),
      ),
    ),
  );
  return r == true;
}

class _SheetBtn extends StatelessWidget {
  const _SheetBtn({required this.label, required this.onTap, this.danger = false});
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) => Pressable(
    label: label,
    onTap: onTap,
    child: Container(
      height: 50,
      decoration: BoxDecoration(color: danger ? SoiColors.teal : SoiColors.sheet, borderRadius: BorderRadius.circular(16)),
      alignment: Alignment.center,
      child: Text(
        label,
        style: jakarta(15, w: FontWeight.w700, c: danger ? Colors.white : SoiColors.tealDark),
      ),
    ),
  );
}

/// Round chip beside Read along · Speed · Sleep: an arrow, a ring while it downloads, a tick once saved.
class DownloadChip extends StatelessWidget {
  const DownloadChip({super.key, required this.issue, required this.article});
  final IssueData issue;
  final Article article;

  @override
  Widget build(BuildContext context) {
    final d = context.watch<Downloads>();
    final url = article.audio ?? '';
    final saved = d.isSaved(url);
    final p = d.progress(url);
    final label = p != null
        ? 'Downloading, ${p < 0 ? 'starting' : '${(p * 100).round()} percent'}. Tap to stop'
        : saved
        ? 'Saved on this phone. Tap to remove'
        : 'Download to listen offline';
    return Pressable(
      label: label,
      onTap: () => downloadArticle(context, issue, article),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 34,
        height: 34,
        decoration: BoxDecoration(color: saved ? SoiColors.teal : SoiColors.sheet, shape: BoxShape.circle),
        child: Center(
          child: p != null
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    value: p < 0 ? null : math.max(.04, p),
                    strokeWidth: 2.4,
                    color: SoiColors.teal,
                    backgroundColor: SoiColors.lineSoft,
                  ),
                )
              : SoiIcon(saved ? SoiIcons.check : SoiIcons.download, size: 17, color: saved ? SoiColors.gold : SoiColors.tealDark, stroke: 2.2),
        ),
      ),
    );
  }
}

/// Top of the Audio only tab: download every recording of the issue in one go.
class DownloadAllCard extends StatefulWidget {
  const DownloadAllCard({super.key, required this.issue});
  final IssueData issue;

  @override
  State<DownloadAllCard> createState() => _DownloadAllCardState();
}

class _DownloadAllCardState extends State<DownloadAllCard> {
  bool _running = false, _stop = false;
  int _failed = 0;

  Future<void> _all(Downloads d, List<Article> todo) async {
    setState(() {
      _running = true;
      _stop = false;
      _failed = 0;
    });
    final c = _root(context);
    for (final a in todo) {
      if (_stop || !mounted) break;
      final ok = await d.fetch(url: a.audio!, slug: widget.issue.slug, id: a.id, title: a.title, period: widget.issue.period);
      if (!ok && !_stop) _failed++;
    }
    if (!mounted) return;
    setState(() => _running = false);
    if (_stop || !c.mounted) return;
    toast(c, _failed > 0 ? '$_failed could not be saved – check your connection' : 'All recordings of this issue are on this phone');
  }

  void _cancel(Downloads d, List<Article> l) {
    _stop = true;
    for (final a in l) {
      d.cancel(a.audio!);
    }
    setState(() => _running = false);
    toast(context, 'Download stopped');
  }

  @override
  Widget build(BuildContext context) {
    final d = context.watch<Downloads>();
    final l = widget.issue.withAudio;
    if (l.isEmpty) return const SizedBox.shrink();
    final have = l.where((a) => d.isSaved(a.audio!)).length;
    final todo = l.where((a) => !d.isSaved(a.audio!)).toList();
    final all = todo.isEmpty;
    final bytes = l.where((a) => d.isSaved(a.audio!)).fold<int>(0, (s, a) => s + (d.all.where((x) => x.url == a.audio).firstOrNull?.bytes ?? 0));

    final String head, sub;
    if (all) {
      head = 'All ${l.length} recordings are on this phone';
      sub = 'They play without internet · ${sizeLabel(bytes)}';
    } else if (_running) {
      head = 'Downloading ${math.min(have + 1, l.length)} of ${l.length}…';
      sub = 'You can keep reading and listening meanwhile';
    } else {
      head = have > 0 ? '$have of ${l.length} recordings on this phone' : 'Listen without internet';
      sub = have > 0 ? 'Download the rest to listen anywhere' : 'Save all ${l.length} recordings of this issue on your phone';
    }

    // at large text the button moves under the words so the title keeps a readable width
    final stack = MediaQuery.textScalerOf(context).scale(10) > 11.5;
    final button = Pressable(
      label: _running ? 'Stop downloading' : 'Download all recordings',
      onTap: () => _running ? _cancel(d, l) : _all(d, todo),
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(color: _running ? Colors.white.withValues(alpha: .14) : SoiColors.gold, borderRadius: BorderRadius.circular(99)),
        child: Center(
          widthFactor: 1,
          child: Text(
            _running ? 'Stop' : (have > 0 ? 'Get the rest' : 'Download all'),
            style: jakarta(13, w: FontWeight.w700, c: _running ? Colors.white : SoiColors.tealDeep),
          ),
        ),
      ),
    );

    return Container(
      margin: const EdgeInsets.fromLTRB(18, 4, 18, 14),
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(color: SoiColors.teal, borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: .12), shape: BoxShape.circle),
            child: Center(
              child: _running
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: SoiColors.gold))
                  : SoiIcon(all ? SoiIcons.check : SoiIcons.download, size: 20, color: SoiColors.gold, stroke: 2.2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  head,
                  style: jakarta(14.5, w: FontWeight.w700, c: Colors.white, h: 1.3),
                ),
                const SizedBox(height: 2),
                Text(sub, style: jakarta(12.5, c: Colors.white.withValues(alpha: .78), h: 1.35)),
                if (!all && stack) ...[const SizedBox(height: 10), button],
              ],
            ),
          ),
          if (!all && !stack) ...[const SizedBox(width: 10), button],
        ],
      ),
    );
  }
}

/// the little arrow shown beside a recording that is on the phone
class SavedMark extends StatelessWidget {
  const SavedMark({super.key, required this.url});
  final String? url;

  @override
  Widget build(BuildContext context) {
    final d = context.watch<Downloads>();
    if (url == null) return const SizedBox.shrink();
    final p = d.progress(url!);
    if (p != null) {
      return Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 11,
              height: 11,
              child: CircularProgressIndicator(value: p < 0 ? null : math.max(.04, p), strokeWidth: 1.8, color: SoiColors.teal),
            ),
            const SizedBox(width: 4),
            Text(
              p < 0 ? 'Saving' : 'Saving ${(p * 100).round()}%',
              style: jakarta(11.5, w: FontWeight.w700, c: SoiColors.teal),
            ),
          ],
        ),
      );
    }
    if (!d.isSaved(url!)) return const SizedBox.shrink();
    return Semantics(
      label: 'Saved for offline',
      child: Padding(
        padding: const EdgeInsets.only(left: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SoiIcon(SoiIcons.download, size: 13, color: SoiColors.teal, stroke: 2.4),
            const SizedBox(width: 3),
            ExcludeSemantics(
              child: Text(
                'Offline',
                style: jakarta(11.5, w: FontWeight.w700, c: SoiColors.teal),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
