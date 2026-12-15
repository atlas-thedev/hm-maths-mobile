import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/lms_repository.dart';
import '../api/models.dart';
import '../core/app_state.dart';
import '../core/config.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';

const _optionLetters = ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H'];

// ───────────────────────── intro ─────────────────────────

/// Exam details and rules, then start (or continue, or see the result).
class ExamIntroScreen extends StatefulWidget {
  const ExamIntroScreen({super.key, required this.item});
  final ExamWithStatus item;

  @override
  State<ExamIntroScreen> createState() => _ExamIntroScreenState();
}

class _ExamIntroScreenState extends State<ExamIntroScreen> {
  bool _loading = false;

  Exam get exam => widget.item.exam;

  Future<void> _start() async {
    setState(() => _loading = true);
    final nav = Navigator.of(context);
    try {
      final s = await LmsRepository(context.appRead.api).startExam(exam.id);
      if (!mounted) return;
      if (s.status != 'in_progress') {
        nav.pushReplacement(MaterialPageRoute(builder: (_) => ExamReviewScreen(exam: exam)));
        return;
      }
      nav.pushReplacement(MaterialPageRoute(builder: (_) => ExamRunnerScreen(exam: exam, start: s)));
    } catch (e) {
      if (mounted) showToast(context, friendlyError(context, e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final item = widget.item;
    final rules = [
      (Icons.timer_outlined, app.t('rule1')),
      (Icons.save_outlined, app.t('rule2')),
      (Icons.send_outlined, app.t('rule3')),
      (Icons.looks_one_outlined, app.t('rule4')),
    ];

    Widget action;
    if (item.finished) {
      action = AppButton(
        label: app.t('seeResult'),
        icon: Icons.emoji_events_rounded,
        light: true,
        onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => ExamReviewScreen(exam: exam))),
      );
    } else if (!exam.isMcq) {
      action = Column(children: [
        Text(app.t('structuredOnWeb'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: HM.body)),
        const SizedBox(height: 14),
        AppButton(
          label: app.t('openWebsite'),
          icon: Icons.open_in_new_rounded,
          onTap: () => launchUrl(Uri.parse('${AppConfig.baseUrl}/dashboard/exams/${exam.id}'), mode: LaunchMode.externalApplication),
        ),
      ]);
    } else if (!item.started && exam.notOpenYet) {
      action = AppButton(label: app.t('notOpenYet'), icon: Icons.lock_clock_rounded, color: HM.surface2);
    } else if (!item.started && exam.isClosed) {
      action = AppButton(label: app.t('closed'), icon: Icons.lock_rounded, color: HM.surface2);
    } else {
      action = AppButton(
        label: item.started ? app.t('continueExam') : app.t('startExam'),
        icon: Icons.play_arrow_rounded,
        color: HM.lime,
        loading: _loading,
        onTap: _start,
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: ListView(
          padding: EdgeInsets.zero,
          children: [
            LightHeader(
              title: app.t('exams'),
              child: Container(
                height: 210,
                width: double.infinity,
                decoration: BoxDecoration(color: HM.primary, borderRadius: BorderRadius.circular(28)),
                clipBehavior: Clip.antiAlias,
                child: Stack(children: [
                  const Positioned(right: -30, top: -20, child: MathArt(size: 200)),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                          child: Icon(exam.isMcq ? Icons.quiz_outlined : Icons.edit_note_rounded, color: HM.primary, size: 22),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(exam.classTitle ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500, fontSize: 14)),
                        ),
                      ]),
                      const Spacer(),
                      Text(exam.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700, height: 1.15, letterSpacing: -0.8)),
                      const SizedBox(height: 12),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        if (exam.isMcq && exam.totalQuestions > 0) _HeroChip(icon: Icons.format_list_numbered_rounded, label: app.t('questions', {'n': exam.totalQuestions})),
                        if (exam.durationMinutes > 0) _HeroChip(icon: Icons.timer_outlined, label: app.t('minutes', {'n': exam.durationMinutes})),
                      ]),
                    ]),
                  ),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 40),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                if ((exam.description ?? '').isNotEmpty) ...[
                  Text(exam.description!, style: const TextStyle(fontSize: 15.5, color: HM.body, height: 1.5)),
                  const SizedBox(height: 20),
                ],
                if (exam.isMcq && !item.finished) ...[
                  Text(app.t('examRulesTitle'), style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  for (final (i, (icon, text)) in rules.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        radius: 24,
                        padding: const EdgeInsets.all(16),
                        child: Row(children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(color: i == 0 ? HM.lime : HM.surface2, shape: BoxShape.circle),
                            child: Icon(icon, size: 21, color: i == 0 ? HM.onLime : HM.ink),
                          ),
                          const SizedBox(width: 14),
                          Expanded(child: Text(text, style: const TextStyle(fontSize: 14.5, height: 1.4, color: HM.body))),
                        ]),
                      ),
                    ),
                ],
                const SizedBox(height: 18),
                action,
              ].staggered(stepMs: 60),
            ),
          ),
        ],
      ),
    ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(30)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 16, color: Colors.white),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
      ]),
    );
  }
}

