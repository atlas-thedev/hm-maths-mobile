// Plain data classes for the rows the LMS database returns (see db/DATABASE.md in hm-maths-lms-v2).

num? _num(Object? v) => v == null ? null : (v is num ? v : num.tryParse('$v'));
int _int(Object? v, [int fallback = 0]) => _num(v)?.toInt() ?? fallback;
double _double(Object? v, [double fallback = 0]) => _num(v)?.toDouble() ?? fallback;
String? _str(Object? v) => v == null ? null : '$v';
DateTime? _date(Object? v) => v == null ? null : DateTime.tryParse('$v')?.toLocal();
Map<String, dynamic>? _map(Object? v) => v is Map ? v.cast<String, dynamic>() : null;
List<dynamic> _list(Object? v) => v is List ? v : const [];

class Profile {
  Profile({
    required this.id,
    required this.fullName,
    this.mobile,
    this.nic,
    this.alYear,
    this.attempt,
    this.town,
    this.school,
    this.district,
    this.studentId,
    this.role = 'student',
  });

  final String id;
  final String fullName;
  final String? mobile;
  final String? nic;
  final int? alYear;
  final int? attempt;
  final String? town;
  final String? school;
  final String? district;
  final String? studentId;
  final String role;

  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
        id: '${j['id']}',
        fullName: _str(j['full_name']) ?? '',
        mobile: _str(j['mobile']),
        nic: _str(j['nic']),
        alYear: _num(j['al_year'])?.toInt(),
        attempt: _num(j['attempt'])?.toInt(),
        town: _str(j['town']),
        school: _str(j['school']),
        district: _str(j['district']),
        studentId: _str(j['student_id']),
        role: _str(j['role']) ?? 'student',
      );
}

class ClassRow {
  ClassRow({
    required this.id,
    required this.title,
    this.description,
    this.classType = 'Theory',
    this.targetYear,
    this.town,
    this.fee = 0,
    this.isFree = false,
    this.isActive = true,
    this.freeBatchYears = const [],
    this.durationMinutes,
    this.bannerUrl,
  });

  final String id;
  final String title;
  final String? description;
  final String classType;
  final int? targetYear;
  final String? town;
  final double fee;
  final bool isFree;
  final bool isActive;
  final List<int> freeBatchYears;
  final int? durationMinutes;
  final String? bannerUrl;

  bool get isCombo => classType == 'Combo';

  bool freeFor(int? alYear) =>
      isActive && isFree && (freeBatchYears.isEmpty || (alYear != null && freeBatchYears.contains(alYear)));

  factory ClassRow.fromJson(Map<String, dynamic> j) => ClassRow(
        id: '${j['id']}',
        title: _str(j['title']) ?? '',
        description: _str(j['description']),
        classType: _str(j['class_type']) ?? 'Theory',
        targetYear: _num(j['target_year'])?.toInt(),
        town: _str(j['town']),
        fee: _double(j['fee']),
        isFree: j['is_free'] == true,
        isActive: j['is_active'] != false,
        freeBatchYears: _list(j['free_batch_years']).map((e) => _int(e)).toList(),
        durationMinutes: _num(j['duration_minutes'])?.toInt(),
        bannerUrl: _str(j['banner_url']),
      );
}

class Enrollment {
  Enrollment({required this.id, required this.classId, required this.month, required this.status, this.accessUntil, this.cls});

  final String id;
  final String classId;
  final String month;
  final String status;
  final DateTime? accessUntil;
  final ClassRow? cls;

  bool get isOpen => status == 'approved' && (accessUntil == null || accessUntil!.isAfter(DateTime.now()));

  factory Enrollment.fromJson(Map<String, dynamic> j) => Enrollment(
        id: '${j['id']}',
        classId: '${j['class_id']}',
        month: _str(j['month']) ?? '',
        status: _str(j['status']) ?? 'pending',
        accessUntil: _date(j['access_until']),
        cls: _map(j['classes']) == null ? null : ClassRow.fromJson(_map(j['classes'])!),
      );
}

class Lesson {
  Lesson({
    required this.id,
    required this.classId,
    required this.month,
    required this.title,
    this.weekNumber = 1,
    this.description,
    this.youtubeUrl,
    this.tutePdfUrl,
    this.liveStart,
    this.durationMinutes,
    this.isCancelled = false,
    this.sortOrder = 0,
    this.classTitle,
    this.classDuration,
  });

  final String id;
  final String classId;
  final String month;
  final String title;
  final int weekNumber;
  final String? description;
  final String? youtubeUrl;
  final String? tutePdfUrl;
  final DateTime? liveStart;
  final int? durationMinutes;
  final bool isCancelled;
  final int sortOrder;
  final String? classTitle;
  final int? classDuration;

  bool get hasRecording => (youtubeUrl ?? '').trim().isNotEmpty;
  bool get hasTute => (tutePdfUrl ?? '').trim().isNotEmpty;

