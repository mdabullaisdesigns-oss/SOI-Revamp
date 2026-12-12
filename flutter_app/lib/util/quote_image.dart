import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';

/// The quote as a 1080×1350 picture to share, drawn exactly like quoteImage() in site/site.js:
/// photo, dark wash, dove | SOI mark top right, the quote, the source line, spiritofislam.co.in at the foot.
Future<Uint8List?> quotePicture(Quote q, String? photoAsset) async {
  const W = 1080.0, H = 1350.0;
  final rec = ui.PictureRecorder();
  final x = Canvas(rec, const Rect.fromLTWH(0, 0, W, H));
  x.drawRect(const Rect.fromLTWH(0, 0, W, H), Paint()..color = const Color(0xFF204E60));

  Future<ui.Image?> img(String a) async {
    try {
      final data = await rootBundle.load(a);
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      return (await codec.getNextFrame()).image;
    } catch (_) {
      return null;
    }
  }

  final bg = photoAsset == null ? null : await img(photoAsset);
  if (bg != null) {
    final r = [W / bg.width, H / bg.height].reduce((a, b) => a > b ? a : b);
    final bw = bg.width * r, bh = bg.height * r;
    paintImage(canvas: x, rect: Rect.fromLTWH((W - bw) / 2, (H - bh) / 2, bw, bh), image: bg, fit: BoxFit.fill, filterQuality: FilterQuality.high);
  }
  x.drawRect(
    const Rect.fromLTWH(0, 0, W, H),
    Paint()..shader = ui.Gradient.linear(Offset.zero, const Offset(0, H), const [Color(0x940E262F), Color(0xD10E262F), Color(0xF20E262F)], const [0, .45, 1]),
  );

  // logo top right: dove | SOI mark
  const dh = 96.0, mh = 84.0, mw = mh * 79.08 / 51.17, right = W - 70;
  final dove = await img('assets/brand/Peogen-logo.png');
  try {
    final mark = await vg.loadPicture(const SvgAssetLoader('assets/brand/soi-mark-white.svg'), null);
    x.save();
    x.translate(right - mw, 64 + (dh - mh) / 2);
    x.scale(mw / mark.size.width, mh / mark.size.height);
    x.drawPicture(mark.picture);
    x.restore();
    mark.picture.dispose();
  } catch (_) {}
  x.drawRect(Rect.fromLTWH(right - mw - 24, 64 + (dh - mh) / 2, 2, mh), Paint()..color = const Color(0x59FFFFFF));
  if (dove != null) {
    final dw = dh * dove.width / dove.height;
    paintImage(canvas: x, rect: Rect.fromLTWH(right - mw - 48 - dw, 64, dw, dh), image: dove, fit: BoxFit.fill, filterQuality: FilterQuality.high);
  }

  // the quote, shrunk until it fits
  final text = '“${q.text.replaceAll(RegExp(r'''^\s*["“”']+|["“”']+\s*$'''), '')}”';
  var size = q.text.length > 330
      ? 40.0
      : q.text.length > 220
      ? 46.0
      : q.text.length > 120
      ? 54.0
      : 62.0;
  ui.Paragraph para(String t, TextStyle s, double w) {
    final b = ui.ParagraphBuilder(ui.ParagraphStyle(textAlign: TextAlign.center))
      ..pushStyle(s.getTextStyle())
      ..addText(t);
    return b.build()..layout(ui.ParagraphConstraints(width: w));
  }

  late ui.Paragraph quote;
  while (true) {
    quote = para(text, TextStyle(fontFamily: 'CitaPro', fontSize: size, height: 1.4, color: Colors.white), W - 220);
    if (quote.height <= H - 640 || size <= 26) break;
    size -= 2;
  }
  final y = H / 2 - quote.height / 2 + 10;

  // the quotation mark used on the website, above the quote
  final mk = Path()
    ..moveTo(5, 6.5)
    ..cubicTo(5, 5.67, 5.67, 5, 6.5, 5)
    ..lineTo(8.5, 5)
    ..cubicTo(9.33, 5, 10, 5.67, 10, 6.5)
    ..lineTo(10, 11)
    ..cubicTo(10, 14.4, 8.5, 16.8, 5.4, 18.2)
    ..moveTo(14, 6.5)
    ..cubicTo(14, 5.67, 14.67, 5, 15.5, 5)
    ..lineTo(17.5, 5)
    ..cubicTo(18.33, 5, 19, 5.67, 19, 6.5)
    ..lineTo(19, 11)
    ..cubicTo(19, 14.4, 17.5, 16.8, 14.4, 18.2)
    ..moveTo(5, 11)
    ..lineTo(10, 11)
    ..moveTo(14, 11)
    ..lineTo(19, 11);
  const sc = 4.2;
  x.save();
  x.translate(W / 2 - 12 * sc, y - 70 - 12 * sc);
  x.scale(sc);
  x.drawPath(
    mk,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5 / sc
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0xFFD4CC73),
  );
  x.restore();
  x.drawParagraph(quote, Offset(110, y));

  var yy = y + quote.height + 60;
  const gold = Color(0xFFD4CC73);
  if (q.hadith == 'saying') {
    final by = para(
      '— Prophet Muhammad ﷺ${q.ref.isNotEmpty ? '  (${q.ref})' : ''}',
      const TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w600, fontSize: 30, color: gold),
      W - 160,
    );
    x.drawParagraph(by, Offset(80, yy - by.height / 2));
    yy += 50;
  }
  final src = '${q.hadith == 'saying' ? 'Quoted in “' : 'From “'}${q.articleTitle}”, Spirit of Islam · Issue ${q.number ?? ''}';
  var fs = q.hadith == 'saying' ? 26.0 : 30.0;
  late ui.Paragraph sp;
  while (true) {
    sp = para(src, TextStyle(fontFamily: 'Jakarta', fontWeight: q.hadith == 'saying' ? FontWeight.w500 : FontWeight.w600, fontSize: fs, color: gold), 4000);
    if (sp.maxIntrinsicWidth <= W - 230 || fs <= 20) break;
    fs -= 1;
  }
  final tw = sp.maxIntrinsicWidth;
  sp = para(src, TextStyle(fontFamily: 'Jakarta', fontWeight: q.hadith == 'saying' ? FontWeight.w500 : FontWeight.w600, fontSize: fs, color: gold), tw + 2);
  x.drawParagraph(sp, Offset(W / 2 + 18 - tw / 2, yy - sp.height / 2));
  // magazine icon before the source
  final book = Path()
    ..moveTo(12, 6.5)
    ..cubicTo(10, 5, 7, 4.5, 3.5, 5)
    ..lineTo(3.5, 18)
    ..cubicTo(7, 17.5, 10, 18, 12, 19.5)
    ..cubicTo(14, 18, 17, 17.5, 20.5, 18)
    ..lineTo(20.5, 5)
    ..cubicTo(17, 4.5, 14, 5, 12, 6.5)
    ..close()
    ..moveTo(12, 6.5)
    ..lineTo(12, 19.5);
  x.save();
  x.translate(W / 2 - tw / 2 - 26 - 18, yy - 18);
  x.scale(1.5);
  x.drawPath(
    book,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6 / 1.5
      ..strokeJoin = StrokeJoin.round
      ..color = gold,
  );
  x.restore();

  // footer
  final foot = para('spiritofislam.co.in', const TextStyle(fontFamily: 'Jakarta', fontWeight: FontWeight.w500, fontSize: 30, color: Color(0xD9FFFFFF)), 800);
  x.drawParagraph(foot, Offset(W / 2 - 400, H - 82 - foot.height / 2));
  final fw = foot.longestLine;
  x.drawRect(Rect.fromLTWH(W / 2 - fw / 2 - 114, H - 83, 90, 2), Paint()..color = gold);
  x.drawRect(Rect.fromLTWH(W / 2 + fw / 2 + 24, H - 83, 90, 2), Paint()..color = gold);

  final pic = rec.endRecording();
  final out = await pic.toImage(W.toInt(), H.toInt());
  final bytes = await out.toByteData(format: ui.ImageByteFormat.png);
  pic.dispose();
  return bytes?.buffer.asUint8List();
}
