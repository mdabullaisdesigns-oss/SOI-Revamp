import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// The app's own line icons, path for path from app/src (24×24 view box).
class SoiIcons {
  static const home = '<path d="M3 11l9-8 9 8v10h-6v-6H9v6H3z"/>';
  static const archive = '<path d="M4 4h3.2v16H4zM9.4 4h3.2v16H9.4zM14.6 5.1l3.1-.8 3.8 15-3.1.8z"/>';
  static const saved = '<path d="M6 3h12v18l-6-4-6 4z"/>';
  static const profile = '<circle cx="12" cy="8" r="4"/><path d="M4 21c1.5-4 4.5-6 8-6s6.5 2 8 6"/>';
  static const back = '<path d="M20 12H5M11 6l-6 6 6 6"/>';
  static const share = '<path d="M12 3v13M7 8l5-5 5 5M5 14v6h14v-6"/>';
  static const menu = '<path d="M4 7h16M4 12h11M4 17h16"/>';
  static const gem = '<path d="M6.5 3.5h11l4 5.5L12 20.5 2.5 9z"/><path d="M2.5 9h19M9 3.5 7.5 9 12 20.5 16.5 9 15 3.5"/>';
  static const close = '<path d="M6 6l12 12M18 6 6 18"/>';
  static const search = '<circle cx="11" cy="11" r="7"/><path d="m20.5 20.5-4.5-4.5"/>';
  static const play = '<path d="M7 4l13 8-13 8z"/>';
  static const check = '<path d="M5 12l5 5 9-10"/>';

  // issue page and player
  static const shuffle =
      '<path d="M3 7h3.5c2.2 0 3.6 1 4.8 3l1.4 2.2c1.2 2 2.6 3 4.8 3H21M17.5 12 21 15.5 17.5 19M3 17h3.5c1.4 0 2.5-.4 3.4-1.3M14.1 8.3c.9-.9 2-1.3 3.4-1.3H21M17.5 3.5 21 7l-3.5 3.5"/>';
  static const headset =
      '<path d="M4 14v-2a8 8 0 0 1 16 0v2"/><rect x="3" y="14" width="4" height="6" rx="1.5"/><rect x="17" y="14" width="4" height="6" rx="1.5"/>';
  static const bookOpen = '<path d="M12 6.5C10 5 7 4.5 3.5 5v13c3.5-.5 6.5 0 8.5 1.5 2-1.5 5-2 8.5-1.5V5C17 4.5 14 5 12 6.5zM12 6.5v13"/>';
  static const hand =
      '<path d="M9 11V5.5a1.5 1.5 0 0 1 3 0V11m0-1.5a1.5 1.5 0 0 1 3 0V11m0-.5a1.5 1.5 0 0 1 3 0V15a6 6 0 0 1-6 6h-.6a6 6 0 0 1-4.9-2.5L4 15.4a1.5 1.5 0 0 1 2.3-1.9L9 16"/>';
  static const chevLeft = '<path d="M15 6l-6 6 6 6"/>';
  static const chevDown = '<path d="M6 9l6 6 6-6"/>';
  static const chevUp = '<path d="M6 15l6-6 6 6"/>';
  static const chevRight = '<path d="M9 6l6 6-6 6"/>';
  static const headphones =
      '<path d="M4 15v-3a8 8 0 0 1 16 0v3"/><rect x="3.5" y="14" width="4" height="6.5" rx="1.6"/><rect x="16.5" y="14" width="4" height="6.5" rx="1.6"/>';
  static const book = '<path d="M3 5.5c3-1.3 6-1.3 9 .5 3-1.8 6-1.8 9-.5V19c-3-1.3-6-1.3-9 .5-3-1.8-6-1.8-9-.5z"/><path d="M12 6v13.5"/>';
  static const quiz = '<path d="M2.5 9.5 12 5l9.5 4.5L12 14z"/><path d="M6.5 11.5V16c3 2 8 2 11 0v-4.5"/>';
  static const pdf = '<path d="M7 3h7l5 5v13H7z"/><path d="M14 3v5h5"/>';
  static const lines = '<path d="M4 6h16M4 10h16M4 14h10M4 18h7"/>';
  static const listAll = '<path d="M4 7h16M4 12h16M4 17h10"/>';
  static const timer = '<circle cx="12" cy="13" r="8"/><path d="M12 9v4l2.5 2M9 2h6"/>';
  static const back10 = '<path d="M3 12a9 9 0 1 0 3-6.7L3 8"/><path d="M3 3v5h5"/>';
  static const fwd10 = '<path d="M21 12a9 9 0 1 1-3-6.7L21 8"/><path d="M21 3v5h-5"/>';
  static const prev = '<path d="M6 5v14M19 5 9 12l10 7z"/>';
  static const next = '<path d="M18 5v14M5 5l10 7-10 7z"/>';
  static const pause = '<path d="M7 5h3.5v14H7zM13.5 5H17v14h-3.5z"/>';
  static const bookmark = '<path d="M6 3h12v18l-6-4-6 4z"/>';
  static const shareUp = '<path d="M12 15V3M7 8l5-5 5 5M5 12v8h14v-8"/>';
  static const arrowOut = '<path d="M7 17 17 7M8 7h9v9"/>';

