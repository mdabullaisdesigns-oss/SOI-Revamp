import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:soi/data/downloads.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('soi-dl'));
  tearDown(() => dir.deleteSync(recursive: true));

  const url = 'https://example.org/media/audio/2026/SOI-2026-11-a.mp3';

  test('saves a recording, plays it from the file, and removes it', () async {
    final bytes = List<int>.generate(300000, (i) => i % 251);
    final d = Downloads(
      MockClient.streaming(
        (req, _) async => http.StreamedResponse(Stream.fromIterable([bytes.sublist(0, 100000), bytes.sublist(100000)]), 200, contentLength: bytes.length),
      ),
    )..useDir(dir);
    expect(d.isSaved(url), isFalse);
    final ok = await d.fetch(url: url, slug: '2026-11', id: 'a', title: 'A', period: 'Nov–Dec 2026');
    expect(ok, isTrue);
    expect(d.isSaved(url), isTrue);
    expect(d.totalBytes, bytes.length);
    final f = d.localFile(url)!;
    expect(File(f).lengthSync(), bytes.length);
    expect(File('${dir.path}/index.json').existsSync(), isTrue);

    await d.remove(url);
    expect(d.isSaved(url), isFalse);
    expect(File(f).existsSync(), isFalse);
  });

  test('a failed or short download leaves nothing behind', () async {
    final d = Downloads(MockClient.streaming((req, _) async => http.StreamedResponse(Stream.fromIterable([List.filled(10, 1)]), 200, contentLength: 500)))
      ..useDir(dir);
    expect(await d.fetch(url: url, slug: 's', id: 'a', title: 'A', period: 'p'), isFalse);
    expect(d.isSaved(url), isFalse);
    expect(dir.listSync().where((e) => e.path.contains('.mp3')), isEmpty);

    final d404 = Downloads(MockClient((req) async => http.Response('no', 404)))..useDir(dir);
    expect(await d404.fetch(url: url, slug: 's', id: 'a', title: 'A', period: 'p'), isFalse);
    expect(d404.progress(url), isNull);
  });

  test('sizes read like the site', () {
    expect(sizeLabel(2202009), '2.1 MB');
    expect(sizeLabel(640 * 1024), '640 KB');
  });
}
