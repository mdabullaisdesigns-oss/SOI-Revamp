/// The website's two-step contact form, drawn natively: name, email, topic, message and the security check
/// ("Send me a code"), then the 6-digit code from the email ("Send my message"). It posts to the same
/// /api/contact as the website, with the same fields, so the website's spam checks apply unchanged.
library;

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../app/config.dart';
import '../../app/icons.dart';
import '../../app/nav.dart';
import '../../app/theme.dart';
import '../widgets/common.dart';

const contactSubjects = [
  'A question about an article',
  'The magazine or a subscription',
  'Audio or the website',
  'Children’s Corner',
  'Feedback or a suggestion',
  'Something else',
];

/// Cloudflare Turnstile site key (public; the same one the website uses, from site/menu.json)
const turnstileKey = '0x4AAAAAAGIBInyu6HviBmV-';

enum _Stage { form, code, done }

class ContactForm extends StatefulWidget {
  const ContactForm({super.key, this.topic, this.client});

  final String? topic;

  /// tests pass their own
  final http.Client? client;

  @override
  State<ContactForm> createState() => _ContactFormState();
}

class _ContactFormState extends State<ContactForm> {
  final _name = TextEditingController(), _email = TextEditingController(), _msg = TextEditingController(), _code = TextEditingController();
  late String? _subject = contactSubjects.contains(widget.topic) ? widget.topic : null;
  bool _open = false, _busy = false, _err = false;
  String _out = '', _token = '', _ts = '';
  _Stage _stage = _Stage.form;
  final int _t = DateTime.now().millisecondsSinceEpoch;
  final _check = GlobalKey<_TurnstileState>();

  @override
  void initState() {
    super.initState();
    _msg.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    for (final c in [_name, _email, _msg, _code]) {
      c.dispose();
    }
    super.dispose();
  }

  void _say(String t, {bool err = false}) => setState(() {
    _out = t;
    _err = err;
  });

  Future<Map<String, dynamic>> _post(String step) async {
    setState(() => _busy = true);
    _say(step == 'code' ? 'Sending the code…' : 'Sending your message…');
    Map<String, dynamic> j;
    try {
      final req = http.MultipartRequest('POST', Uri.parse('${SoiConfig.site}/api/contact'))
        ..fields.addAll({
          'name': _name.text.trim(),
          'email': _email.text.trim(),
          'subject': _subject ?? '',
          'message': _msg.text,
          'website': '',
          't': '$_t',
          'step': step,
          'token': _token,
          'code': _code.text.trim(),
          'cf-turnstile-response': _ts,
        });
      final client = widget.client ?? http.Client();
      final res = await http.Response.fromStream(await client.send(req).timeout(const Duration(seconds: 30)));
      j = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      j = {'ok': false, 'error': 'No connection. Please try again.'};
    }
    if (!mounted) return j;
    setState(() => _busy = false);
    _ts = '';
    _check.currentState?.reset(); // a security-check answer works once
    return j;
  }

  Future<void> _sendCode() async {
    FocusScope.of(context).unfocus();
    final email = _email.text.trim();
    if (_name.text.trim().isEmpty || !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(email)) {
      return _say('Please give your name and a valid email.', err: true);
    }
    if (_subject == null) return _say('Please choose what your message is about.', err: true);
    if (_msg.text.trim().length < 10) return _say('Please write a little more in your message.', err: true);
    final j = await _post('code');
    if (!mounted) return;
    if (j['ok'] != true) return _say((j['error'] as String?) ?? 'Please try again.', err: true);
    _token = (j['token'] as String?) ?? '';
    setState(() => _stage = _Stage.code);
    _say('');
  }

  Future<void> _sendMessage() async {
    FocusScope.of(context).unfocus();
    if (!RegExp(r'^\d{6}$').hasMatch(_code.text.trim())) return _say('Please type the 6-digit code from the email.', err: true);
    final j = await _post('send');
    if (!mounted) return;
    if (j['ok'] != true) return _say((j['error'] as String?) ?? 'Please try again.', err: true);
    setState(() => _stage = _Stage.done);
  }

