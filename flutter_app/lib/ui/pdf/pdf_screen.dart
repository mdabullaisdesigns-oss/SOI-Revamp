/// The issue's PDF, read inside the app: pages scroll top to bottom, pinch to zoom, a page count in the
/// bar, and a plain message with Try again when there is no internet. (It used to be handed to the phone,
/// which then asked which app to open it with.)
library;

import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/icons.dart';
import '../../app/nav.dart';
import '../../app/theme.dart';
import '../widgets/common.dart';
import '../widgets/light_bar.dart';

class PdfScreen extends StatefulWidget {
  const PdfScreen({super.key, required this.url, this.title = 'PDF'});
  final String url;
  final String title;

  @override
  State<PdfScreen> createState() => _PdfScreenState();
}

class _PdfScreenState extends State<PdfScreen> {
  final _controller = PdfViewerController();
  int? _page, _pages;
  int _attempt = 0;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      backgroundColor: SoiColors.cream,
      body: Stack(
        children: [
          Positioned.fill(
            top: top + 56,
            child: PdfViewer.uri(
              Uri.parse(widget.url),
              key: ValueKey(_attempt),
              controller: _controller,
              timeout: const Duration(seconds: 40),
              params: PdfViewerParams(
                backgroundColor: SoiColors.cream,
                pageDropShadow: const BoxShadow(color: Color(0x2612323E), blurRadius: 12, offset: Offset(0, 4), spreadRadius: -4),
                onViewerReady: (doc, c) => setState(() => _pages = doc.pages.length),
                onPageChanged: (n) => setState(() => _page = n),
                loadingBannerBuilder: (context, got, total) => _Loading(got: got, total: total),
                errorBannerBuilder: (context, error, stack, ref) => _Failed(url: widget.url, onRetry: () => setState(() => _attempt++)),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: LightBar(
              title: widget.title,
              onBack: () => Navigator.of(context).maybePop(),
              trailing: Pressable(
                label: 'Share the PDF link',
                onTap: () => SharePlus.instance.share(ShareParams(text: '${widget.title} · Spirit of Islam\n${widget.url}')),
                child: const Center(child: SoiIcon(SoiIcons.shareUp, size: 21, color: SoiColors.tealDark, stroke: 1.9)),
              ),
            ),
          ),
          if (_pages != null && _page != null)
            Positioned(
              bottom: MediaQuery.paddingOf(context).bottom + 18,
              left: 0,
              right: 0,
              child: Center(
                child: Semantics(
                  liveRegion: true,
                  label: 'Page $_page of $_pages',
                  excludeSemantics: true,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(color: SoiColors.tealDark.withValues(alpha: .88), borderRadius: BorderRadius.circular(99)),
                    child: Text(
                      '$_page / $_pages',
                      style: jakarta(12.5, w: FontWeight.w700, c: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading({required this.got, required this.total});
  final int got;
  final int? total;

  @override
  Widget build(BuildContext context) {
    final p = total == null || total == 0 ? null : (got / total!).clamp(0.0, 1.0);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 34,
            height: 34,
            child: CircularProgressIndicator(value: p, strokeWidth: 3, color: SoiColors.teal, backgroundColor: SoiColors.track),
          ),
          const SizedBox(height: 14),
          Text(
            p == null ? 'Opening the PDF…' : 'Opening the PDF… ${(p * 100).round()}%',
            style: jakarta(13.5, w: FontWeight.w600, c: SoiColors.muted),
          ),
        ],
      ),
    );
  }
}

class _Failed extends StatelessWidget {
  const _Failed({required this.onRetry, required this.url});
  final VoidCallback onRetry;
  final String url;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SoiIcon(SoiIcons.pdf, size: 34, color: SoiColors.teal),
            const SizedBox(height: 12),
            Text(
              'The PDF could not be opened',
              style: cita(21, c: SoiColors.tealDark),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'It needs an internet connection the first time. Check the connection and try again.',
              style: jakarta(13.5, c: SoiColors.muted, h: 1.45),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            Pressable(
              label: 'Try again',
              onTap: onRetry,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
                decoration: BoxDecoration(color: SoiColors.teal, borderRadius: BorderRadius.circular(99)),
                child: Text(
                  'Try again',
                  style: jakarta(14, w: FontWeight.w700, c: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Pressable(
              label: 'Open in the browser instead',
              onTap: () => Nav.link(url),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  'Open in the browser instead',
                  style: jakarta(13, w: FontWeight.w700, c: SoiColors.teal),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
