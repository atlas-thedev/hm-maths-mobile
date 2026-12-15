import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/lms_repository.dart';
import '../api/models.dart';
import '../core/app_state.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';
import 'notifications_screen.dart';

class _HomeData {
  _HomeData(this.live, this.notices, this.unread, this.links);
  final List<Lesson> live;
  final List<Notice> notices;
  final int unread;
  final Map<String, String> links;
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onGo});
  final void Function(int tab, {int testsTab}) onGo;

  Future<_HomeData> _load(AppState app) async {
    final repo = LmsRepository(app.api);
    final results = await Future.wait<Object>([
      repo.upcomingLive(limit: 3),
      repo.notices(limit: 3),
      repo.unreadCount().catchError((_) => 0),
    ]);
    final live = results[0] as List<Lesson>;
    final open = live.where((l) => LiveWindow.of(l)?.isOpen ?? false).map((l) => l.id);
    final links = await repo.liveLinks(open).catchError((_) => <String, String>{});
    return _HomeData(live, results[1] as List<Notice>, results[2] as int, links);
  }

  String _greeting(BuildContext context) {
    final h = DateTime.now().hour;
    return context.t(h < 12 ? 'morning' : (h < 17 ? 'afternoon' : 'evening'));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = app.profile!;
    return SafeArea(
      bottom: false,
      child: Loader<_HomeData>(
        load: () => _load(app),
        builder: (context, data, reload) => RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Row(children: [
                _Avatar(name: p.fullName),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_greeting(context), style: const TextStyle(color: HM.muted, fontSize: 13.5, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 2),
                    Text(p.firstName, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.headlineSmall),
                  ]),
                ),
                _Bell(
                  count: data.unread,
                  onTap: () async {
                    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsScreen()));
                    await reload();
                  },
                ),
              ]),
              const SizedBox(height: 20),
              _IdCard(profile: p),
              SectionTitle(app.t('nextClass')),
              _NextClass(lessons: data.live, links: data.links),
              SectionTitle(app.t('quickLinks')),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.45,
                children: [
                  _Tile(icon: Icons.menu_book_rounded, label: app.t('myClasses'), color: HM.primary, onTap: () => onGo(1)),
                  _Tile(icon: Icons.quiz_rounded, label: app.t('onlineExams'), color: HM.violet, onTap: () => onGo(2, testsTab: 0)),
                  _Tile(icon: Icons.insights_rounded, label: app.t('papersMarks'), color: HM.teal, onTap: () => onGo(2, testsTab: 1)),
                  _Tile(
                    icon: Icons.campaign_rounded,
                    label: app.t('notices'),
                    color: HM.orange,
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsScreen(initialTab: 1))),
                  ),
                ].staggered(startMs: 150, stepMs: 50),
              ),
              SectionTitle(
                app.t('latestNotices'),
                action: app.t('seeAll'),
                onAction: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsScreen(initialTab: 1))),
              ),
              if (data.notices.isEmpty)
                EmptyState(icon: Icons.inbox_outlined, text: app.t('noNotices'))
              else
                ...data.notices.map((n) => Padding(padding: const EdgeInsets.only(bottom: 10), child: NoticeCard(notice: n))).toList().staggered(startMs: 250),
            ],
          ),
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    final parts = name.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    final initials = parts.take(2).map((s) => s.characters.first.toUpperCase()).join();
    return Container(
      width: 46,
      height: 46,
      alignment: Alignment.center,
      decoration: const BoxDecoration(gradient: HM.heroGradient, shape: BoxShape.circle),
      child: Text(initials.isEmpty ? 'HM' : initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
    );
  }
}

class _Bell extends StatelessWidget {
  const _Bell({required this.count, required this.onTap});
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Stack(clipBehavior: Clip.none, children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: HM.line)),
          alignment: Alignment.center,
          child: const Icon(Icons.notifications_none_rounded, color: HM.ink, size: 24),
        ),
        if (count > 0)
          Positioned(
            right: -3,
            top: -3,
            child: Container(
              constraints: const BoxConstraints(minWidth: 20),
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(color: HM.danger, borderRadius: BorderRadius.circular(99), border: Border.all(color: HM.bg, width: 2)),
              child: Text(count > 99 ? '99+' : '$count',
                  textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11)),
            ).animate().scale(curve: Curves.easeOutBack, duration: 350.ms),
          ),
      ]),
    );
  }
}