// ───────────────────────── runner ─────────────────────────

/// One question per screen, big answer buttons, a timer that follows the server's clock.
class ExamRunnerScreen extends StatefulWidget {
  const ExamRunnerScreen({super.key, required this.exam, required this.start});
  final Exam exam;
  final ExamStart start;

  @override
  State<ExamRunnerScreen> createState() => _ExamRunnerScreenState();
}

class _ExamRunnerScreenState extends State<ExamRunnerScreen> {
  late final Duration _offset = widget.start.serverNow.difference(DateTime.now());
  late Map<String, int> _answers = Map.of(widget.start.answers);
  int _current = 0;
  int _forward = 1;
  Duration _left = Duration.zero;
  Timer? _ticker;
  bool _submitting = false;
  bool _submitted = false;
  bool _warned = false;
  SharedPreferences? _prefs;

  String get _key => 'hm-exam-${widget.exam.id}';
  List<McqQuestion> get _qs => widget.start.questions;

  @override
  void initState() {
    super.initState();
    _restore();
    _tick();
    _ticker = Timer.periodic(const Duration(milliseconds: 500), (_) => _tick());
  }

  Future<void> _restore() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_key);
    if (raw == null) return;
    try {
      final saved = (jsonDecode(raw) as Map).map((k, v) => MapEntry('$k', (v as num).toInt()));
      if (mounted) setState(() => _answers = {..._answers, ...saved});
    } catch (_) {}
  }

  void _tick() {
    final left = widget.start.deadline.difference(DateTime.now().add(_offset));
    if (!mounted) return;
    setState(() => _left = left.isNegative ? Duration.zero : left);
    if (!_warned && left.inSeconds <= 60 && left.inSeconds > 0) {
      _warned = true;
      HapticFeedback.heavyImpact();
      showToast(context, context.t('lastMinute'));
    }
    if (left <= Duration.zero) _submit(auto: true);
  }

  void _choose(int option) {
    HapticFeedback.selectionClick();
    final q = _qs[_current];
    setState(() => _answers[q.id] = option);
    _prefs?.setString(_key, jsonEncode(_answers));
  }

  void _go(int index) {
    if (index < 0 || index >= _qs.length) return;
    setState(() {
      _forward = index > _current ? 1 : -1;
      _current = index;
    });
  }

  Future<void> _submit({bool auto = false}) async {
    if (_submitted || _submitting) return;
    setState(() => _submitting = true);
    final app = context.appRead;
    final nav = Navigator.of(context);
    try {
      final r = await LmsRepository(app.api).submitMcq(widget.exam.id, _answers);
      _submitted = true;
      _ticker?.cancel();
      await _prefs?.remove(_key);
      if (!mounted) return;
      if (auto) showToast(context, app.t('autoSubmitted'));
      nav.pushReplacement(MaterialPageRoute(builder: (_) => ExamResultScreen(exam: widget.exam, score: r.score, total: r.total)));
    } catch (e) {
      if (mounted) {
        setState(() => _submitting = false);
        showToast(context, friendlyError(context, e));
      }
    }
  }

  Future<void> _confirmSubmit() async {
    final app = context.appRead;
    final missing = _qs.where((q) => !_answers.containsKey(q.id)).length;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          IconBadge(icon: missing == 0 ? Icons.task_alt_rounded : Icons.help_outline_rounded, color: missing == 0 ? HM.success : HM.warning, size: 56),
          const SizedBox(height: 12),
          Text(app.t('confirmSubmit'), style: Theme.of(ctx).textTheme.headlineSmall),
          if (missing > 0) ...[
            const SizedBox(height: 6),
            Text(app.t('unanswered', {'n': missing}), textAlign: TextAlign.center, style: const TextStyle(color: HM.warning, fontWeight: FontWeight.w600, fontSize: 15)),
          ],
          const SizedBox(height: 20),
          AppButton(label: app.t('yesSubmit'), icon: Icons.send_rounded, color: HM.lime, onTap: () => Navigator.pop(ctx, true)),
          const SizedBox(height: 10),
          AppButton(label: app.t('notYet'), outlined: true, onTap: () => Navigator.pop(ctx, false)),
        ]),
      ),
    );
    if (ok == true) _submit();
  }

  Future<bool> _confirmLeave() async {
    final app = context.appRead;
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(app.t('leaveExam'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, height: 1.45)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(app.t('leave'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, false), child: Text(app.t('stay'))),
        ],
      ),
    );
    return leave == true;
  }

  void _showGrid() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(context.t('questionsList'), style: Theme.of(ctx).textTheme.titleLarge),
          const SizedBox(height: 14),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (var i = 0; i < _qs.length; i++)
              Pressable(
                onTap: () {
                  Navigator.pop(ctx);
                  _go(i);
                },
                child: Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _answers.containsKey(_qs[i].id) ? HM.lime : HM.surface2,
                    shape: BoxShape.circle,
                    border: Border.all(color: i == _current ? Colors.white : Colors.transparent, width: 2),
                  ),
                  child: Text('${i + 1}',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: _answers.containsKey(_qs[i].id) ? HM.onLime : HM.body)),
                ),
              ),
          ]),
        ]),
      ),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final qs = _qs;
    final answered = qs.where((q) => _answers.containsKey(q.id)).length;
    final low = _left.inSeconds < 60;
    final mm = _left.inMinutes.toString().padLeft(2, '0');
    final ss = (_left.inSeconds % 60).toString().padLeft(2, '0');

    Widget timer = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(color: low ? HM.danger : HM.lime, borderRadius: BorderRadius.circular(30)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.timer_outlined, size: 18, color: low ? Colors.white : HM.onLime),
        const SizedBox(width: 6),
        Text('$mm:$ss', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: low ? Colors.white : HM.onLime, fontFeatures: const [FontFeature.tabularFigures()])),
      ]),
    );
    if (low) timer = timer.animate(onPlay: (c) => c.repeat(reverse: true)).fade(begin: 1, end: 0.75, duration: 500.ms);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || _submitting) return;
        final nav = Navigator.of(context);
        if (await _confirmLeave()) nav.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 68,
          leading: Padding(
            padding: const EdgeInsets.only(left: 14),
            child: Center(child: RoundIconButton(icon: Icons.close_rounded, size: 46, onTap: () => Navigator.of(context).maybePop())),
          ),
          leadingWidth: 64,
          title: Text(widget.exam.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          actions: [Padding(padding: const EdgeInsets.only(right: 14), child: timer)],
        ),
        body: qs.isEmpty
            ? EmptyState(icon: Icons.quiz_outlined, text: app.t('noExams'))
            : Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                  child: Row(children: [
                    Expanded(child: ProgressLine(value: answered / qs.length, color: HM.lime)),
                    const SizedBox(width: 10),
                    Pressable(
                      onTap: _showGrid,
                      child: Pill(app.t('answered', {'done': answered, 'total': qs.length}), color: HM.ink, icon: Icons.grid_view_rounded),
                    ),
                  ]),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 320),
                    switchInCurve: Curves.easeOutCubic,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween(begin: Offset(0.06 * _forward, 0), end: Offset.zero).animate(anim),
                        child: child,
                      ),
                    ),
                    child: _QuestionView(
                      key: ValueKey(_current),
                      index: _current,
                      total: qs.length,
                      question: qs[_current],
                      selected: _answers[qs[_current].id],
                      onChoose: _choose,
                    ),
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 6, 18, 12),
                    child: Row(children: [
                      if (_current > 0) ...[
                        Expanded(child: AppButton(label: app.t('previous'), icon: Icons.arrow_back_rounded, outlined: true, onTap: () => _go(_current - 1))),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        flex: 2,
                        child: _current < qs.length - 1
                            ? AppButton(label: app.t('next'), icon: Icons.arrow_forward_rounded, light: true, onTap: () => _go(_current + 1))
                            : AppButton(label: app.t('submit'), icon: Icons.send_rounded, color: HM.lime, loading: _submitting, onTap: _confirmSubmit),
                      ),
                    ]),
                  ),
                ),
              ]),
      ),
    );
  }
}