  // home shortcut circles
  // profile, menu, quiz and pages
  static const sun = '<circle cx="12" cy="12" r="4"/><path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2"/>';
  static const bell = '<path d="M6 16V11a6 6 0 0112 0v5l2 2H4zM10 21h4"/>';
  static const storage = '<rect x="3" y="4" width="18" height="16" rx="2"/><path d="M3 10h18"/>';
  static const info = '<circle cx="12" cy="12" r="9"/><path d="M12 11v6M12 7.5h.01"/>';
  static const help = '<path d="M9 9a3 3 0 115 2c-1 .7-2 1.3-2 3M12 18h.01"/><circle cx="12" cy="12" r="9"/>';
  static const star = '<path d="m12 3 2.7 5.6 6.1.9-4.4 4.3 1 6.1L12 17l-5.4 2.9 1-6.1-4.4-4.3 6.1-.9z"/>';
  static const pen = '<path d="m4 20 4-1L19 8l-3-3L5 16zM14 7l3 3"/>';
  static const logout = '<path d="M15 4h4v16h-4M10 8l-4 4 4 4M6 12h10"/>';
  static const download = '<path d="M12 3v12M7 10l5 5 5-5M5 21h14"/>';
  static const mail = '<rect x="3" y="5" width="18" height="14" rx="2"/><path d="m3.5 7 8.5 6 8.5-6"/>';
  static const flame =
      '<path d="M12 21c-4 0-7-2.7-7-6.6 0-3.4 2.4-5.5 4-7.6.4 1.8 1.4 3 2.6 3.4C11.4 6.6 13 4 15 3c-.3 2.6.8 4.4 2.2 6.1C18.4 10.6 19 12.2 19 14.4 19 18.3 16 21 12 21z"/>';
  static const gemSolid = '<path d="M12 2l4 6-4 14-4-14z"/><path d="M4 8h16l-8 14z" opacity=".6"/>';
  static const qArchive = archive;
  static const qQuotes =
      '<path d="M4.5 4.5h15a1.5 1.5 0 0 1 1.5 1.5v10a1.5 1.5 0 0 1-1.5 1.5H11l-4.5 3.5v-3.5h-2A1.5 1.5 0 0 1 3 16V6a1.5 1.5 0 0 1 1.5-1.5z"/><path d="M8.5 9h2.2v2c0 1.3-.7 2.1-2 2.5M13.3 9h2.2v2c0 1.3-.7 2.1-2 2.5"/>';
  static const qSaved = '<path d="M6 3.5h12a1 1 0 0 1 1 1v16l-7-4.5-7 4.5v-16a1 1 0 0 1 1-1z"/>';
  static const qGems = gem;
  static const qTopics = '<circle cx="12" cy="12" r="8.5"/><path d="M12 3.5v8.5l6 6"/>';
  static const qSearch = search;
  static const qAbout =
      '<circle cx="9" cy="8" r="3.5"/><path d="M2.5 20.5v-1A4.5 4.5 0 0 1 7 15h4a4.5 4.5 0 0 1 4.5 4.5v1M16 4.6a3.5 3.5 0 0 1 0 6.8M18.5 15.2a4.5 4.5 0 0 1 3 4.3v1"/>';
  static const qContact = '<rect x="3" y="5" width="18" height="14" rx="2"/><path d="m3.5 7 8.5 6 8.5-6"/>';