  InputDecoration _deco({String? hint}) => InputDecoration(
    hintText: hint,
    hintStyle: jakarta(15, w: FontWeight.w500, c: SoiColors.muted.withValues(alpha: .7)),
    filled: true,
    fillColor: Colors.white,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Color(0xFFDEDACB)),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: SoiColors.teal, width: 2),
    ),
  );

  Widget _label(String t, Widget field) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          t,
          style: jakarta(13, w: FontWeight.w600, c: SoiColors.tealDark),
        ),
        const SizedBox(height: 6),
        field,
      ],
    ),
  );

  Widget _field(TextEditingController c, String label, {TextInputType? type, String? autofill, int lines = 1, int? max, String? hint}) => _label(
    label,
    TextField(
      controller: c,
      keyboardType: type,
      maxLines: lines,
      minLines: lines,
      maxLength: max,
      buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
      autofillHints: autofill == null ? null : [autofill],
      style: jakarta(15, w: FontWeight.w500, c: SoiColors.tealDark),
      decoration: _deco(hint: hint),
    ),
  );

  Widget _button(String t, VoidCallback? onTap) => Pressable(
    scale: .98,
    label: t,
    onTap: _busy ? null : onTap,
    child: Container(
      height: 52,
      decoration: BoxDecoration(color: _busy ? SoiColors.teal.withValues(alpha: .6) : SoiColors.teal, borderRadius: BorderRadius.circular(16)),
      child: Center(
        child: Text(
          t,
          style: jakarta(15, w: FontWeight.w700, c: Colors.white),
        ),
      ),
    ),
  );

  Widget _status() => _out.isEmpty
      ? const SizedBox()
      : Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Semantics(
            liveRegion: true,
            child: Text(
              _out,
              style: jakarta(13.5, w: FontWeight.w600, h: 1.45, c: _err ? SoiColors.crimson : SoiColors.green),
            ),
          ),
        );

  Widget _topic() => _label(
    'What is your message about?',
    Column(
      children: [
        Pressable(
          scale: .99,
          label: 'What is your message about? ${_subject ?? 'Choose a topic'}',
          onTap: () => setState(() => _open = !_open),
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _open ? SoiColors.teal : const Color(0xFFDEDACB), width: _open ? 2 : 1),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _subject ?? 'Choose a topic',
                    style: jakarta(15, w: FontWeight.w500, c: SoiColors.tealDark),
                  ),
                ),
                AnimatedRotation(
                  turns: _open ? .5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: const SoiIcon(SoiIcons.chevDown, size: 20, color: SoiColors.tealDark, stroke: 2),
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: !_open
              ? const SizedBox(width: double.infinity)
              : Container(
                  margin: const EdgeInsets.only(top: 6),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFDEDACB)),
                    boxShadow: const [BoxShadow(color: Color(0x1F173A48), blurRadius: 24, offset: Offset(0, 10), spreadRadius: -10)],
                  ),
                  child: Column(
                    children: [
                      for (final s in contactSubjects)
                        Semantics(
                          selected: s == _subject,
                          child: Pressable(
                            scale: 1,
                            label: s,
                            onTap: () => setState(() {
                              _subject = s;
                              _open = false;
                            }),
                            child: Container(
                              width: double.infinity,
                              color: s == _subject ? const Color(0xFFEEF3F4) : Colors.transparent,
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                              child: Text(
                                s,
                                style: jakarta(14.5, w: s == _subject ? FontWeight.w700 : FontWeight.w500, c: SoiColors.tealDark),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final step = switch (_stage) {
      _Stage.form => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _field(_name, 'Your name', autofill: AutofillHints.name, max: 120),
          _field(_email, 'Your email', type: TextInputType.emailAddress, autofill: AutofillHints.email, max: 200),
          _topic(),
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: _field(_msg, 'Message', lines: 6, max: 3000, hint: 'Write your question or message here (plain text).'),
          ),
          Transform.translate(
            offset: const Offset(0, -10),
            child: Text('${_msg.text.length} / 3000', style: jakarta(12, c: SoiColors.muted)),
          ),
          Turnstile(key: _check, onToken: (t) => _ts = t),
          const SizedBox(height: 10),
          _button('Send me a code', _sendCode),
          _status(),
        ],
      ),
      _Stage.code => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(text: 'We have sent a 6-digit code to '),
                TextSpan(
                  text: _email.text.trim(),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const TextSpan(text: '. Please check your inbox (and the spam folder) and type it here. The code works for 15 minutes.'),
              ],
            ),
            style: jakarta(14.5, h: 1.6, c: const Color(0xFF2D4651)),
          ),
          const SizedBox(height: 14),
          _label(
            'Code from the email',
            TextField(
              controller: _code,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              maxLength: 6,
              buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
              style: jakarta(20, w: FontWeight.w700, ls: 6, c: SoiColors.tealDark),
              decoration: _deco(),
            ),
          ),
          _button('Send my message', _sendMessage),
          const SizedBox(height: 4),
          Center(
            child: Pressable(
              label: 'Edit the message',
              onTap: () => setState(() {
                _stage = _Stage.form;
                _out = '';
              }),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Text(
                  'Edit the message',
                  style: jakarta(14, w: FontWeight.w700, c: SoiColors.teal).copyWith(decoration: TextDecoration.underline, decorationColor: SoiColors.gold),
                ),
              ),
            ),
          ),
          _status(),
        ],
      ),
      _Stage.done => Text.rich(
        const TextSpan(
          children: [
            TextSpan(
              text: 'Thank you. ',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            TextSpan(text: 'Your message has reached Spirit of Islam. We will reply to you by email, in sha Allah.'),
          ],
        ),
        style: jakarta(15.5, h: 1.65, c: const Color(0xFF2D4651)),
      ),
    };
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: SoiColors.lineSoft),
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: KeyedSubtree(key: ValueKey(_stage), child: step),
            ),
          ),
          const SizedBox(height: 22),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: SoiColors.lineSoft),
            ),
            child: DefaultTextStyle(
              style: jakarta(13, h: 1.55, c: SoiColors.muted),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Why a code? ',
                          style: jakarta(13, w: FontWeight.w700, c: SoiColors.tealDark),
                        ),
                        const TextSpan(
                          text: 'Many promotional and automated messages were sent through our old form. A short code sent to your email shows us that a real person wrote the message, and that the reply address is really yours.',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final l in const [
                    'Your name and email are used only to reply to you. They are never shown publicly or shared.',
                    'Promotional messages (SEO, marketing, crypto and the like) are blocked automatically.',
                    'Messages with more than two links are not accepted.',
                    'Please write in plain text; up to 3,000 characters.',
                  ])
                    Padding(
                      padding: const EdgeInsets.only(left: 6, bottom: 4),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('•  '),
                          Expanded(child: Text(l)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Pressable(
              label: 'Or write to developer@spiritofislam.co.in',
              onTap: () => Nav.link('mailto:developer@spiritofislam.co.in'),
              child: Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: 'Or write to '),
                    TextSpan(
                      text: 'developer@spiritofislam.co.in',
                      style: jakarta(13, w: FontWeight.w700, c: SoiColors.teal),
                    ),
                  ],
                ),
                style: jakarta(13, c: SoiColors.muted),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The Cloudflare security check in a small web view, as on the website. Its answer (a token) is