class _QuestionView extends StatelessWidget {
  const _QuestionView({super.key, required this.index, required this.total, required this.question, required this.selected, required this.onChoose});
  final int index;
  final int total;
  final McqQuestion question;
  final int? selected;
  final ValueChanged<int> onChoose;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      children: [
        Row(children: [
          Text(app.t('questionOf', {'n': index + 1, 'total': total}),
              style: const TextStyle(color: HM.muted, fontWeight: FontWeight.w600, fontSize: 13)),
          const Spacer(),
          if (question.marks != 1) Pill('${question.marks} ${app.t('marks')}', color: HM.muted),
        ]),
        const SizedBox(height: 12),
        Text(question.text, style: const TextStyle(fontSize: 23, height: 1.35, fontWeight: FontWeight.w600, color: HM.ink, letterSpacing: -0.5)),
        const SizedBox(height: 20),
        for (var i = 0; i < question.options.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _OptionTile(index: i, text: question.options[i], selected: selected == i, onTap: () => onChoose(i)),
          ),
      ].staggered(stepMs: 45),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({required this.index, required this.text, required this.selected, required this.onTap});
  final int index;
  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const color = HM.lime;
    return Pressable(
      onTap: onTap,
      haptic: false,
      scale: 0.985,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? HM.lime : HM.surface,
          borderRadius: BorderRadius.circular(40),
        ),
        child: Row(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: selected ? HM.onLime : HM.surface2, shape: BoxShape.circle),
            child: Text(_optionLetters[index % _optionLetters.length],
                style: TextStyle(color: selected ? color : HM.body, fontWeight: FontWeight.w700, fontSize: 15)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: TextStyle(fontSize: 16, height: 1.4, fontWeight: selected ? FontWeight.w600 : FontWeight.w500, color: selected ? HM.onLime : HM.ink)),
          ),
          AnimatedOpacity(
            opacity: selected ? 1 : 0,
            duration: const Duration(milliseconds: 180),
            child: const Padding(padding: EdgeInsets.only(right: 4), child: Icon(Icons.check_circle_rounded, color: HM.onLime, size: 22)),
          ),
        ]),
      ),
    );
  }
}

