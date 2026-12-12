/// Addresses the app links to. The website moves to spiritofislam.co.in at launch; until then the preview
/// site serves the same paths (PDFs under /media/pdfs, issue pages under /issues).
class SoiConfig {
  static const site = String.fromEnvironment('SOI_SITE', defaultValue: 'https://soi-preview.pages.dev');
}
