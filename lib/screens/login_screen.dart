import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/api_client.dart';
import '../core/app_state.dart';
import '../core/config.dart';
import '../core/theme.dart';
import '../main.dart';
import '../widgets/ui.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _id = TextEditingController();
  final _pw = TextEditingController();
  bool _hide = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _id.dispose();
    _pw.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final app = context.appRead;
    FocusScope.of(context).unfocus();
    if (_id.text.trim().isEmpty || _pw.text.isEmpty) {
      setState(() => _error = app.t('fillBoth'));
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await app.signIn(_id.text.trim(), _pw.text);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.offline
          ? app.t('offline')
          : e.code == 'login_route_missing'
              ? app.t('loginUnavailable')
              : (e.message.startsWith('HTTP') ? app.t('somethingWrong') : e.message));
    } catch (_) {
      if (mounted) setState(() => _error = app.t('somethingWrong'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgot() async {
    final text = Uri.encodeComponent('${context.t('forgotText')}${_id.text.trim()}');
    await launchUrl(Uri.parse('https://wa.me/${AppConfig.whatsappNumber}?text=$text'), mode: LaunchMode.externalApplication);
  }

  Future<void> _register() async {
    await launchUrl(Uri.parse('${AppConfig.baseUrl}/register'), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final expired = app.sessionExpired;
    final topics = app.t('topics').split('|');
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: HM.bg,
        body: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // Light top: brand, language and the big heading.
            Container(
              color: HM.paper,
              padding: EdgeInsets.fromLTRB(24, MediaQuery.paddingOf(context).top + 14, 24, 64),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const AppLogo(size: 42),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text('HM Maths', style: TextStyle(color: HM.paperInk, fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
                  ),
                  const LanguageToggle(),
                ]),
                const SizedBox(height: 30),
                Text.rich(
                  TextSpan(children: [
                    TextSpan(text: '${app.t('heroLine1')}\n'),
                    TextSpan(text: app.t('heroLine2'), style: const TextStyle(color: HM.primary)),
                  ]),
                  style: const TextStyle(color: HM.paperInk, fontSize: 38, fontWeight: FontWeight.w700, height: 1.1, letterSpacing: -1.4),
                ),
                const SizedBox(height: 12),
                Text(app.t('heroSub'), style: const TextStyle(color: HM.paperMuted, fontSize: 16, height: 1.45)),
              ].staggered(startMs: 60, stepMs: 50)),
            ),
            // Dark panel with rounded top.
            Transform.translate(
              offset: const Offset(0, -36),
              child: Container(
                decoration: const BoxDecoration(color: HM.bg, borderRadius: BorderRadius.vertical(top: Radius.circular(36))),
                padding: const EdgeInsets.fromLTRB(22, 26, 22, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _TopicCloud(topics: topics),
                  const SizedBox(height: 22),
                  Text(app.t('loginTitle'), style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 4),
                  Text(app.t('loginSubtitle'), style: const TextStyle(color: HM.muted, fontSize: 14.5, height: 1.45)),
                  if (expired) ...[
                    const SizedBox(height: 14),
                    _Banner(text: app.t('sessionExpired'), color: HM.warning, icon: Icons.schedule_rounded),
                  ],
                  const SizedBox(height: 18),
                  AutofillGroup(
                    child: Column(children: [
                      TextField(
                        controller: _id,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.username, AutofillHints.telephoneNumber],
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          hintText: app.t('identifier'),
                          prefixIcon: const Padding(padding: EdgeInsets.only(left: 8), child: Icon(Icons.person_outline_rounded)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _pw,
                        obscureText: _hide,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _submit(),
                        autofillHints: const [AutofillHints.password],
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          hintText: app.t('password'),
                          prefixIcon: const Padding(padding: EdgeInsets.only(left: 8), child: Icon(Icons.lock_outline_rounded)),
                          suffixIcon: Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: IconButton(
                              icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                              onPressed: () => setState(() => _hide = !_hide),
                            ),
                          ),
                        ),
                      ),
                    ]),
                  ),
                  if (AppConfig.whatsappNumber.isNotEmpty)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _forgot,
                        child: Text(app.t('forgot'), style: const TextStyle(color: HM.lime, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: _error == null
                        ? const SizedBox(height: 0, width: double.infinity)
                        : Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: _Banner(text: _error!, color: HM.danger, icon: Icons.error_outline_rounded)
                                .animate()
                                .shakeX(hz: 5, amount: 4, duration: 350.ms),
                          ),
                  ),
                  const SizedBox(height: 4),
                  AppButton(
                    label: _busy ? app.t('loggingIn') : app.t('login'),
                    light: true,
                    loading: _busy,
                    onTap: _submit,
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: _register,
                    child: Text(app.t('noAccount'), textAlign: TextAlign.center, style: const TextStyle(color: HM.muted, fontWeight: FontWeight.w500)),
                  ),
                  SizedBox(height: MediaQuery.paddingOf(context).bottom + 8),
                ].staggered(startMs: 180, stepMs: 40)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Maths topics as tilted pills that float gently, like stickers on the panel.
class _TopicCloud extends StatelessWidget {
  const _TopicCloud({required this.topics});
  final List<String> topics;

  static const _angles = [-0.14, 0.1, -0.05, 0.12, -0.1, 0.06, -0.12, 0.08];

  @override
  Widget build(BuildContext context) {
    Widget pill(int i) {
      final style = switch (i % 4) {
        0 => (bg: HM.lime, fg: HM.onLime, big: true),
        1 => (bg: HM.surface2, fg: HM.ink, big: false),
        2 => (bg: HM.primary, fg: Colors.white, big: true),
        _ => (bg: HM.surface, fg: HM.body, big: false),
      };
      return Transform.rotate(
        angle: _angles[i % _angles.length],
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: style.big ? 22 : 16, vertical: style.big ? 14 : 11),
          decoration: BoxDecoration(color: style.bg, borderRadius: BorderRadius.circular(40)),
          child: Text(topics[i], style: TextStyle(color: style.fg, fontSize: style.big ? 16 : 14.5, fontWeight: FontWeight.w500)),
        ),
      )
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .moveY(begin: 0, end: i.isEven ? -4 : 4, duration: (2200 + i * 180).ms, curve: Curves.easeInOut)
          .animate()
          .fadeIn(delay: (120 + i * 60).ms, duration: 380.ms)
          .scaleXY(begin: 0.8, end: 1, delay: (120 + i * 60).ms, duration: 420.ms, curve: Curves.easeOutBack);
    }

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 6,
      runSpacing: 10,
      children: [for (var i = 0; i < topics.length; i++) pill(i)],
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.text, required this.color, required this.icon});
  final String text;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 14))),
      ]),
    );
  }
}

/// සිං / EN switch. Light by default; [onDark] for dark screens.
class LanguageToggle extends StatelessWidget {
  const LanguageToggle({super.key, this.onDark = false});
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    Widget chip(String code, String label) {
      final on = app.lang == code;
      return Pressable(
        onTap: () => app.setLang(code),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: on ? (onDark ? HM.lime : HM.paperInk) : Colors.transparent,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Text(label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: on ? (onDark ? HM.onLime : Colors.white) : (onDark ? HM.muted : HM.paperMuted),
              )),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: onDark ? HM.surface2 : const Color(0xFFE4E4E7), borderRadius: BorderRadius.circular(30)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [chip('si', 'සිං'), chip('en', 'EN')]),
    );
  }
}