  factory Lesson.fromJson(Map<String, dynamic> j) {
    final cls = _map(j['classes']);
    return Lesson(
      id: '${j['id']}',
      classId: '${j['class_id']}',
      month: _str(j['month']) ?? '',
      title: _str(j['title']) ?? '',
      weekNumber: _int(j['week_number'], 1),
      description: _str(j['description']),
      youtubeUrl: _str(j['youtube_url']),
      tutePdfUrl: _str(j['tute_pdf_url']),
      liveStart: _date(j['live_start_time']),
      durationMinutes: _num(j['duration_minutes'])?.toInt(),
      isCancelled: j['is_cancelled'] == true,
      sortOrder: _int(j['sort_order']),
      classTitle: _str(cls?['title']),
      classDuration: _num(cls?['duration_minutes'])?.toInt(),
    );
  }
}

class Notice {
  Notice({required this.id, required this.title, required this.content, required this.tag, this.isPinned = false, this.createdAt});

  final String id;
  final String title;
  final String content;
  final String tag;
  final bool isPinned;
  final DateTime? createdAt;

  factory Notice.fromJson(Map<String, dynamic> j) => Notice(
        id: '${j['id']}',
        title: _str(j['title']) ?? '',
        content: _str(j['content']) ?? '',
        tag: _str(j['tag']) ?? 'General',
        isPinned: j['is_pinned'] == true,
        createdAt: _date(j['created_at']),
      );
}

class AppNotification {
  AppNotification({required this.id, required this.kind, this.title, this.body, this.readAt, this.createdAt});

  final String id;
  final String kind;
  final String? title;
  final String? body;
  final DateTime? readAt;
  final DateTime? createdAt;

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: '${j['id']}',
        kind: _str(j['kind']) ?? 'update',
        title: _str(j['title']),
        body: _str(j['body']),
        readAt: _date(j['read_at']),
        createdAt: _date(j['created_at']),
      );
}

class Exam {
  Exam({
    required this.id,
    required this.title,
    this.classTitle,
    this.description,
    this.examType = 'mcq',
    this.durationMinutes = 0,
    this.totalQuestions = 0,
    this.opensAt,
    this.closesAt,
  });

  final String id;
  final String title;
  final String? classTitle;
  final String? description;
  final String examType;
  final int durationMinutes;
  final int totalQuestions;
  final DateTime? opensAt;
  final DateTime? closesAt;

  bool get isMcq => examType == 'mcq';
  bool get notOpenYet => opensAt != null && opensAt!.isAfter(DateTime.now());
  bool get isClosed => closesAt != null && closesAt!.isBefore(DateTime.now());

  factory Exam.fromJson(Map<String, dynamic> j) => Exam(
        id: '${j['id']}',
        title: _str(j['title']) ?? '',
        classTitle: _str(_map(j['classes'])?['title']),
        description: _str(j['description']),
        examType: _str(j['exam_type']) ?? 'mcq',
        durationMinutes: _int(j['duration_minutes']),
        totalQuestions: _int(j['total_questions']),
        opensAt: _date(j['opens_at']),
        closesAt: _date(j['closes_at']),
      );
}

class ExamSubmission {
  ExamSubmission({required this.examId, required this.status, this.score, this.totalMarks});

  final String examId;
  final String status;
  final double? score;
  final double? totalMarks;

  factory ExamSubmission.fromJson(Map<String, dynamic> j) => ExamSubmission(
        examId: '${j['exam_id']}',
        status: _str(j['status']) ?? 'in_progress',
        score: _num(j['score'])?.toDouble(),
        totalMarks: _num(j['total_marks'])?.toDouble(),
      );
}

class McqQuestion {
  McqQuestion({required this.id, required this.text, required this.options, this.marks = 1});

  final String id;
  final String text;
  final List<String> options;
  final int marks;

  factory McqQuestion.fromJson(Map<String, dynamic> j) => McqQuestion(
        id: '${j['id']}',
        text: _str(j['question_text']) ?? '',
        options: _list(j['options'] ?? j['options_json']).map((e) => '$e').toList(),
        marks: _int(j['marks'], 1),
      );
}

/// What `start_exam(p_exam)` returns.
class ExamStart {
  ExamStart({required this.status, required this.deadline, required this.serverNow, required this.questions, required this.answers});

  final String status;
  final DateTime deadline;
  final DateTime serverNow;
  final List<McqQuestion> questions;
  final Map<String, int> answers;

  factory ExamStart.fromJson(Map<String, dynamic> j) => ExamStart(
        status: _str(j['status']) ?? 'in_progress',
        deadline: _date(j['deadline']) ?? DateTime.now(),
        serverNow: _date(j['server_now']) ?? DateTime.now(),
        questions: _list(j['questions']).map((e) => McqQuestion.fromJson((e as Map).cast())).toList(),
        answers: (_map(j['answers']) ?? {}).map((k, v) => MapEntry(k, _int(v))),
      );
}