  // quote of the day (filled icons from site.js)
  static const fListen = '<path d="M3 9v6h4l5 4V5L7 9zm13.5 3A4.5 4.5 0 0 0 14 8v8a4.5 4.5 0 0 0 2.5-4M14 3.2v2.1a7 7 0 0 1 0 13.4v2.1a9 9 0 0 0 0-17.6"/>';
  static const fStop = '<path d="M6 6h12v12H6z"/>';
  static const fCopy =
      '<path d="M20 8h-9a1 1 0 0 0-1 1v11a1 1 0 0 0 1 1h9a1 1 0 0 0 1-1V9a1 1 0 0 0-1-1m-1 11h-7v-9h7zM4 3h9a1 1 0 0 1 1 1v2h-2V5H5v9h1v2H4a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1"/>';
  static const fShare =
      '<path d="M18 16.08c-.76 0-1.44.3-1.96.77L8.91 12.7c.05-.23.09-.46.09-.7s-.04-.47-.09-.7l7.05-4.11A2.99 2.99 0 0 0 21 5a3 3 0 1 0-5.91.7L8.04 9.81A2.99 2.99 0 0 0 3 12a3 3 0 0 0 5.04 2.19l7.12 4.16c-.05.21-.08.43-.08.65A2.92 2.92 0 1 0 18 16.08M18 4a1 1 0 1 1 0 2 1 1 0 0 1 0-2M6 13a1 1 0 1 1 0-2 1 1 0 0 1 0 2m12 7a1 1 0 1 1 0-2 1 1 0 0 1 0 2"/>';
  static const fRand = '<path d="M10.6 9.2 5.4 4 4 5.4l5.2 5.2zM14.5 4l2 2L4 18.6 5.4 20 18 7.5l2 2V4zm.3 9.4-1.4 1.4 3.1 3.1-2 2.1H20v-5.5l-2 2z"/>';
  static const fSave = '<path d="M17 2H7a2 2 0 0 0-2 2v17.4a.6.6 0 0 0 .95.5L12 18l6.05 3.9a.6.6 0 0 0 .95-.5V4a2 2 0 0 0-2-2m0 16.5-5-3.2-5 3.2V4h10z"/>';
  static const fSaveOn = '<path d="M17 2H7a2 2 0 0 0-2 2v17.4a.6.6 0 0 0 .95.5L12 18l6.05 3.9a.6.6 0 0 0 .95-.5V4a2 2 0 0 0-2-2"/>';
  static const quoteMark =
      '<path d="M5 6.5A1.5 1.5 0 0 1 6.5 5h2A1.5 1.5 0 0 1 10 6.5V11c0 3.4-1.5 5.8-4.6 7.2M14 6.5A1.5 1.5 0 0 1 15.5 5h2A1.5 1.5 0 0 1 19 6.5V11c0 3.4-1.5 5.8-4.6 7.2M5 11h5M14 11h5"/>';
}

/// Draws one of the icons above. Line icons by default; [filled] for the solid ones.
class SoiIcon extends StatelessWidget {
  const SoiIcon(this.paths, {super.key, this.size = 24, this.color, this.stroke = 1.8, this.filled = false, this.fill, this.semanticLabel});

  final String paths;
  final double size;
  final Color? color;
  final double stroke;
  final bool filled;
  final Color? fill; // a line icon whose shapes are also filled
  final String? semanticLabel;

  static String _hex(Color c) {
    final v = c.toARGB32();
    return '#${(v & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
  }

  static double _alpha(Color c) => ((c.toARGB32() >> 24) & 0xFF) / 255.0;

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? const Color(0xFF173A48);
    final attrs = filled
        ? 'fill="${_hex(c)}" fill-opacity="${_alpha(c)}" stroke="none"'
        : 'fill="${fill == null ? 'none' : _hex(fill!)}" stroke="${_hex(c)}" stroke-opacity="${_alpha(c)}" '
              'stroke-width="$stroke" stroke-linecap="round" stroke-linejoin="round"';
    final svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"><g $attrs>$paths</g></svg>';
    return SizedBox(
      width: size,
      height: size,
      child: SvgPicture.string(svg, width: size, height: size, semanticsLabel: semanticLabel),
    );
  }
}
