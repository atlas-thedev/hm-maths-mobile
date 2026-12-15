import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

import '../api/lms_repository.dart';
import '../api/models.dart';
import '../core/app_state.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';
import 'exam_screens.dart';
import 'pdf_screen.dart';

/// "Tests" tab: online exams and weekly papers with marks.
class TestsScreen extends StatefulWidget {
  const TestsScreen({super.key, this.initialTab = 0});
  final int initialTab;

  @override
  State<TestsScreen> createState() => _TestsScreenState();
}

class _TestsScreenState extends State<TestsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this, initialIndex: widget.initialTab.clamp(0, 1));

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return SafeArea(
      bottom: false,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
          child: Align(alignment: Alignment.centerLeft, child: Text(app.t('tests'), style: Theme.of(context).textTheme.headlineMedium)),
        ),
        Container(
          margin: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: const Color(0xFFEDEFF3), borderRadius: BorderRadius.circular(14)),
          child: TabBar(
            controller: _tabs,
            dividerColor: Colors.transparent,
            indicatorSize: TabBarIndicatorSize.tab,
            indicator: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(11), boxShadow: HM.softShadow()),
            labelColor: HM.ink,
            unselectedLabelColor: HM.muted,
            labelStyle: const TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w600, fontSize: 14),
            splashFactory: NoSplash.splashFactory,
            overlayColor: const WidgetStatePropertyAll(Colors.transparent),
            tabs: [
              Tab(height: 38, text: app.t('exams')),
              Tab(height: 38, text: app.t('papers')),
            ],
          ),
        ),
        Expanded(child: TabBarView(controller: _tabs, children: const [_ExamsTab(), _PapersTab()])),
      ]),
    );
  }
}

// ───────────────────────── exams ─────────────────────────

class _ExamsTab extends StatelessWidget {
  const _ExamsTab();

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return Loader<List<ExamWithStatus>>(
      load: () => LmsRepository(app.api).exams(),
      builder: (context, exams, reload) {
        if (exams.isEmpty) return ListView(children: [const SizedBox(height: 60), EmptyState(icon: Icons.quiz_outlined, text: app.t('noExams'))]);
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              for (final e in exams) Padding(padding: const EdgeInsets.only(bottom: 12), child: _ExamCard(item: e, onChanged: reload)),
            ].staggered(),
          ),
        );
      },
    );
  }
}

class _ExamCard extends StatelessWidget {
  const _ExamCard({required this.item, required this.onChanged});
  final ExamWithStatus item;
  final Future<void> Function() onChanged;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final e = item.exam;
    final fmt = Fmt(context);
    final (String label, Color color) = item.finished
        ? (app.t('done'), HM.success)
        : item.started
            ? (app.t('continueExam'), HM.orange)
            : e.notOpenYet
                ? (app.t('notOpenYet'), HM.muted)
                : e.isClosed
                    ? (app.t('closed'), HM.danger)
                    : (app.t('openNow'), HM.primary);
    final sub = item.submission;
    return AppCard(
      onTap: () async {
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ExamIntroScreen(item: item)));
        await onChanged();
      },
      child: Row(children: [
        IconBadge(icon: item.finished ? Icons.task_alt_rounded : (e.isMcq ? Icons.quiz_outlined : Icons.edit_note_rounded), color: color),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(e.title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: HM.ink, letterSpacing: -0.2)),
            if ((e.classTitle ?? '').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2), child: Text(e.classTitle!, style: const TextStyle(color: HM.muted, fontWeight: FontWeight.w500, fontSize: 13))),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 6, children: [
              Pill(label, color: color),
              if (e.isMcq && e.totalQuestions > 0) Pill(app.t('questions', {'n': e.totalQuestions}), color: HM.violet),
              if (e.durationMinutes > 0) Pill(app.t('minutes', {'n': e.durationMinutes}), color: HM.teal, icon: Icons.timer_rounded),
              if (e.notOpenYet && e.opensAt != null) Pill(fmt.dateTime(e.opensAt!.toLocal()), color: HM.muted, icon: Icons.event_rounded),
              if (item.finished && sub?.score != null && (sub?.totalMarks ?? 0) > 0)
                Pill('${Fmt.marks(sub!.score!)}/${Fmt.marks(sub.totalMarks!)}', color: HM.success, icon: Icons.star_rounded),
            ]),
          ]),
        ),
        const Icon(Icons.chevron_right_rounded, color: HM.subtle, size: 24),
      ]),
    );
  }
}

// ───────────────────────── papers ─────────────────────────

class _PapersData {
  _PapersData(this.papers, this.stats);
  final List<Paper> papers;
  final PaperStats? stats;
}

