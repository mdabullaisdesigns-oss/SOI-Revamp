import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/icons.dart';
import '../../app/theme.dart';
import '../widgets/common.dart';

const googleG =
    '<svg viewBox="0 0 48 48" xmlns="http://www.w3.org/2000/svg"><path fill="#EA4335" d="M24 9.5c3.5 0 6.6 1.2 9 3.5l6.7-6.7C35.6 2.4 30.2 0 24 0 14.6 0 6.6 5.4 2.6 13.2l7.8 6c1.9-5.6 7.2-9.7 13.6-9.7z"/><path fill="#4285F4" d="M46.5 24.5c0-1.6-.1-3.1-.4-4.5H24v9h12.7c-.6 3-2.3 5.5-4.8 7.2l7.6 5.9c4.4-4.1 7-10.1 7-17.6z"/><path fill="#FBBC05" d="M10.4 28.8c-.5-1.4-.8-3-.8-4.8s.3-3.3.8-4.8l-7.8-6C1 16.5 0 20.1 0 24s1 7.5 2.6 10.8z"/><path fill="#34A853" d="M24 48c6.5 0 11.9-2.1 15.9-5.8l-7.6-5.9c-2.1 1.4-4.9 2.3-8.3 2.3-6.4 0-11.8-4.3-13.7-10l-7.8 6C6.6 42.6 14.6 48 24 48z"/></svg>';

const appleLogo =
    '<svg viewBox="0 0 17 20" xmlns="http://www.w3.org/2000/svg"><path fill="currentColor" d="M14.1 10.6c0-2.6 2.1-3.8 2.2-3.9-1.2-1.8-3.1-2-3.7-2-1.6-.2-3.1.9-3.9.9-.8 0-2-.9-3.4-.9C3.6 4.8 2 5.8 1.1 7.4c-1.8 3.2-.5 7.9 1.3 10.5.9 1.3 1.9 2.7 3.2 2.6 1.3-.1 1.8-.8 3.3-.8s2 .8 3.4.8c1.4 0 2.3-1.3 3.1-2.6 1-1.5 1.4-2.9 1.4-3-.1 0-2.7-1-2.7-4.3zM11.6 3c.7-.9 1.2-2 1.1-3.2-1 0-2.3.7-3 1.5-.7.8-1.2 2-1.1 3.1 1.2.1 2.3-.6 3-1.4z"/></svg>';

/// One of the three sign-in buttons (white Google and Apple, dark-glass email), as on the welcome tour.
class SignButton extends StatelessWidget {
  const SignButton({super.key, required this.kind, required this.onTap, this.onDark = true});

  final String kind; // google, apple, email
  final VoidCallback onTap;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final white = kind != 'email';
    final label = switch (kind) {
      'google' => 'Continue with Google',
      'apple' => 'Continue with Apple',
      _ => 'Continue with email',
    };
    final fg = white ? const Color(0xFF1B1B1B) : (onDark ? Colors.white : SoiColors.tealDark);
    return Pressable(
      label: label,
      onTap: onTap,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: white ? Colors.white : (onDark ? Colors.white.withValues(alpha: .1) : Colors.transparent),
          borderRadius: BorderRadius.circular(99),
          border: white ? null : Border.all(color: onDark ? Colors.white.withValues(alpha: .35) : SoiColors.teal, width: 1.4),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            switch (kind) {
              'google' => SvgPicture.string(googleG, width: 18, height: 18),
              'apple' => SvgPicture.string(appleLogo, height: 18, colorFilter: ColorFilter.mode(fg, BlendMode.srcIn)),
              _ => SoiIcon(SoiIcons.mail, size: 18, color: fg),
            },
            const SizedBox(width: 9),
            Text(
              label,
              style: jakarta(14.5, w: FontWeight.w700, c: fg),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sign-in itself arrives with Firebase. Until then the buttons say so, as the current app does.
void signInSoon(BuildContext context) => toast(context, 'Coming with sign-in');

/// The sign-in sheet opened from Profile, the menu and the home Sign in button.
Future<void> showSignIn(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: SoiColors.tealDark,
    showDragHandle: true,
    useSafeArea: true,
    builder: (c) => Padding(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Your SOI, on every device',
            textAlign: TextAlign.center,
            style: cita(26, c: Colors.white),
          ),
          const SizedBox(height: 8),
          Text(
            'Sign in to keep your progress, saved articles and gems on every phone and on the website.',
            textAlign: TextAlign.center,
            style: jakarta(14, h: 1.5, c: SoiColors.cream.withValues(alpha: .85)),
          ),
          const SizedBox(height: 20),
          for (final k in const ['google', 'apple', 'email']) ...[SignButton(kind: k, onTap: () => signInSoon(c)), const SizedBox(height: 10)],
          const SizedBox(height: 4),
          Text(
            'Sign-in is being switched on. Everything you read is kept on this phone until then.',
            textAlign: TextAlign.center,
            style: jakarta(12.5, h: 1.45, c: SoiColors.cream.withValues(alpha: .6)),
          ),
        ],
      ),
    ),
  );
}
