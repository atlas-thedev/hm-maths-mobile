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
import 'classes_screen.dart';
import 'notifications_screen.dart';

class _HomeData {
  _HomeData(this.live, this.notices, this.unread, this.links, this.classes, this.lessons);
  final List<Lesson> live;
  final List<Notice> notices;
  final int unread;
  final Map<String, String> links;
  final List<MyClass> classes;
  final Map<String, List<Lesson>> lessons;
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onGo});
  final void Function(int tab, {int testsTab}) onGo;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _chip = 0;

  Future<_HomeData> _load(AppState app) async {
    final repo = LmsRepository(app.api);
    final results = await Future.wait<Object>([
      repo.upcomingLive(limit: 3),
      repo.notices(limit: 3),
      repo.unreadCount().catchError((_) => 0),
      repo.myClasses(app.profile?.alYear).catchError((_) => <MyClass>[]),
    ]);
    final live = results[0] as List<Lesson>;
    final classes = results[3] as List<MyClass>;
    final open = live.where((l) => LiveWindow.of(l)?.isOpen ?? false).map((l) => l.id);
    final extra = await Future.wait<Object>([
      repo.liveLinks(open).catchError((_) => <String, String>{}),
      for (final c in classes.take(4)) repo.lessonsFor(c.cls).catchError((_) => <Lesson>[]),
    ]);
    final lessons = <String, List<Lesson>>{
      for (var i = 0; i < classes.take(4).length; i++) classes[i].cls.id: extra[i + 1] as List<Lesson>,
    };
    return _HomeData(live, results[1] as List<Notice>, results[2] as int, extra[0] as Map<String, String>, classes, lessons);
  }

  void _onChip(int i) {
    setState(() => _chip = i);
    Future.delayed(const Duration(milliseconds: 180), () {
      if (!mounted) return;
      switch (i) {
        case 1:
          widget.onGo(1);
        case 2:
          widget.onGo(2, testsTab: 0);
        case 3:
          widget.onGo(2, testsTab: 1);
        case 4:
          Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsScreen(initialTab: 1)));
      }
      if (i != 0 && mounted) setState(() => _chip = 0);
    });
  }

  void _showId(BuildContext context, Profile p) {
    final app = context.appRead;
    showModalBottomSheet(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 36),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(app.t('yourId'), style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          Pressable(
            onTap: p.studentId == null
                ? null
                : () {
                    Clipboard.setData(ClipboardData(text: p.studentId!));
                    Navigator.of(context).pop();
                    showToast(context, app.t('copied'));
                  },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(color: HM.lime, borderRadius: BorderRadius.circular(28)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.fullName, style: const TextStyle(color: HM.onLime, fontWeight: FontWeight.w600, fontSize: 15)),
                const SizedBox(height: 6),
                Text(p.studentId ?? '—',
                    style: const TextStyle(color: HM.onLime, fontSize: 38, fontWeight: FontWeight.w800, letterSpacing: 2, fontFeatures: [FontFeature.tabularFigures()])),
                const SizedBox(height: 6),
                Text(app.t('tapToCopy'), style: TextStyle(color: HM.onLime.withValues(alpha: 0.6), fontWeight: FontWeight.w500)),
              ]),
            ),
          ),
        ]),
      ),
    );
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
          color: HM.lime,
          backgroundColor: HM.surface,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(0, 12, 0, 130),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(children: [
                  _Avatar(name: p.fullName),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(app.t('welcomeBack'), style: const TextStyle(color: HM.muted, fontSize: 14, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 2),
                      Text(p.fullName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, letterSpacing: -0.3)),
                    ]),
                  ),
                  RoundIconButton(
                    icon: Icons.notifications_none_rounded,
                    badge: data.unread,
                    onTap: () async {
                      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsScreen()));
                      await reload();
                    },
                  ),
                  const SizedBox(width: 10),
                  RoundIconButton(icon: Icons.badge_outlined, onTap: () => _showId(context, p)),
                ]),
              ).animate().fadeIn(duration: 300.ms),
              const SizedBox(height: 22),
              ChipBar(
                labels: [app.t('all'), app.t('classes'), app.t('exams'), app.t('papers'), app.t('notices')],
                selected: _chip,
                onSelect: _onChip,
                padding: const EdgeInsets.symmetric(horizontal: 20),
              ).animate().fadeIn(delay: 80.ms, duration: 300.ms).slideX(begin: 0.05, end: 0, curve: Curves.easeOutCubic),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SectionTitle(app.t('nextClass'), action: app.t('viewAll'), onAction: () => widget.onGo(1)),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _NextClass(lessons: data.live, links: data.links),
              ),
              if (data.classes.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: SectionTitle(app.t('yourClasses'), action: app.t('viewAll'), onAction: () => widget.onGo(1)),
                ),
                SizedBox(
                  height: 214,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: data.classes.take(4).length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, i) => _ClassTile(item: data.classes[i], index: i, lessons: data.lessons[data.classes[i].cls.id] ?? const [])
                        .animate()
                        .fadeIn(delay: (200 + i * 70).ms, duration: 320.ms)
                        .slideX(begin: 0.08, end: 0, delay: (200 + i * 70).ms, curve: Curves.easeOutCubic),
                  ),
                ),
              ],
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SectionTitle(
                  app.t('latestNotices'),
                  action: app.t('viewAll'),
                  onAction: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsScreen(initialTab: 1))),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: data.notices.isEmpty
                    ? EmptyState(icon: Icons.inbox_outlined, text: app.t('noNotices'))
                    : Column(
                        children: data.notices
                            .map((n) => Padding(padding: const EdgeInsets.only(bottom: 12), child: NoticeCard(notice: n)))
                            .toList()
                            .staggered(startMs: 250),
                      ),
              ),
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
      width: 56,
      height: 56,
      alignment: Alignment.center,
      decoration: const BoxDecoration(color: HM.lime, shape: BoxShape.circle),
      child: Text(initials.isEmpty ? 'HM' : initials, style: const TextStyle(color: HM.onLime, fontWeight: FontWeight.w800, fontSize: 19)),
    );
  }
}

