/// Addresses the app links to. The website moves to spiritofislam.co.in at launch; until then the preview
/// site serves the same paths (recordings and PDFs under /media, issue pages under /issues).
class SoiConfig {
  static const site = String.fromEnvironment('SOI_SITE', defaultValue: 'https://soi-preview.pages.dev');

  /// The issue data gives most recordings and PDFs as site paths ("/media/audio/2021/…mp3"). A player or
  /// viewer needs the whole address, so a path is put on the site's address; full addresses stay as they are.
  static String abs(String href) {
    if (href.isEmpty || href.contains('://') || href.startsWith('mailto:') || href.startsWith('tel:')) return href;
    return '$site${href.startsWith('/') ? '' : '/'}$href';
  }
}