/// sent back to the form. Where there is no web view (tests), a still placeholder takes its place.
class Turnstile extends StatefulWidget {
  const Turnstile({super.key, required this.onToken});

  final ValueChanged<String> onToken;

  @override
  State<Turnstile> createState() => _TurnstileState();
}

class _TurnstileState extends State<Turnstile> {
  WebViewController? _c;
  bool _failed = false;

  static const _html =
      '''<!doctype html><html><head><meta name="viewport" content="width=device-width,initial-scale=1">
<style>html,body{margin:0;padding:0;background:transparent;overflow:hidden}</style>
<script src="https://challenges.cloudflare.com/turnstile/v0/api.js?onload=soiGo&render=explicit" async defer></script></head>
<body><div id="t"></div><script>
function soiGo(){turnstile.render('#t',{sitekey:'$turnstileKey',theme:'light',size:'flexible',
callback:function(t){SoiCheck.postMessage(t)},'expired-callback':function(){SoiCheck.postMessage('')},
'error-callback':function(){SoiCheck.postMessage('!error')}});}
</script></body></html>''';

  @override
  void initState() {
    super.initState();
    if (WebViewPlatform.instance == null) return;
    try {
      _c = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(const Color(0x00000000))
        ..addJavaScriptChannel(
          'SoiCheck',
          onMessageReceived: (m) {
            if (m.message == '!error') {
              if (mounted) setState(() => _failed = true);
              widget.onToken('');
            } else {
              widget.onToken(m.message);
            }
          },
        )
        ..loadHtmlString(_html, baseUrl: SoiConfig.site);
    } catch (_) {
      _c = null;
    }
  }

  void reset() {
    _c?.runJavaScript('try{turnstile.reset()}catch(e){}');
    if (_failed) setState(() => _failed = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 68,
          child: c == null
              ? Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFDEDACB)),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    children: [
                      const SoiIcon(SoiIcons.check, size: 20, color: SoiColors.green, stroke: 2.4),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Security check',
                          style: jakarta(14, w: FontWeight.w600, c: SoiColors.tealDark),
                        ),
                      ),
                      Text(
                        'Cloudflare',
                        style: jakarta(11, w: FontWeight.w700, c: SoiColors.muted),
                      ),
                    ],
                  ),
                )
              : WebViewWidget(controller: c),
        ),
        if (_failed)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('The security check could not load. Please check the connection.', style: jakarta(12.5, c: SoiColors.crimson)),
          ),
      ],
    );
  }
}