/// The big blue card for the next live class.
class _NextClass extends StatelessWidget {
  const _NextClass({required this.lessons, required this.links});
  final List<Lesson> lessons;
  final Map<String, String> links;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    if (lessons.isEmpty) {
      return AppCard(
        radius: HM.radiusLg,
        padding: const EdgeInsets.all(22),
        child: Row(children: [
          const IconBadge(icon: Icons.event_available_outlined, color: HM.lime),
          const SizedBox(width: 14),
          Expanded(child: Text(app.t('noUpcoming'), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15.5))),
        ]),
      );
    }
    final l = lessons.first;
    final w = LiveWindow.of(l)!;
    final link = links[l.id];
    final fmt = Fmt(context);
    final words = l.title.trim().split(RegExp(r'\s+'));
    final cut = (words.length / 2).ceil();
    final line1 = words.take(cut).join(' ');
    final line2 = words.skip(cut).join(' ');
    return Container(
      decoration: BoxDecoration(color: HM.primary, borderRadius: BorderRadius.circular(HM.radiusLg)),
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        SizedBox(
          height: 230,
          child: Stack(children: [
            const Positioned(right: -26, top: 18, child: MathArt(size: 152)),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const IconBadge(icon: Icons.functions_rounded, color: Colors.white, size: 50, solid: true),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(l.classTitle ?? '',
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500)),
                  ),
                ]),
                const Spacer(),
                SizedBox(
                  width: 180,
                  child: Text.rich(
                    TextSpan(children: [
                      TextSpan(text: line1),
                      if (line2.isNotEmpty) TextSpan(text: '\n$line2', style: TextStyle(color: Colors.white.withValues(alpha: 0.62))),
                    ]),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w600, height: 1.12, letterSpacing: -0.9),
                  ),
                ),
                const SizedBox(height: 8),
                Text(fmt.dateTime(w.start), style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 14.5, fontWeight: FontWeight.w500)),
              ]),
            ),
          ]),
        ),
        Container(
          color: Colors.black.withValues(alpha: 0.14),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Row(children: [
            if (link != null)
              Pressable(
                onTap: () => launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication),
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  decoration: BoxDecoration(color: HM.lime, borderRadius: BorderRadius.circular(30)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(width: 9, height: 9, decoration: const BoxDecoration(color: Color(0xFFE11D48), shape: BoxShape.circle))
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .fade(begin: 1, end: 0.3, duration: 800.ms),
                    const SizedBox(width: 10),
                    Text(app.t('joinNow'), style: const TextStyle(color: HM.onLime, fontWeight: FontWeight.w700, fontSize: 15.5)),
                  ]),
                ),
              )
            else
              Flexible(
                child: Row(children: [
                  const Icon(Icons.lock_clock_outlined, size: 19, color: Colors.white),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(app.t('opensAt', {'time': fmt.time(w.unlock)}),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15)),
                  ),
                ]),
              ),
            const Spacer(),
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 1.4)),
              child: const Icon(Icons.arrow_outward_rounded, color: Colors.white, size: 22),
            ),
          ]),
        ),
      ]),
    ).animate().fadeIn(duration: 380.ms).scaleXY(begin: 0.97, end: 1, curve: Curves.easeOutCubic);
  }
}

/// A class in the horizontal row: type, title, recordings progress and Continue.
class _ClassTile extends StatelessWidget {
  const _ClassTile({required this.item, required this.index, required this.lessons});
  final MyClass item;
  final int index;
  final List<Lesson> lessons;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final month = item.paidMonths.isNotEmpty ? item.paidMonths.first : Fmt.currentMonth();
    final thisMonth = lessons.where((l) => l.month == month).toList();
    final done = thisMonth.where((l) => l.hasRecording).length;
    final total = thisMonth.length;
    final pct = total == 0 ? 0.0 : done / total;
    return SizedBox(
      width: 250,
      child: AppCard(
        radius: 28,
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item.free ? app.t('free') : item.cls.classType, style: const TextStyle(color: HM.muted, fontSize: 14, fontWeight: FontWeight.w500)),
          const SizedBox(height: 4),
          Text(item.cls.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600, letterSpacing: -0.4)),
          const Spacer(),
          Row(children: [
            Text('${(pct * 100).round()}%', style: const TextStyle(color: HM.muted, fontSize: 13.5, fontWeight: FontWeight.w500)),
            const Spacer(),
            Text(app.t('recordingsOf', {'n': done, 'total': total}), style: const TextStyle(color: HM.muted, fontSize: 13.5, fontWeight: FontWeight.w500)),
          ]),
          const SizedBox(height: 8),
          ProgressLine(value: pct),
          const SizedBox(height: 14),
          Pressable(
            onTap: () => openClass(context, item, index),
            child: Container(
              height: 44,
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)),
              child: Text(app.t('continueBtn'), style: const TextStyle(color: HM.paperInk, fontWeight: FontWeight.w600, fontSize: 15)),
            ),
          ),
        ]),
      ),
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
              if (notice.isPinned) const Icon(Icons.push_pin_rounded, size: 16, color: HM.lime),
            ]),
            const SizedBox(height: 3),
            Text(notice.content, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: HM.muted, fontSize: 13.5, height: 1.4)),
          ]),
        ),
      ]),
    );
  }
}
