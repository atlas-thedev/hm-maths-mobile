import '../core/config.dart';
import 'api_client.dart';
import 'models.dart';

/// A class the student can open, with the months they have paid for (empty for free classes).
class MyClass {
  MyClass({required this.cls, required this.paidMonths, required this.pendingMonths, required this.free});
  final ClassRow cls;
  final List<String> paidMonths;
  final List<String> pendingMonths;
  final bool free;
}

class ExamWithStatus {
  ExamWithStatus(this.exam, this.submission);
  final Exam exam;
  final ExamSubmission? submission;
  bool get finished => submission != null && submission!.status != 'in_progress';
  bool get started => submission?.status == 'in_progress';
}

class LiveWindow {
  LiveWindow({required this.start, required this.end, required this.unlock, required this.close});
  final DateTime start;
  final DateTime end;
  final DateTime unlock;
  final DateTime close;

  bool get isOpen {
    final now = DateTime.now();
    return !now.isBefore(unlock) && now.isBefore(close);
  }

  bool get isLive {
    final now = DateTime.now();
    return !now.isBefore(start) && now.isBefore(end);
  }

  bool get ended => !DateTime.now().isBefore(close);

  static LiveWindow? of(Lesson l) {
    final s = l.liveStart;
    if (s == null) return null;
    final minutes = l.durationMinutes ?? l.classDuration ?? AppConfig.liveDefaultMinutes;
    final end = s.add(Duration(minutes: minutes));
    return LiveWindow(
      start: s,
      end: end,
      unlock: s.subtract(const Duration(minutes: AppConfig.liveUnlockMinutes)),
      close: end.add(const Duration(minutes: AppConfig.liveGraceMinutes)),
    );
  }
}

/// Every query the student screens need. Row-level security on the server decides what comes back,
/// exactly like on the website.
class LmsRepository {
  LmsRepository(this.api);
  final ApiClient api;

  String get _uid => api.userId ?? '';

  static String _in(Iterable<String> ids) => 'in.(${ids.join(',')})';

  // ───────────── classes ─────────────

  Future<List<MyClass>> myClasses(int? alYear) async {
    final results = await Future.wait([
      api.select('enrollments', {
        'select': 'id,class_id,month,status,access_until,classes(*)',
        'student_id': 'eq.$_uid',
        'order': 'month.desc',
      }),
      api.select('classes', {'select': '*', 'is_free': 'eq.true', 'is_active': 'eq.true', 'order': 'created_at.desc'}),
    ]);
    final enrollments = results[0].map(Enrollment.fromJson).toList();
    final free = results[1].map(ClassRow.fromJson).where((c) => c.freeFor(alYear)).toList();

    final byClass = <String, MyClass>{};
    for (final e in enrollments) {
      final cls = e.cls;
      if (cls == null || e.status == 'rejected') continue;
      final mc = byClass.putIfAbsent(cls.id, () => MyClass(cls: cls, paidMonths: [], pendingMonths: [], free: false));
      if (e.isOpen) {
        mc.paidMonths.add(e.month);
      } else if (e.status == 'pending') {
        mc.pendingMonths.add(e.month);
      } else if (e.status == 'approved') {
        mc.paidMonths.add(e.month); // expired months still list their (now locked) lessons
      }
    }
    for (final c in free) {
      byClass.putIfAbsent(c.id, () => MyClass(cls: c, paidMonths: [], pendingMonths: [], free: true));
    }
    final list = byClass.values.toList()
      ..sort((a, b) {
        final am = a.paidMonths.isEmpty ? '' : a.paidMonths.first;
        final bm = b.paidMonths.isEmpty ? '' : b.paidMonths.first;
        final c = bm.compareTo(am);
        return c != 0 ? c : a.cls.title.compareTo(b.cls.title);
      });
    return list;
  }

  /// Lessons of a class (and of its child classes when it is a Combo), newest month first.
  Future<List<Lesson>> lessonsFor(ClassRow cls) async {
    final ids = <String>[cls.id];
    if (cls.isCombo) {
      final kids = await api.select('combo_items', {'select': 'class_id', 'combo_id': 'eq.${cls.id}'});
      ids.addAll(kids.map((k) => '${k['class_id']}'));
    }
    final rows = await api.select('lessons', {
      'select': '*,classes(title,duration_minutes)',
      'class_id': _in(ids),
      'order': 'month.desc,week_number.asc,sort_order.asc,live_start_time.asc.nullslast',
    });
    return rows.map(Lesson.fromJson).toList();
  }

