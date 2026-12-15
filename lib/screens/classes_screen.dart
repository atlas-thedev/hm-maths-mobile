import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/lms_repository.dart';
import '../api/models.dart';
import '../core/app_state.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';
import 'pdf_screen.dart';
import 'video_screen.dart';

const _classColors = [HM.primary, HM.violet, HM.orange, HM.teal, HM.pink, HM.success];
IconData _iconFor(ClassRow c) => switch (c.classType) {
      'Revision' => Icons.replay_rounded,
      'Paper Class' => Icons.description_outlined,
      'Free Seminar' => Icons.mic_none_rounded,
      'Combo' => Icons.layers_outlined,
      _ => Icons.functions_rounded,
    };

class ClassesScreen extends StatelessWidget {
  const ClassesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return Scaffold(
      appBar: AppBar(title: Text(app.t('myClasses'))),
      body: Loader<List<MyClass>>(
        load: () => LmsRepository(app.api).myClasses(app.profile?.alYear),
        builder: (context, classes, reload) => RefreshIndicator(
          onRefresh: reload,
          child: classes.isEmpty
              ? ListView(children: [EmptyState(icon: Icons.menu_book_outlined, text: app.t('noClasses'))])
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(18, 6, 18, 30),
                  itemCount: classes.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, i) => _ClassCard(item: classes[i], index: i)
                      .animate()
                      .fadeIn(delay: (45 * i).ms, duration: 320.ms)
                      .slideY(begin: 0.06, end: 0, delay: (45 * i).ms, curve: Curves.easeOutCubic),
                ),
        ),
      ),
    );
  }
}

class _ClassCard extends StatelessWidget {
  const _ClassCard({required this.item, required this.index});
  final MyClass item;
  final int index;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final color = _classColors[index % _classColors.length];
    final c = item.cls;
    return AppCard(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ClassDetailScreen(item: item, color: color, icon: _iconFor(c)))),
      child: Row(children: [
        Hero(tag: 'class-${c.id}', child: IconBadge(icon: _iconFor(c), color: color, size: 52)),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(c.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.25, letterSpacing: -0.2)),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              if (item.free) Pill(app.t('free'), color: HM.success, icon: Icons.card_giftcard_rounded),
              if (item.paidMonths.isNotEmpty) Pill(Fmt(context).month(item.paidMonths.first), color: color, icon: Icons.check_circle_rounded),
              if (item.pendingMonths.isNotEmpty) Pill(app.t('pending'), color: HM.warning, icon: Icons.hourglass_top_rounded),
              if (c.targetYear != null) Pill(app.t('batch', {'year': c.targetYear}), color: HM.muted),
            ]),
          ]),
        ),
        const Icon(Icons.chevron_right_rounded, color: HM.subtle, size: 24),
      ]),
    );
  }
}

class ClassDetailScreen extends StatefulWidget {
  const ClassDetailScreen({super.key, required this.item, required this.color, required this.icon});
  final MyClass item;
  final Color color;
  final IconData icon;

  @override
  State<ClassDetailScreen> createState() => _ClassDetailScreenState();
}

class _ClassDetailScreenState extends State<ClassDetailScreen> {
  String? _month;

