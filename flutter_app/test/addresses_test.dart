// Every recording and PDF the app hands to the player or the viewer must be a whole web address.
// (The issue data gives most as site paths such as /media/audio/2021/…mp3; a path alone cannot be played.)
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:soi/app/config.dart';
import 'package:soi/data/issue.dart';

void main() {
  test('site paths become whole addresses, full addresses stay', () {
    expect(SoiConfig.abs('/media/audio/2021/a.mp3'), '${SoiConfig.site}/media/audio/2021/a.mp3');
    expect(SoiConfig.abs('https://spiritofislam.co.in/x.mp3'), 'https://spiritofislam.co.in/x.mp3');
    expect(SoiConfig.abs(''), '');
  });

  test('every recording and PDF in every issue has a whole address', () {
    final dir = Directory('assets/content/issue');
    if (!dir.existsSync()) return markTestSkipped('content not synced');
    var n = 0;
    for (final f in dir.listSync().whereType<File>().where((f) => f.path.endsWith('.json'))) {
      final d = IssueData.fromJson(jsonDecode(f.readAsStringSync()) as Map<String, dynamic>);
      if (d.pdf.isNotEmpty) expect(Uri.parse(d.pdf).hasAuthority, isTrue, reason: '${d.slug} pdf ${d.pdf}');
      for (final a in d.articles.where((a) => a.hasAudio)) {
        final u = Uri.parse(a.audio!);
        expect(u.scheme, 'https', reason: '${d.slug}/${a.id} ${a.audio}');
        expect(u.hasAuthority, isTrue, reason: '${d.slug}/${a.id} ${a.audio}');
        n++;
      }
    }
    expect(n, greaterThan(2000));
  });
}