class _PapersTab extends StatelessWidget {
  const _PapersTab();

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final repo = LmsRepository(app.api);
    return Loader<_PapersData>(
      load: () async {
        final r = await Future.wait([repo.papers(app.profile?.alYear), repo.paperStats()]);
        return _PapersData(r[0] as List<Paper>, r[1] as PaperStats?);
      },
      builder: (context, data, reload) {
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              if (data.stats != null && data.stats!.papers > 0) _StatsCard(stats: data.stats!),
              if (data.papers.isEmpty) ...[const SizedBox(height: 40), EmptyState(icon: Icons.description_outlined, text: app.t('noPapers'))],
              for (final p in data.papers) Padding(padding: const EdgeInsets.only(bottom: 12), child: _PaperCard(paper: p)),
            ].staggered(),
          ),
        );
      },
    );
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.stats});
  final PaperStats stats;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    Widget stat(String value, String label) => Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.5)),
            const SizedBox(height: 2),
              Text(label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w500)),
            ]),
          ),
        );
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(gradient: HM.heroGradient, borderRadius: BorderRadius.circular(20), boxShadow: HM.glow(HM.primary)),
      child: Column(children: [
        Row(children: [
          stat('${stats.papers}', app.t('papersDone')),
          stat('${stats.avgPct.round()}%', app.t('average')),
          stat('${stats.bestPct.round()}%', app.t('best')),
          stat('${stats.streak}', app.t('streak')),
        ]),
        if (stats.lastRank != null && stats.lastEntrants != null) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(10)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.emoji_events_outlined, color: Colors.white, size: 17),
              const SizedBox(width: 6),
              Text(app.t('islandRank', {'rank': stats.lastRank, 'n': stats.lastEntrants}),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
            ]),
          ),
        ],
      ]),
    );
  }
}

class _PaperCard extends StatelessWidget {
  const _PaperCard({required this.paper});
  final Paper paper;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final p = paper;
    final pct = p.percent;
    final color = pct == null ? HM.muted : (pct >= 75 ? HM.success : (pct >= 50 ? HM.primary : (pct >= 35 ? HM.orange : HM.danger)));
    void open(String title, String path) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => PdfScreen(title: title, bucket: 'papers', path: path)));
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          _DateTile(date: p.paperDate),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: HM.ink, letterSpacing: -0.2)),
              const SizedBox(height: 4),
              Text(
                p.myMarks == null ? app.t('notSat') : '${app.t('marks')}: ${Fmt.marks(p.myMarks!)}/${Fmt.marks(p.totalMarks)}',
                style: TextStyle(color: p.myMarks == null ? HM.muted : HM.body, fontWeight: FontWeight.w500, fontSize: 13.5),
              ),
            ]),
          ),
          if (pct != null)
            Text('$pct%', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: color, letterSpacing: -0.5)),
        ]),
        if (pct != null) ...[
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: pct / 100),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => LinearProgressIndicator(value: v, minHeight: 6, color: color, backgroundColor: color.withValues(alpha: 0.12)),
            ),
          ),
        ],
        if ((p.myRemark ?? '').isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.chat_bubble_outline_rounded, size: 15, color: HM.muted),
            const SizedBox(width: 6),
            Expanded(child: Text(p.myRemark!, style: const TextStyle(color: HM.muted, fontWeight: FontWeight.w500, fontSize: 13.5))),
          ]),
        ],
        if (((p.paperPath ?? '').isNotEmpty) || ((p.answersPath ?? '').isNotEmpty && p.answersVisible)) ...[
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            if ((p.paperPath ?? '').isNotEmpty)
              p.paperLocked
                  ? Pill(app.t('locked'), color: HM.muted, icon: Icons.lock_rounded)
                  : _SmallAction(icon: Icons.description_rounded, label: app.t('paperPdf'), onTap: () => open(p.title, p.paperPath!)),
            if ((p.answersPath ?? '').isNotEmpty && p.answersVisible)
              _SmallAction(icon: Icons.fact_check_rounded, label: app.t('answersPdf'), color: HM.success, onTap: () => open('${p.title} · ${app.t('answersPdf')}', p.answersPath!)),
          ]),
        ],
      ]),
    );
  }
}

class _DateTile extends StatelessWidget {
  const _DateTile({this.date});
  final DateTime? date;

  @override
  Widget build(BuildContext context) {
    final d = date;
    final months = context.t('months').split(',');
    return Container(
      width: 50,
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(color: HM.primaryMist, borderRadius: BorderRadius.circular(12), border: Border.all(color: HM.primarySoft)),
      child: Column(children: [
        Text(d == null ? '–' : '${d.day}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: HM.primaryDeep, height: 1.1)),
        Text(d == null ? '' : months[d.month - 1].characters.take(3).toString(),
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: HM.primary)),
      ]),
    );
  }
}

class _SmallAction extends StatelessWidget {
  const _SmallAction({required this.icon, required this.label, required this.onTap, this.color = HM.primary});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(10)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 13.5)),
        ]),
      ),
    ).animate().fadeIn(duration: 250.ms);
  }
}