  /// Join links you may open right now (the server only returns them inside the live window).
  Future<Map<String, String>> liveLinks(Iterable<String> lessonIds) async {
    if (lessonIds.isEmpty) return {};
    final rows = await api.select('lesson_live_links', {'select': 'lesson_id,live_url', 'lesson_id': _in(lessonIds)});
    return {for (final r in rows) '${r['lesson_id']}': '${r['live_url']}'};
  }

  Future<List<Lesson>> upcomingLive({int limit = 5}) async {
    final since = DateTime.now().toUtc().subtract(const Duration(minutes: 600 + AppConfig.liveGraceMinutes));
    final rows = await api.select('lessons', {
      'select': '*,classes(title,duration_minutes)',
      'live_start_time': 'gte.${since.toIso8601String()}',
      'is_cancelled': 'eq.false',
      'order': 'live_start_time.asc',
      'limit': '${limit + 10}',
    });
    return rows.map(Lesson.fromJson).where((l) => !(LiveWindow.of(l)?.ended ?? true)).take(limit).toList();
  }

  // ───────────── notices & bell ─────────────

  Future<List<Notice>> notices({int limit = 50}) async {
    final rows = await api.select('notices', {'select': '*', 'order': 'is_pinned.desc,created_at.desc', 'limit': '$limit'});
    return rows.map(Notice.fromJson).toList();
  }

  Future<List<AppNotification>> notifications() async {
    final rows = await api.select('notifications', {'select': '*', 'order': 'created_at.desc', 'limit': '60'});
    return rows.map(AppNotification.fromJson).toList();
  }

  Future<int> unreadCount() async {
    final v = await api.rpc('unread_notification_count');
    return v is num ? v.toInt() : int.tryParse('$v') ?? 0;
  }

  Future<void> markAllRead() => api.rpc('mark_notifications_read', {'p_ids': null});

  // ───────────── exams ─────────────

  Future<List<ExamWithStatus>> exams() async {
    final results = await Future.wait([
      api.select('exams', {'select': '*,classes(title)', 'is_published': 'eq.true', 'order': 'created_at.desc'}),
      api.select('exam_submissions', {'select': 'exam_id,status,score,total_marks', 'student_id': 'eq.$_uid'}),
    ]);
    final subs = {for (final s in results[1].map(ExamSubmission.fromJson)) s.examId: s};
    return results[0].map(Exam.fromJson).map((e) => ExamWithStatus(e, subs[e.id])).toList();
  }

  Future<ExamStart> startExam(String examId) async =>
      ExamStart.fromJson((await api.rpc('start_exam', {'p_exam': examId}) as Map).cast());

  Future<({double score, double total})> submitMcq(String examId, Map<String, int> answers) async {
    final r = (await api.rpc('submit_mcq', {'p_exam': examId, 'p_answers': answers}) as Map).cast<String, dynamic>();
    return (score: (r['score'] as num?)?.toDouble() ?? 0, total: (r['total'] as num?)?.toDouble() ?? 0);
  }

  Future<ExamReview> review(String examId) async =>
      ExamReview.fromJson((await api.rpc('get_exam_review', {'p_exam': examId}) as Map).cast());

  Future<List<LeaderRow>> examLeaderboard(String examId) async {
    final rows = await api.rpc('get_leaderboard', {'p_exam': examId});
    return (rows as List? ?? const []).map((e) => LeaderRow.fromJson((e as Map).cast())).toList();
  }

  // ───────────── papers & marks ─────────────

  Future<List<Paper>> papers(int? alYear) async {
    final results = await Future.wait([
      api.select('papers', {'select': '*', 'order': 'paper_date.desc,created_at.desc', 'limit': '120'}),
      api.select('paper_marks', {'select': 'paper_id,marks,remark', 'student_id': 'eq.$_uid'}),
    ]);
    final marks = {for (final m in results[1]) '${m['paper_id']}': m};
    final list = results[0].map(Paper.fromJson).toList();
    for (final p in list) {
      final m = marks[p.id];
      if (m != null) {
        p.myMarks = (m['marks'] is num) ? (m['marks'] as num).toDouble() : double.tryParse('${m['marks']}');
        p.myRemark = m['remark'] as String?;
      }
    }
    return list.where((p) => p.myMarks != null || p.alYear == null || alYear == null || p.alYear == alYear).toList();
  }

  Future<PaperStats?> paperStats() async {
    try {
      final v = await api.rpc('get_my_paper_stats');
      return v is Map ? PaperStats.fromJson(v.cast()) : null;
    } catch (_) {
      return null;
    }
  }
}
