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
    return Scaffold(
      backgroundColor: HM.bg,
      body: Stack(children: [
        const Positioned.fill(child: GlowBackdrop()),
        SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  const AppLogo(size: 44),
                  const SizedBox(width: 12),
                  const Expanded(child: Text('HM Maths', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.6))),
                  const LanguageToggle(),
                ]),
                const SizedBox(height: 56),
                Text(app.t('loginTitle'), style: Theme.of(context).textTheme.displaySmall?.copyWith(fontSize: 32)),
                const SizedBox(height: 8),
                Text(app.t('loginSubtitle'), style: const TextStyle(color: HM.muted, fontSize: 15.5, height: 1.45)),
                if (expired) ...[
                  const SizedBox(height: 16),
                  _Banner(text: app.t('sessionExpired'), color: HM.warning, icon: Icons.schedule_rounded),
                ],
                const SizedBox(height: 32),
                AutofillGroup(
                  child: Column(children: [
                    TextField(
                      controller: _id,
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.username, AutofillHints.telephoneNumber],
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      decoration: InputDecoration(
                        labelText: app.t('identifier'),
                        hintText: app.t('identifierHint'),
                        prefixIcon: const Icon(Icons.person_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _pw,
                      obscureText: _hide,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      autofillHints: const [AutofillHints.password],
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      decoration: InputDecoration(
                        labelText: app.t('password'),
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          onPressed: () => setState(() => _hide = !_hide),
                        ),
                      ),
                    ),
                  ]),
                ),
                if (AppConfig.whatsappNumber.isNotEmpty)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(onPressed: _forgot, child: Text(app.t('forgot'), style: const TextStyle(fontWeight: FontWeight.w600))),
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
                const SizedBox(height: 6),
                AppButton(
                  label: _busy ? app.t('loggingIn') : app.t('login'),
                  icon: Icons.arrow_forward_rounded,
                  loading: _busy,
                  onTap: _submit,
                ),
                const SizedBox(height: 18),
                TextButton(
                  onPressed: _register,
                  child: Text(app.t('noAccount'), textAlign: TextAlign.center, style: const TextStyle(color: HM.muted, fontWeight: FontWeight.w500)),
                ),
                const SizedBox(height: 28),
                Text(app.t('tagline'), textAlign: TextAlign.center, style: const TextStyle(color: HM.subtle, fontSize: 13, fontWeight: FontWeight.w500)),
              ].staggered(startMs: 100, stepMs: 40),
            ),
          ),
        ),
      ]),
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

/// සිං / EN switch.
class LanguageToggle extends StatelessWidget {
  const LanguageToggle({super.key, this.light = false});
  final bool light;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    Widget chip(String code, String label) {
      final on = app.lang == code;
      return Pressable(
        onTap: () => app.setLang(code),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: on ? (light ? Colors.white : Colors.white) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: on && !light ? HM.softShadow() : null,
          ),
          child: Text(label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: on ? (light ? HM.primary : HM.ink) : (light ? Colors.white : HM.muted),
              )),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: light ? Colors.white.withValues(alpha: 0.18) : const Color(0xFFEDEFF3),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [chip('si', 'සිං'), chip('en', 'EN')]),
    );
  }
}