// ───────────────────────── result ─────────────────────────

class ExamResultScreen extends StatefulWidget {
  const ExamResultScreen({super.key, required this.exam, required this.score, required this.total});
  final Exam exam;
  final double score;
  final double total;

  @override
  State<ExamResultScreen> createState() => _ExamResultScreenState();
}

class _ExamResultScreenState extends State<ExamResultScreen> {
  final _confetti = ConfettiController(duration: const Duration(seconds: 3));

  int get _pct => widget.total <= 0 ? 0 : (widget.score / widget.total * 100).round();

  @override
  void initState() {
    super.initState();
    if (_pct >= 50) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _confetti.play());
    }
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final great = _pct >= 50;
    return Scaffold(
      appBar: AppBar(),
      body: Stack(children: [
        // Behind the content, so the falling confetti never hides the score.
        Align(
          alignment: const Alignment(0, -1.3),
          child: ConfettiWidget(
            confettiController: _confetti,
            blastDirectionality: BlastDirectionality.explosive,
            numberOfParticles: 22,
            gravity: 0.25,
            colors: const [HM.primary, HM.lime, Color(0xFF93C5FD), Colors.white],
          ),
        ),
        ListView(
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 40),
          children: [
            const SizedBox(height: 8),
            Text(great ? app.t('greatJob') : app.t('goodTry'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 6),
            Text(widget.exam.title, textAlign: TextAlign.center, style: const TextStyle(color: HM.muted, fontWeight: FontWeight.w500)),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
              decoration: BoxDecoration(color: HM.surface, borderRadius: BorderRadius.circular(32)),
              child: Column(children: [
                Center(child: ScoreRing(percent: _pct, label: '${Fmt.marks(widget.score)}/${Fmt.marks(widget.total)}')),
                const SizedBox(height: 14),
                Text(app.t('yourScore'), textAlign: TextAlign.center, style: const TextStyle(color: HM.muted, fontWeight: FontWeight.w500)),
              ]),
            ),
            const SizedBox(height: 24),
            AppButton(
              label: app.t('seeAnswers'),
              icon: Icons.fact_check_rounded,
              color: HM.lime,
              onTap: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => ExamReviewScreen(exam: widget.exam))),
            ),
            const SizedBox(height: 12),
            AppButton(
              label: app.t('leaderboard'),
              icon: Icons.leaderboard_rounded,
              light: true,
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => LeaderboardScreen(exam: widget.exam))),
            ),
          ].staggered(stepMs: 80),
        ),
      ]),
    );
  }
}