class _IdCard extends StatelessWidget {
  const _IdCard({required this.profile});
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return Container(
      decoration: BoxDecoration(gradient: HM.heroGradient, borderRadius: BorderRadius.circular(22), boxShadow: HM.glow(HM.primary)),
      clipBehavior: Clip.antiAlias,
      child: Stack(children: [
        const Positioned.fill(child: GlowBackdrop(dark: true)),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(app.t('studentId').toUpperCase(),
                  style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontWeight: FontWeight.w600, fontSize: 11.5, letterSpacing: 1.2)),
              const Spacer(),
              const Text('HM Maths', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13, letterSpacing: -0.2)),
            ]),
            const SizedBox(height: 6),
            Pressable(
              onTap: profile.studentId == null
                  ? null
                  : () {
                      Clipboard.setData(ClipboardData(text: profile.studentId!));
                      showToast(context, app.t('copied'));
                    },
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text(profile.studentId ?? '—',
                    style: const TextStyle(
                        color: Colors.white, fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: 1.5, fontFeatures: [FontFeature.tabularFigures()])),
                const SizedBox(width: 8),
                Icon(Icons.content_copy_rounded, color: Colors.white.withValues(alpha: 0.7), size: 17),
              ]),
            ),
            const SizedBox(height: 18),
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (profile.alYear != null) _chip(Icons.school_outlined, app.t('batch', {'year': profile.alYear})),
              if ((profile.town ?? '').isNotEmpty) _chip(Icons.place_outlined, profile.town!),
            ]),
          ]),
        ),
      ]),
    ).animate().fadeIn(duration: 350.ms).slideY(begin: 0.05, end: 0, curve: Curves.easeOutCubic);
  }

  Widget _chip(IconData icon, String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(8)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 5),
          Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12.5)),
        ]),
      );
}

class _NextClass extends StatelessWidget {
  const _NextClass({required this.lessons, required this.links});
  final List<Lesson> lessons;
  final Map<String, String> links;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    if (lessons.isEmpty) {
      return AppCard(
        child: Row(children: [
          const IconBadge(icon: Icons.event_available_outlined, color: HM.teal),
          const SizedBox(width: 14),
          Expanded(child: Text(app.t('noUpcoming'), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15))),
        ]),
      );
    }
    final l = lessons.first;
    final w = LiveWindow.of(l)!;
    final link = links[l.id];
    final fmt = Fmt(context);
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          IconBadge(icon: w.isLive ? Icons.videocam_rounded : Icons.schedule_rounded, color: w.isLive ? HM.danger : HM.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (w.isLive)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 8, height: 8, decoration: const BoxDecoration(color: HM.danger, shape: BoxShape.circle))
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .fade(begin: 1, end: 0.3, duration: 800.ms),
                    const SizedBox(width: 6),
                    Text(app.t('liveNow').toUpperCase(), style: const TextStyle(color: HM.danger, fontWeight: FontWeight.w700, fontSize: 11.5, letterSpacing: 0.8)),
                  ]),
                ),
              Text(l.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
              const SizedBox(height: 3),
              Text([if ((l.classTitle ?? '').isNotEmpty) l.classTitle!, fmt.dateTime(w.start)].join(' · '),
                  style: const TextStyle(color: HM.muted, fontWeight: FontWeight.w500, fontSize: 13.5)),
            ]),
          ),
        ]),
        const SizedBox(height: 14),
        if (link != null)
          AppButton(
            label: app.t('joinNow'),
            icon: Icons.videocam_rounded,
            color: HM.danger,
            onTap: () => launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication),
          )
        else
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(color: HM.primaryMist, borderRadius: BorderRadius.circular(12)),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.lock_clock_outlined, size: 18, color: HM.primary),
              const SizedBox(width: 8),
              Text(app.t('opensAt', {'time': fmt.time(w.unlock)}), style: const TextStyle(color: HM.primary, fontWeight: FontWeight.w600)),
            ]),
          ),
      ]),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.label, required this.color, required this.onTap});
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          IconBadge(icon: icon, color: color, size: 40),
          const Spacer(),
          const Icon(Icons.arrow_outward_rounded, size: 18, color: HM.subtle),
        ]),
        const Spacer(),
        Text(label, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, height: 1.25)),
      ]),
    );
  }
}

class NoticeCard extends StatelessWidget {
  const NoticeCard({super.key, required this.notice});
  final Notice notice;

  @override
  Widget build(BuildContext context) {
    final color = switch (notice.tag) { 'Urgent' => HM.danger, 'Exam Notice' => HM.violet, _ => HM.primary };
    final icon = switch (notice.tag) { 'Urgent' => Icons.priority_high_rounded, 'Exam Notice' => Icons.quiz_outlined, _ => Icons.campaign_outlined };
    return AppCard(
      onTap: () => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (_) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.95,
          builder: (_, ctrl) => ListView(controller: ctrl, padding: const EdgeInsets.fromLTRB(24, 0, 24, 32), children: [
            Row(children: [
              IconBadge(icon: icon, color: color, size: 40),
              const SizedBox(width: 10),
              if (notice.tag.isNotEmpty) Pill(notice.tag, color: color),
            ]),
            const SizedBox(height: 14),
            Text(notice.title, style: Theme.of(context).textTheme.headlineSmall),
            if (notice.createdAt != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(Fmt(context).dateTime(notice.createdAt!.toLocal()), style: const TextStyle(color: HM.muted, fontSize: 13.5)),
              ),
            const SizedBox(height: 16),
            SelectableText(notice.content, style: const TextStyle(fontSize: 15.5, height: 1.55, color: HM.body)),
          ]),
        ),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        IconBadge(icon: icon, color: color, size: 40),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(notice.title,
                    maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: -0.1)),
              ),
              if (notice.isPinned) const Icon(Icons.push_pin_rounded, size: 16, color: HM.primary),
            ]),
            const SizedBox(height: 3),
            Text(notice.content, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: HM.muted, fontSize: 13.5, height: 1.4)),
          ]),
        ),
      ]),
    );
  }
}
