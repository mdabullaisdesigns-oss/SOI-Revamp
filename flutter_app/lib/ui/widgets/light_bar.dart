import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/icons.dart';
import '../../app/theme.dart';
import 'common.dart';

/// Page background of the light screens (Archive, Search, Topics): `#F7F6F0`.
const pageBg = Color(0xFFF7F6F0);

/// Dark status bar icons over a light screen.
Widget darkStatus(Widget child) => AnnotatedRegion<SystemUiOverlayStyle>(
  value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
  child: child,
);

/// The light top bar of the inner screens: back arrow, a centred title, and room for one button on the right.
class LightBar extends StatelessWidget {
  const LightBar({super.key, required this.title, this.onBack, this.trailing, this.serif = false, this.line = true, this.color = pageBg});

  final String title;
  final VoidCallback? onBack;
  final Widget? trailing;

  /// Cita title on the left (Topics, Search) instead of a small centred one (Archive)
  final bool serif;
  final bool line;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          height: top + 56,
          padding: EdgeInsets.fromLTRB(10, top, 10, 0),
          decoration: BoxDecoration(
            color: color.withValues(alpha: .94),
            border: line ? const Border(bottom: BorderSide(color: SoiColors.lineSoft, width: .8)) : null,
          ),
          child: Row(
            children: [
              if (onBack != null)
                Pressable(
                  label: 'Back',
                  onTap: onBack,
                  child: SizedBox(
                    width: 42,
                    height: 42,
                    child: Center(
                      child: serif
                          ? Container(
                              width: 40,
                              height: 40,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [BoxShadow(color: Color(0x2612323E), blurRadius: 14, offset: Offset(0, 4), spreadRadius: -6)],
                              ),
                              child: const SoiIcon(SoiIcons.chevLeft, size: 20, color: SoiColors.tealDark, stroke: 2),
                            )
                          : const SoiIcon(SoiIcons.back, size: 22, color: SoiColors.tealDark, stroke: 1.9),
                    ),
                  ),
                )
              else
                const SizedBox(width: 42),
              Expanded(
                child: serif
                    ? Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: Semantics(
                          header: true,
                          child: Text(title, style: cita(22, c: SoiColors.tealDark)),
                        ),
                      )
                    : Center(
                        child: Semantics(
                          header: true,
                          child: Text(
                            title,
                            style: jakarta(14.5, w: FontWeight.w700, c: SoiColors.tealDark),
                          ),
                        ),
                      ),
              ),
              SizedBox(width: 42, child: trailing),
            ],
          ),
        ),
      ),
    );
  }
}

/// A pill that looks like a search field and opens Search.
class SearchPill extends StatelessWidget {
  const SearchPill({super.key, required this.hint, required this.onTap});
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: hint,
      onTap: onTap,
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: SoiColors.lineSoft),
        ),
        child: Row(
          children: [
            const SoiIcon(SoiIcons.search, size: 20, color: SoiColors.teal, stroke: 2),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                hint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: jakarta(14, c: const Color(0xFF8A9499)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
