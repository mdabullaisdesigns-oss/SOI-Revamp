/// The owner's nature photos (site/photos/n: checked, no people). Same rules as the current app's
/// experience.js: every place on a screen gets its own photo, and the same key always gets the same one.
library;

/// JavaScript's `h = (h * 31 + c) | 0` hash, so the photos match the current app.
int jsHash(String s, {int seed = 7}) {
  var h = seed;
  for (final c in s.codeUnits) {
    h = (h * 31 + c).toSigned(32);
  }
  return h.abs();
}

/// Topic photos (TOPICS in experience.js); these are never used for anything else.
const topics = <(String, String)>[
  ('God', 't-god'),
  ('Knowledge & Wisdom', 'n15'),
  ('Peace', 'n04'),
  ('Prayer & Worship', 'n47'),
  ('Hereafter', 'n41'),
  ('Patience', 'n05'),
  ('Gratitude', 'n01'),
  ('Character', 'n37'),
  ('Positive Thinking', 'n49'),
  ('Quran & the Prophet', 'n06'),
  ('Society & Family', 'n14'),
  ("Life's Purpose", 'n43'),
];

final _all = [for (var i = 1; i <= 49; i++) 'n${i.toString().padLeft(2, '0')}'];

/// One picker per screen, like the current app's USED map.
class PhotoPicker {
  final Map<String, String> _used = {};

  String take(String key) {
    final have = _used[key];
    if (have != null) return have;
    final taken = {..._used.values, for (final t in topics) t.$2};
    final start = jsHash(key) % _all.length;
    for (var i = 0; i < _all.length; i++) {
      final n = _all[(start + i) % _all.length];
      if (!taken.contains(n)) return _used[key] = n;
    }
    return _used[key] = _all[start];
  }

  /// asset path of the photo for [key]; [small] is the 700 px version for cards
  String path(String key, {bool small = false}) => natureAsset(take(key), small: small);
}

String natureAsset(String name, {bool small = false}) => 'assets/photos/n/$name${small ? '-s' : ''}.webp';

/// A path the website uses ("/assets/photos/hero.webp") -> the asset inside the app.
String assetForWebPath(String p) {
  if (p.startsWith('/assets/issue/')) return 'assets/content/issue/${p.substring('/assets/issue/'.length)}';
  if (p.startsWith('/assets/')) return p.substring(1);
  return p;
}
