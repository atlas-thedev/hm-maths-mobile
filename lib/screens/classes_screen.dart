import 'package:flutter/services.dart';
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

const _classColors = [HM.primary, HM.lime, HM.violet, HM.teal, HM.orange, HM.pink];
Color classColor(int i) => _classColors[i % _classColors.length];
IconData classIcon(ClassRow c) => switch (c.classType) {
      'Revision' => Icons.replay_rounded,
      'Paper Class' || 'Paper' => Icons.description_outlined,
      'Free Seminar' || 'Seminar' => Icons.mic_none_rounded,
      'Combo' => Icons.layers_outlined,
      _ => Icons.functions_rounded,
    };

void openClass(BuildContext context, MyClass item, int index) => Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => ClassDetailScreen(item: item, color: classColor(index), icon: classIcon(item.cls))));

class ClassesScreen extends StatefulWidget {
  const ClassesScreen({super.key});

  @override
  State<ClassesScreen> createState() => _ClassesScreenState();
}

class _ClassesScreenState extends State<ClassesScreen> {
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return SafeArea(
      bottom: false,
      child: Loader<List<MyClass>>(
        load: () => LmsRepository(app.api).myClasses(app.profile?.alYear),
        builder: (context, classes, reload) {
          final types = <String>[...{for (final c in classes) c.free ? app.t('free') : c.cls.classType}];
          final labels = [app.t('all'), ...types];
          final f = _filter.clamp(0, labels.length - 1);
          final shown = [
            for (var i = 0; i < classes.length; i++)
              if (f == 0 || (classes[i].free ? app.t('free') : classes[i].cls.classType) == labels[f]) (i, classes[i]),
          ];
          return RefreshIndicator(
            onRefresh: reload,
            color: HM.lime,
            backgroundColor: HM.surface,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 130),
              children: [
                Text(app.t('myClasses'), style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 18),
                if (classes.isEmpty)
                  EmptyState(icon: Icons.menu_book_outlined, text: app.t('noClasses'))
                else ...[
                  ChipBar(labels: labels, selected: f, onSelect: (i) => setState(() => _filter = i)),
                  const SizedBox(height: 18),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    child: Column(
                      key: ValueKey(f),
                      children: [
                        for (final (i, c) in shown)
                          Padding(padding: const EdgeInsets.only(bottom: 14), child: _ClassCard(item: c, index: i)),
                      ].staggered(stepMs: 55),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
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
    final color = classColor(index);
    final c = item.cls;
    final sub = [c.classType, if (c.targetYear != null) app.t('batch', {'year': c.targetYear})].join(' · ');
    return AppCard(
      radius: HM.radiusLg,
      padding: const EdgeInsets.fromLTRB(22, 20, 18, 20),
      onTap: () => openClass(context, item, index),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Hero(tag: 'class-${c.id}', child: IconBadge(icon: classIcon(c), color: color, size: 44, solid: true)),
          const SizedBox(width: 12),
          Expanded(child: Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: HM.muted, fontSize: 14, fontWeight: FontWeight.w500))),
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: HM.line, width: 1.4)),
            child: const Icon(Icons.arrow_outward_rounded, color: HM.ink, size: 21),
          ),
        ]),
        const SizedBox(height: 16),
        Text(c.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, height: 1.2, letterSpacing: -0.6)),
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (item.free) Pill(app.t('free'), color: HM.lime, icon: Icons.card_giftcard_rounded),
          if (item.paidMonths.isNotEmpty) Pill(Fmt(context).month(item.paidMonths.first), color: HM.success, icon: Icons.check_circle_rounded),
          if (item.pendingMonths.isNotEmpty) Pill(app.t('pending'), color: HM.warning, icon: Icons.hourglass_top_rounded),
        ]),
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
    final fmt = Fmt(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: Loader(
          load: _load,
          builder: (context, data, reload) {
            final months = <String>{...data.lessons.map((l) => l.month)}.toList()..sort((a, b) => b.compareTo(a));
            final current = Fmt.currentMonth();
            final selected = _month ?? (months.contains(current) ? current : (months.isEmpty ? null : months.first));
            final lessons = data.lessons.where((l) => l.month == selected).toList();
            final recorded = data.lessons.where((l) => l.hasRecording).length;
            return RefreshIndicator(
              onRefresh: reload,
              color: HM.lime,
              backgroundColor: HM.surface,
              child: ListView(
                padding: const EdgeInsets.only(bottom: 40),
                children: [
                  LightHeader(
                    title: c.title,
                    child: Container(
                      height: 190,
                      width: double.infinity,
                      decoration: BoxDecoration(gradient: HM.heroGradient, borderRadius: BorderRadius.circular(28)),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(children: [
                        const Positioned(right: -6, top: 14, child: MathArt(size: 165)),
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Hero(tag: 'class-${c.id}', child: IconBadge(icon: widget.icon, color: Colors.white, size: 46, solid: true)),
                            const Spacer(),
                            SizedBox(
                              width: 170,
                              child: Text(c.classType,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700, letterSpacing: -0.8)),
                            ),
                            const SizedBox(height: 4),
                            Text(app.t('recordingsOf', {'n': recorded, 'total': data.lessons.length}),
                                style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontWeight: FontWeight.w500)),
                          ]),
                        ),
                      ]),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      if ((c.description ?? '').isNotEmpty)
                        Padding(padding: const EdgeInsets.only(bottom: 16), child: Text(c.description!, style: Theme.of(context).textTheme.bodyLarge)),
                      if (months.isNotEmpty)
                        ChipBar(
                          labels: [for (final m in months) fmt.month(m)],
                          selected: months.indexOf(selected!),
                          onSelect: (i) => setState(() => _month = months[i]),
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
                                      padding: const EdgeInsets.only(bottom: 14),
                                      child: LessonCard(lesson: l, color: widget.color, liveLink: data.links[l.id]),
                                    ),
                                ].staggered(stepMs: 50),
                              ),
                      ),
                    ]),
                  ),
                ],
              ),
            );
          },
        ),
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
      if (liveLink != null && !lesson.isCancelled)
        _Action(
          icon: Icons.videocam_rounded,
          label: app.t('joinLive'),
          bg: HM.lime,
          fg: HM.onLime,
          onTap: () => launchUrl(Uri.parse(liveLink!), mode: LaunchMode.externalApplication),
        ),
      if (lesson.hasRecording)
        _Action(
          icon: Icons.play_arrow_rounded,
          label: app.t('watch'),
          bg: Colors.white,
          fg: HM.paperInk,
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => VideoScreen(lesson: lesson))),
        ),
      if (lesson.hasTute)
        _Action(
          icon: Icons.picture_as_pdf_outlined,
          label: app.t('tute'),
          bg: HM.surface2,
          fg: HM.ink,
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => PdfScreen(title: lesson.title, bucket: 'tute-pdfs', path: lesson.tutePdfUrl!),
          )),
        ),
    ];
    return AppCard(
      radius: 28,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Text(app.t('week', {'n': lesson.weekNumber}), style: const TextStyle(color: HM.muted, fontWeight: FontWeight.w500, fontSize: 14)),
          const SizedBox(width: 8),
          if (lesson.isCancelled) Pill(app.t('cancelled'), color: HM.danger),
          if (w != null && !lesson.isCancelled && w.isLive) Pill(app.t('liveNow'), color: HM.danger, icon: Icons.circle),
          const Spacer(),
          if (w != null) Text(fmt.day(w.start), style: const TextStyle(color: HM.muted, fontWeight: FontWeight.w500, fontSize: 14)),
        ]),
        const SizedBox(height: 10),
        Text(lesson.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, height: 1.25, letterSpacing: -0.5)),
        if (lesson.classTitle != null && lesson.classTitle!.isNotEmpty)
          Padding(padding: const EdgeInsets.only(top: 4), child: Text(lesson.classTitle!, style: const TextStyle(color: HM.muted, fontSize: 14.5))),
        if (w != null && !lesson.isCancelled && !w.ended && liveLink == null) ...[
          const SizedBox(height: 12),
          Row(children: [
            const Icon(Icons.lock_clock_outlined, size: 17, color: HM.muted),
            const SizedBox(width: 8),
            Expanded(child: Text('${app.t('liveLocked')} · ${fmt.time(w.start)}', style: const TextStyle(color: HM.muted, fontSize: 13.5, fontWeight: FontWeight.w500))),
          ]),
        ],
        if (actions.isNotEmpty) ...[
          const SizedBox(height: 16),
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
  const _Action({required this.icon, required this.label, required this.bg, required this.fg, required this.onTap});
  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 50,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(30)),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 20, color: fg),
          const SizedBox(width: 6),
          Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 15))),
        ]),
      ),
    );
  }
}