  Future<({List<Lesson> lessons, Map<String, String> links})> _load() async {
    final repo = LmsRepository(context.appRead.api);
    final lessons = await repo.lessonsFor(widget.item.cls);
    final open = lessons.where((l) => LiveWindow.of(l)?.isOpen ?? false).map((l) => l.id);
    final links = await repo.liveLinks(open).catchError((_) => <String, String>{});
    return (lessons: lessons, links: links);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final c = widget.item.cls;
    return Scaffold(
      appBar: AppBar(),
      body: Loader(
        load: _load,
        builder: (context, data, reload) {
          final months = <String>{...data.lessons.map((l) => l.month)}.toList()..sort((a, b) => b.compareTo(a));
          final current = Fmt.currentMonth();
          final selected = _month ?? (months.contains(current) ? current : (months.isEmpty ? null : months.first));
          final lessons = data.lessons.where((l) => l.month == selected).toList();
          return RefreshIndicator(
            onRefresh: reload,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 30),
              children: [
                Row(children: [
                  Hero(tag: 'class-${c.id}', child: IconBadge(icon: widget.icon, color: widget.color, size: 56)),
                  const SizedBox(width: 16),
                  Expanded(child: Text(c.title, style: Theme.of(context).textTheme.headlineSmall)),
                ]),
                if ((c.description ?? '').isNotEmpty)
                  Padding(padding: const EdgeInsets.only(top: 12), child: Text(c.description!, style: const TextStyle(color: HM.muted, fontSize: 15, height: 1.45))),
                const SizedBox(height: 18),
                if (months.isNotEmpty)
                  SizedBox(
                    height: 40,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: months.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 10),
                      itemBuilder: (context, i) {
                        final on = months[i] == selected;
                        return Pressable(
                          onTap: () => setState(() => _month = months[i]),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOutCubic,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: on ? HM.ink : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: on ? HM.ink : HM.line),
                            ),
                            child: Text(Fmt(context).month(months[i]),
                                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, color: on ? Colors.white : HM.body)),
                          ),
                        );
                      },
                    ),
                  ),
                SectionTitle(app.t('lessons')),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: lessons.isEmpty
                      ? EmptyState(key: ValueKey('e$selected'), icon: Icons.event_note_outlined, text: app.t('noLessons'))
                      : Column(
                          key: ValueKey('l$selected'),
                          children: [
                            for (final l in lessons)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: LessonCard(lesson: l, color: widget.color, liveLink: data.links[l.id]),
                              ),
                          ].staggered(stepMs: 50),
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class LessonCard extends StatelessWidget {
  const LessonCard({super.key, required this.lesson, required this.color, this.liveLink});
  final Lesson lesson;
  final Color color;
  final String? liveLink;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final fmt = Fmt(context);
    final w = LiveWindow.of(lesson);
    final actions = <Widget>[
      if (lesson.hasRecording)
        _Action(
          icon: Icons.play_arrow_rounded,
          label: app.t('watch'),
          color: color,
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => VideoScreen(lesson: lesson))),
        ),
      if (lesson.hasTute)
        _Action(
          icon: Icons.picture_as_pdf_outlined,
          label: app.t('tute'),
          color: HM.orange,
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => PdfScreen(title: lesson.title, bucket: 'tute-pdfs', path: lesson.tutePdfUrl!),
          )),
        ),
      if (liveLink != null && !lesson.isCancelled)
        _Action(
          icon: Icons.videocam_outlined,
          label: app.t('joinLive'),
          color: HM.danger,
          onTap: () => launchUrl(Uri.parse(liveLink!), mode: LaunchMode.externalApplication),
        ),
    ];
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Pill(app.t('week', {'n': lesson.weekNumber}), color: color),
          const SizedBox(width: 8),
          if (lesson.isCancelled) Pill(app.t('cancelled'), color: HM.danger),
          if (w != null && !lesson.isCancelled && w.isLive) Pill(app.t('liveNow'), color: HM.danger, icon: Icons.circle),
          const Spacer(),
          if (w != null) Text(fmt.day(w.start), style: const TextStyle(color: HM.muted, fontWeight: FontWeight.w500, fontSize: 13)),
        ]),
        const SizedBox(height: 10),
        Text(lesson.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, height: 1.3, letterSpacing: -0.2)),
        if (lesson.classTitle != null && lesson.classTitle!.isNotEmpty)
          Padding(padding: const EdgeInsets.only(top: 2), child: Text(lesson.classTitle!, style: const TextStyle(color: HM.muted))),
        if (w != null && !lesson.isCancelled && !w.ended && liveLink == null) ...[
          const SizedBox(height: 10),
          Row(children: [
            const Icon(Icons.lock_clock_outlined, size: 16, color: HM.muted),
            const SizedBox(width: 6),
            Expanded(child: Text('${app.t('liveLocked')} · ${fmt.time(w.start)}', style: const TextStyle(color: HM.muted, fontSize: 13, fontWeight: FontWeight.w500))),
          ]),
        ],
        if (actions.isNotEmpty) ...[
          const SizedBox(height: 14),
          Row(children: [
            for (var i = 0; i < actions.length; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(child: actions[i]),
            ],
          ]),
        ],
      ]),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.color, required this.onTap});
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 44,
        decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12)),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 19, color: color),
          const SizedBox(width: 6),
          Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 14))),
        ]),
      ),
    );
  }
}
