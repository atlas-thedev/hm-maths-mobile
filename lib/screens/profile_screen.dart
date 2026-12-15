import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_state.dart';
import '../core/config.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';
import 'login_screen.dart';
import 'notifications_screen.dart';

/// "Me" tab: student details, language, help and sign-out.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final app = context.appRead;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(app.t('logout')),
        content: Text(app.t('logoutConfirm')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(app.t('no'))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: HM.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(app.t('yes')),
          ),
        ],
      ),
    );
    if (ok == true) await app.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = app.profile!;
    final parts = p.fullName.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    final initials = parts.take(2).map((s) => s.characters.first.toUpperCase()).join();
    final rows = <(IconData, String, String?)>[
      (Icons.badge_outlined, app.t('studentId'), p.studentId),
      (Icons.phone_outlined, app.t('mobile'), p.mobile),
      (Icons.school_outlined, app.t('school'), p.school),
      (Icons.place_outlined, app.t('center'), p.town),
      (Icons.map_outlined, app.t('district'), p.district),
      (Icons.calendar_today_outlined, 'A/L', p.alYear?.toString()),
      (Icons.repeat_rounded, app.t('attempt'), p.attempt?.toString()),
    ].where((r) => (r.$3 ?? '').isNotEmpty).toList();

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () => app.refreshProfile().catchError((_) {}),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 130),
          children: [
            Text(app.t('profile'), style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 18),
            Container(
              height: 200,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(color: HM.lime, borderRadius: BorderRadius.circular(32)),
              child: Stack(children: [
                const Positioned(right: -40, bottom: -50, child: Opacity(opacity: 0.35, child: MathArt(size: 210))),
                Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Hero(
                        tag: 'avatar',
                        child: Container(
                          width: 64,
                          height: 64,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(color: HM.onLime, shape: BoxShape.circle),
                          child: Text(initials.isEmpty ? 'HM' : initials, style: const TextStyle(color: HM.lime, fontWeight: FontWeight.w700, fontSize: 22)),
                        ),
                      ),
                      const Spacer(),
                      if (p.alYear != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(color: HM.onLime, borderRadius: BorderRadius.circular(30)),
                          child: Text(app.t('batch', {'year': p.alYear}), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                        ),
                    ]),
                    const Spacer(),
                    Text(p.fullName, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: HM.onLime, fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.8)),
                    if ((p.studentId ?? '').isNotEmpty)
                      Text('ID ${p.studentId}', style: TextStyle(color: HM.onLime.withValues(alpha: 0.65), fontSize: 15, fontWeight: FontWeight.w600)),
                  ]),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            AppCard(
              radius: 28,
              padding: EdgeInsets.zero,
              child: Column(children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) const Divider(indent: 52),
                  _InfoRow(
                    icon: rows[i].$1,
                    label: rows[i].$2,
                    value: rows[i].$3!,
                    onLongPress: () {
                      Clipboard.setData(ClipboardData(text: rows[i].$3!));
                      showToast(context, app.t('copied'));
                    },
                  ),
                ],
              ]),
            ),
            const SizedBox(height: 16),
            AppCard(
              radius: 28,
              padding: EdgeInsets.zero,
              child: Column(children: [
                ListTile(
                  leading: const Icon(Icons.translate_rounded, color: HM.muted),
                  title: Text(app.t('language'), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                  trailing: const LanguageToggle(onDark: true),
                ),
                const Divider(indent: 52),
                ListTile(
                  leading: const Icon(Icons.notifications_none_rounded, color: HM.muted),
                  title: Text(app.t('notifications'), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                  trailing: const Icon(Icons.chevron_right_rounded, color: HM.subtle),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsScreen())),
                ),
                const Divider(indent: 52),
                ListTile(
                  leading: const Icon(Icons.language_rounded, color: HM.muted),
                  title: Text(app.t('openWebsite'), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                  trailing: const Icon(Icons.open_in_new_rounded, color: HM.subtle, size: 20),
                  onTap: () => launchUrl(Uri.parse(AppConfig.baseUrl), mode: LaunchMode.externalApplication),
                ),
                if (AppConfig.whatsappNumber.isNotEmpty) ...[
                  const Divider(indent: 52),
                  ListTile(
                    leading: const Icon(Icons.support_agent_rounded, color: HM.muted),
                    title: Text(app.t('help'), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                    trailing: const Icon(Icons.open_in_new_rounded, color: HM.subtle, size: 20),
                    onTap: () => launchUrl(Uri.parse('https://wa.me/${AppConfig.whatsappNumber}'), mode: LaunchMode.externalApplication),
                  ),
                ],
              ]),
            ),
            const SizedBox(height: 22),
            AppButton(label: app.t('logout'), icon: Icons.logout_rounded, color: HM.surface, onTap: () => _logout(context)),
            const SizedBox(height: 18),
            const Center(child: Text('HM Maths · v1.0.0', style: TextStyle(color: HM.subtle, fontSize: 12.5))),
          ].staggered(),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value, this.onLongPress});
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(HM.radius),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(children: [
          Icon(icon, size: 20, color: HM.muted),
          const SizedBox(width: 16),
          Expanded(child: Text(label, style: const TextStyle(color: HM.muted, fontSize: 14, fontWeight: FontWeight.w500))),
          const SizedBox(width: 12),
          Flexible(
            child: Text(value, textAlign: TextAlign.end, style: const TextStyle(color: HM.ink, fontSize: 14.5, fontWeight: FontWeight.w600)),
          ),
        ]),
      ),
    );
  }
}