class ReviewQuestion {
  ReviewQuestion({required this.id, required this.text, required this.options, this.correct, this.yours, this.explanation, this.isCorrect});

  final String id;
  final String text;
  final List<String> options;
  final int? correct;
  final int? yours;
  final String? explanation;
  final bool? isCorrect;

  bool get right => isCorrect ?? (yours != null && yours == correct);

  factory ReviewQuestion.fromJson(Map<String, dynamic> j) => ReviewQuestion(
        id: '${j['id']}',
        text: _str(j['question_text']) ?? '',
        options: _list(j['options']).map((e) => '$e').toList(),
        correct: _num(j['correct_answer'])?.toInt(),
        yours: _num(j['your_answer'])?.toInt(),
        explanation: _str(j['explanation']),
        isCorrect: j['is_correct'] is bool ? j['is_correct'] as bool : null,
      );
}

/// What `get_exam_review(p_exam)` returns.
class ExamReview {
  ExamReview({required this.score, required this.total, this.submittedAt, this.isLate = false, this.answersOpen = true, this.answersFrom, required this.questions});

  final double score;
  final double total;
  final DateTime? submittedAt;
  final bool isLate;
  final bool answersOpen;
  final DateTime? answersFrom;
  final List<ReviewQuestion> questions;

  int get percent => total <= 0 ? 0 : (score / total * 100).round();

  factory ExamReview.fromJson(Map<String, dynamic> j) => ExamReview(
        score: _double(j['score']),
        total: _double(j['total']),
        submittedAt: _date(j['submitted_at']),
        isLate: j['is_late'] == true,
        answersOpen: j['answers_open'] != false,
        answersFrom: _date(j['answers_from']),
        questions: _list(j['questions']).map((e) => ReviewQuestion.fromJson((e as Map).cast())).toList(),
      );
}

class LeaderRow {
  LeaderRow({required this.rank, required this.name, this.town, required this.score, required this.total, this.isMe = false});

  final int rank;
  final String name;
  final String? town;
  final double score;
  final double total;
  final bool isMe;

  factory LeaderRow.fromJson(Map<String, dynamic> j) => LeaderRow(
        rank: _int(j['rank']),
        name: _str(j['full_name']) ?? '',
        town: _str(j['town']),
        score: _double(j['score'] ?? j['points'] ?? j['marks']),
        total: _double(j['total_marks']),
        isMe: j['is_me'] == true,
      );
}

class Paper {
  Paper({
    required this.id,
    required this.title,
    required this.paperType,
    this.paperDate,
    this.totalMarks = 0,
    this.alYear,
    this.paperPath,
    this.answersPath,
    this.onlineEnabled = false,
    this.unlockAt,
    this.myMarks,
    this.myRemark,
  });

  final String id;
  final String title;
  final String paperType;
  final DateTime? paperDate;
  final double totalMarks;
  final int? alYear;
  final String? paperPath;
  final String? answersPath;
  final bool onlineEnabled;
  final DateTime? unlockAt;
  double? myMarks;
  String? myRemark;

  int? get percent => myMarks == null || totalMarks <= 0 ? null : (myMarks! / totalMarks * 100).round();

  /// Same rules as the website: an online paper's file opens only once its online window starts,
  /// and its answers only after the student has marks for it.
  bool get paperLocked => onlineEnabled && unlockAt != null && DateTime.now().isBefore(unlockAt!);
  bool get answersVisible => !onlineEnabled || myMarks != null;

  factory Paper.fromJson(Map<String, dynamic> j) => Paper(
        id: '${j['id']}',
        title: _str(j['title']) ?? '',
        paperType: _str(j['paper_type']) ?? '',
        paperDate: _date(j['paper_date']),
        totalMarks: _double(j['total_marks']),
        alYear: _num(j['al_year'])?.toInt(),
        paperPath: _str(j['paper_path']),
        answersPath: _str(j['answers_path']),
        onlineEnabled: j['online_enabled'] == true,
        unlockAt: _date(j['online_opens_at']) ?? _date(j['physical_ends_at']),
      );
}

class PaperStats {
  PaperStats({this.papers = 0, this.avgPct = 0, this.bestPct = 0, this.streak = 0, this.lastRank, this.lastEntrants});

  final int papers;
  final double avgPct;
  final double bestPct;
  final int streak;
  final int? lastRank;
  final int? lastEntrants;

  factory PaperStats.fromJson(Map<String, dynamic> j) {
    final last = _map(j['last']);
    final streaks = _map(j['streaks']);
    final attend = _map(streaks?['attend']);
    return PaperStats(
      papers: _int(j['papers']),
      avgPct: _double(j['avg_pct']),
      bestPct: _double(j['best_pct']),
      streak: _int(attend?['current'] ?? j['streak']),
      lastRank: _num(last?['rank_island'])?.toInt(),
      lastEntrants: _num(last?['entrants_island'])?.toInt(),
    );
  }
}