/// A ring that fills up to the score.
class ScoreRing extends StatelessWidget {
  const ScoreRing({super.key, required this.percent, required this.label, this.size = 170});
  final int percent;
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = percent >= 75 ? HM.lime : (percent >= 50 ? HM.primary : (percent >= 35 ? HM.orange : HM.danger));
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: percent / 100),
      duration: const Duration(milliseconds: 1400),
      curve: Curves.easeOutCubic,
      builder: (_, v, _) => SizedBox(
        width: size,
        height: size,
        child: Stack(alignment: Alignment.center, children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(value: v, strokeWidth: 14, strokeCap: StrokeCap.round, color: color, backgroundColor: HM.surface2),
          ),
          Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${(v * 100).round()}%', style: TextStyle(fontSize: size * 0.21, fontWeight: FontWeight.w700, color: HM.ink, letterSpacing: -1)),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w500, color: HM.muted, fontSize: 14)),
          ]),
        ]),
      ),
    );
  }
}

// ───────────────────────── review ─────────────────────────

class ExamReviewScreen extends StatelessWidget {
  const ExamReviewScreen({super.key, required this.exam});
  final Exam exam;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final fmt = Fmt(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(exam.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: RoundIconButton(
              icon: Icons.leaderboard_rounded,
              size: 46,
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => LeaderboardScreen(exam: exam))),
            ),
          ),
        ],
      ),
      body: Loader<ExamReview>(
        load: () => LmsRepository(app.api).review(exam.id),
        builder: (context, r, reload) {
          final showAnswers = r.answersOpen && r.questions.any((q) => q.correct != null);
          return RefreshIndicator(
            onRefresh: reload,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 40),
              children: [
                Center(child: ScoreRing(percent: r.percent, label: '${Fmt.marks(r.score)}/${Fmt.marks(r.total)}', size: 140)),
                const SizedBox(height: 10),
                Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: [
                  if (r.submittedAt != null) Pill(fmt.dateTime(r.submittedAt!.toLocal()), color: HM.muted, icon: Icons.check_circle_rounded),
                  if (r.isLate) Pill(app.t('late'), color: HM.danger),
                ]),
                if (!showAnswers && r.answersFrom != null) ...[
                  const SizedBox(height: 14),
                  AppCard(
                    color: HM.primarySoft,
                    child: Row(children: [
                      const Icon(Icons.lock_clock_outlined, color: Color(0xFF8DB2FF), size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(app.t('answersLater', {'date': fmt.dateTime(r.answersFrom!.toLocal())}),
                            style: const TextStyle(fontWeight: FontWeight.w500, color: HM.ink)),
                      ),
                    ]),
                  ),
                ],
                const SizedBox(height: 16),
                for (var i = 0; i < r.questions.length; i++)
                  Padding(padding: const EdgeInsets.only(bottom: 14), child: _ReviewCard(n: i + 1, q: r.questions[i], showAnswers: showAnswers)),
              ].staggered(stepMs: 40),
            ),
          );
        },
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.n, required this.q, required this.showAnswers});
  final int n;
  final ReviewQuestion q;
  final bool showAnswers;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    final status = !showAnswers ? null : (q.yours == null ? HM.muted : (q.right ? HM.success : HM.danger));
    return AppCard(
      radius: 28,
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Pill('$n', color: status ?? HM.primary),
          const Spacer(),
          if (status != null)
            Icon(q.yours == null ? Icons.remove_circle_outline_rounded : (q.right ? Icons.check_circle_rounded : Icons.cancel_rounded), color: status, size: 22),
        ]),
        const SizedBox(height: 8),
        Text(q.text, style: const TextStyle(fontSize: 17, height: 1.4, fontWeight: FontWeight.w600, color: HM.ink, letterSpacing: -0.3)),
        const SizedBox(height: 10),
        for (var i = 0; i < q.options.length; i++) _reviewOption(i, app),
        if (q.yours == null)
          Padding(padding: const EdgeInsets.only(top: 4), child: Text(app.t('notAnswered'), style: const TextStyle(color: HM.muted, fontWeight: FontWeight.w500, fontSize: 13))),
        if (showAnswers && (q.explanation ?? '').trim().isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: HM.warningSoft, borderRadius: BorderRadius.circular(20)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.lightbulb_outline_rounded, size: 18, color: HM.warning),
              const SizedBox(width: 8),
              Expanded(
                child: Text('${app.t('explanation')}: ${q.explanation!.trim()}',
                    style: const TextStyle(fontWeight: FontWeight.w500, height: 1.45, color: HM.body, fontSize: 14)),
              ),
            ]),
          ),
        ],
      ]),
    );
  }

  Widget _reviewOption(int i, AppState app) {
    final isCorrect = showAnswers && q.correct == i;
    final isMine = q.yours == i;
    final wrongMine = showAnswers && isMine && !isCorrect;
    final color = isCorrect ? HM.success : (wrongMine ? HM.danger : (isMine ? HM.primary : HM.muted));
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: (isCorrect || isMine) ? color.withValues(alpha: 0.14) : HM.surface2,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: (isCorrect || isMine) ? color.withValues(alpha: 0.7) : Colors.transparent, width: 1.4),
      ),
      child: Row(children: [
        Text(_optionLetters[i % _optionLetters.length], style: TextStyle(fontWeight: FontWeight.w700, color: color, fontSize: 14)),
        const SizedBox(width: 10),
        Expanded(child: Text(q.options[i], style: const TextStyle(fontWeight: FontWeight.w500, color: HM.ink))),
        if (isCorrect) Pill(app.t('correct'), color: HM.success),
        if (isMine && !isCorrect) Pill(app.t('yourAnswer'), color: color),
      ]),
    );
  }
}

