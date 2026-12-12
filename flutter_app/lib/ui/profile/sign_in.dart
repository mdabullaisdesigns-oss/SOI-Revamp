import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/icons.dart';
import '../../app/theme.dart';
import '../../data/auth.dart';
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

/// the ways to sign in on this phone (Apple needs an Apple developer account set up in Firebase first)
const signInKinds = ['google', 'email'];

/// Start a sign-in from any button. Returns true once signed in.
Future<bool> startSignIn(BuildContext context, String kind) async {
  if (kind == 'email') {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const EmailSignIn(),
        settings: const RouteSettings(name: 'signin'),
      ),
    );
    return ok ?? false;
  }
  final nav = Navigator.of(context, rootNavigator: true);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: const Color(0x8C0A1C25),
    builder: (_) => const Center(child: CircularProgressIndicator(color: SoiColors.gold)),
  );
  final msg = await Auth.instance.google();
  nav.pop();
  if (!context.mounted) return msg == null;
  if (msg == null) {
    toast(context, 'Signed in. Welcome, ${Auth.instance.user?.displayName ?? 'reader'}');
    return true;
  }
  if (msg.isNotEmpty) toast(context, msg);
  return false;
}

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
          for (final k in signInKinds) ...[
            SignButton(
              kind: k,
              onTap: () async {
                final ok = await startSignIn(c, k);
                if (ok && c.mounted) Navigator.of(c).pop();
              },
            ),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 4),
          Text(
            'We only use your name and email to keep your reading safe. You can delete your account at any time in Profile.',
            textAlign: TextAlign.center,
            style: jakarta(12.5, h: 1.45, c: SoiColors.cream.withValues(alpha: .6)),
          ),
        ],
      ),
    ),
  );
}

/// Sign in with email: sign in, create an account, or get a link to reset the password.
class EmailSignIn extends StatefulWidget {
  const EmailSignIn({super.key, this.startCreate = false});
  final bool startCreate;

  @override
  State<EmailSignIn> createState() => _EmailSignInState();
}

class _EmailSignInState extends State<EmailSignIn> {
  late bool _create = widget.startCreate;
  final _name = TextEditingController(), _email = TextEditingController(), _pass = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _busy = false, _hide = true;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final a = Auth.instance;
    final msg = _create ? await a.emailCreate(_name.text, _email.text, _pass.text) : await a.emailSignIn(_email.text, _pass.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (msg == null) {
      toast(context, _create ? 'Your account is ready. Welcome!' : 'Signed in. Welcome back');
      Navigator.of(context).pop(true);
    } else {
      setState(() => _error = msg);
    }
  }

  Future<void> _reset() async {
    final e = _email.text.trim();
    if (!e.contains('@')) {
      setState(() => _error = 'Type your email above, then tap “Forgotten password?” again.');
      return;
    }
    setState(() => _busy = true);
    final msg = await Auth.instance.resetPassword(e);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = msg;
    });
    if (msg == null) toast(context, 'We have sent a link to $e to set a new password');
  }

  InputDecoration _dec(String label, {Widget? suffix}) => InputDecoration(
    labelText: label,
    filled: true,
    fillColor: Colors.white,
    suffixIcon: suffix,
    labelStyle: jakarta(14, c: SoiColors.muted),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: SoiColors.lineSoft),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: SoiColors.lineSoft),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: SoiColors.teal, width: 1.6),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: SoiColors.sheet,
        body: Form(
          key: _form,
          child: ListView(
            padding: EdgeInsets.fromLTRB(22, mq.padding.top + 10, 22, mq.padding.bottom + 30),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Pressable(
                  label: 'Back',
                  onTap: () => Navigator.of(context).maybePop(),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: SoiColors.lineSoft),
                    ),
                    child: const Center(child: SoiIcon(SoiIcons.back, size: 20, color: SoiColors.tealDark)),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text(_create ? 'Create your account' : 'Sign in with email', style: cita(30, h: 1.15, c: SoiColors.tealDark)),
              const SizedBox(height: 8),
              Text(
                _create ? 'Keep your reading, saved articles and gems safe on every device.' : 'Welcome back. Pick up where you left off.',
                style: jakarta(14.5, h: 1.5, c: SoiColors.muted),
              ),
              const SizedBox(height: 24),
              if (_create) ...[
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  decoration: _dec('Your name'),
                  style: jakarta(15.5, c: SoiColors.tealDark),
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                decoration: _dec('Email'),
                style: jakarta(15.5, c: SoiColors.tealDark),
                validator: (v) => (v ?? '').trim().contains(RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')) ? null : 'Please type a valid email address',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _pass,
                obscureText: _hide,
                textInputAction: TextInputAction.done,
                autofillHints: [_create ? AutofillHints.newPassword : AutofillHints.password],
                onFieldSubmitted: (_) => _go(),
                decoration: _dec(
                  _create ? 'Choose a password (6 or more characters)' : 'Password',
                  suffix: IconButton(
                    tooltip: _hide ? 'Show password' : 'Hide password',
                    onPressed: () => setState(() => _hide = !_hide),
                    icon: Text(
                      _hide ? 'Show' : 'Hide',
                      style: jakarta(12.5, w: FontWeight.w700, c: SoiColors.teal),
                    ),
                  ),
                ),
                style: jakarta(15.5, c: SoiColors.tealDark),
                validator: (v) => (v ?? '').length >= 6 ? null : 'At least 6 characters, please',
              ),
              if (!_create)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _busy ? null : _reset,
                    child: Text(
                      'Forgotten password?',
                      style: jakarta(13.5, w: FontWeight.w700, c: SoiColors.teal),
                    ),
                  ),
                ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Semantics(
                  liveRegion: true,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: const Color(0xFFFCEBEE), borderRadius: BorderRadius.circular(12)),
                    child: Text(
                      _error!,
                      style: jakarta(13.5, h: 1.45, w: FontWeight.w600, c: const Color(0xFF9B1C33)),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              Pressable(
                label: _create ? 'Create account' : 'Sign in',
                onTap: _busy ? null : _go,
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(color: SoiColors.teal, borderRadius: BorderRadius.circular(99)),
                  alignment: Alignment.center,
                  child: _busy
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                      : Text(
                          _create ? 'Create account' : 'Sign in',
                          style: jakarta(15.5, w: FontWeight.w700, c: Colors.white),
                        ),
                ),
              ),
              const SizedBox(height: 14),
              Center(
                child: TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                          _create = !_create;
                          _error = null;
                        }),
                  child: Text(
                    _create ? 'I already have an account – sign in' : 'New here? Create an account',
                    style: jakarta(14, w: FontWeight.w700, c: SoiColors.tealDark),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The reader's round picture: their Google photo, or the first letter of their name on gold.
class AccountAvatar extends StatelessWidget {
  const AccountAvatar({super.key, required this.name, this.photo, this.size = 36, this.ring = 0});
  final String name;
  final String? photo;
  final double size, ring;

  @override
  Widget build(BuildContext context) {
    final letter = Text(name.isEmpty ? '?' : name.characters.first.toUpperCase(), style: cita(size * .42, c: SoiColors.tealDark));
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: SoiColors.gold,
        shape: BoxShape.circle,
        border: ring > 0 ? Border.all(color: Colors.white.withValues(alpha: .35), width: ring) : null,
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: photo == null || photo!.isEmpty
          ? letter
          : Image.network(
              photo!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Center(child: letter),
            ),
    );
  }
}