// ───────────────────────── leaderboard ─────────────────────────

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key, required this.exam});
  final Exam exam;

  @override
  Widget build(BuildContext context) {
    final app = context.app;
    return Scaffold(
      appBar: AppBar(title: Text(app.t('leaderboard'))),
      body: Loader<List<LeaderRow>>(
        load: () => LmsRepository(app.api).examLeaderboard(exam.id),
        builder: (context, rows, reload) {
          if (rows.isEmpty) return EmptyState(icon: Icons.leaderboard_outlined, text: app.t('noRanks'));
          return RefreshIndicator(
            onRefresh: reload,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 40),
              children: [
                Text(exam.title, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 16),
                for (final r in rows) Padding(padding: const EdgeInsets.only(bottom: 10), child: _LeaderTile(row: r)),
              ].staggered(stepMs: 35),
            ),
          );
        },
      ),
    );
  }
}

class _LeaderTile extends StatelessWidget {
  const _LeaderTile({required this.row});
  final LeaderRow row;

  @override
  Widget build(BuildContext context) {
    final medal = switch (row.rank) { 1 => HM.lime, 2 => const Color(0xFFE4E4E7), 3 => HM.orange, _ => null };
    final pct = row.total <= 0 ? 0 : (row.score / row.total * 100).round();
    final fg = row.isMe ? HM.onLime : HM.ink;
    final sub = row.isMe ? HM.onLime.withValues(alpha: 0.6) : HM.muted;
    return AppCard(
      color: row.isMe ? HM.lime : HM.surface,
      radius: 40,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(children: [
        SizedBox(
          width: 50,
          child: medal != null
              ? Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: medal, shape: BoxShape.circle),
                  child: Text('${row.rank}', style: const TextStyle(fontWeight: FontWeight.w800, color: HM.onLime, fontSize: 15)),
                )
              : Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: row.isMe ? HM.onLime : HM.surface2, shape: BoxShape.circle),
                  child: Text('${row.rank}', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: row.isMe ? HM.lime : HM.body)),
                ),
        ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(row.isMe ? '${row.name} (${context.t('you')})' : row.name,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15.5, color: fg)),
            if ((row.town ?? '').isNotEmpty) Text(row.town!, style: TextStyle(color: sub, fontWeight: FontWeight.w500, fontSize: 13)),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${Fmt.marks(row.score)}/${Fmt.marks(row.total)}', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15.5, color: fg)),
          Text('${math.max(0, pct)}%', style: TextStyle(color: sub, fontWeight: FontWeight.w500, fontSize: 13)),
          const SizedBox(width: 4),
        ]),
      ]),
    );
  }
}
