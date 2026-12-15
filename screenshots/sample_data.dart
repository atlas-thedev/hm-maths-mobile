// Made-up sample data for the screenshot run. Not real students or marks.
import 'dart:convert';

import 'package:http/http.dart' as http;

final _now = DateTime.now().toUtc();
String _iso(Duration d) => _now.add(d).toIso8601String();
String get thisMonth => '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}';
String get lastMonth {
  final d = DateTime(DateTime.now().year, DateTime.now().month - 1);
  return '${d.year}-${d.month.toString().padLeft(2, '0')}';
}

String _b64(Object o) => base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
final sampleToken = '${_b64({'alg': 'HS256'})}.${_b64({'sub': 'u1', 'role': 'student'})}.sig';

const sampleProfile = {
  'id': 'u1',
  'full_name': 'Nethmi Perera',
  'mobile': '0771234567',
  'nic': '200712345678',
  'al_year': 2027,
  'attempt': 1,
  'town': 'Gampaha',
  'school': 'Ratnavali Balika Vidyalaya',
  'district': 'Gampaha',
  'student_id': '27004512',
  'role': 'student',
};

final sampleClasses = [
  {'id': 'c1', 'title': '2027 A/L Theory', 'class_type': 'Theory', 'target_year': 2027, 'fee': 2500, 'duration_minutes': 180, 'is_active': true},
  {'id': 'c2', 'title': '2027 Revision', 'class_type': 'Revision', 'target_year': 2027, 'fee': 2000, 'duration_minutes': 150, 'is_active': true},
  {'id': 'c3', 'title': 'Paper Class', 'class_type': 'Paper', 'target_year': 2027, 'fee': 1500, 'duration_minutes': 120, 'is_active': true},
];

final _lessons = [
  {'id': 'l1', 'class_id': 'c1', 'month': thisMonth, 'title': 'Differentiation: chain rule', 'week_number': 1, 'youtube_url': 'x', 'tute_pdf_url': 'tutes/d1.pdf', 'live_start_time': _iso(const Duration(days: -6)), 'classes': {'title': '2027 A/L Theory', 'duration_minutes': 180}},
  {'id': 'l2', 'class_id': 'c1', 'month': thisMonth, 'title': 'Applications of derivatives', 'week_number': 2, 'youtube_url': 'x', 'tute_pdf_url': 'tutes/d2.pdf', 'live_start_time': _iso(const Duration(days: 1, hours: 2)), 'classes': {'title': '2027 A/L Theory', 'duration_minutes': 180}},
  {'id': 'l3', 'class_id': 'c1', 'month': thisMonth, 'title': 'Integration by parts', 'week_number': 3, 'tute_pdf_url': 'tutes/i1.pdf', 'live_start_time': _iso(const Duration(minutes: 12)), 'classes': {'title': '2027 A/L Theory', 'duration_minutes': 180}},
  {'id': 'l4', 'class_id': 'c1', 'month': lastMonth, 'title': 'Limits and continuity', 'week_number': 4, 'youtube_url': 'x', 'tute_pdf_url': 'tutes/l4.pdf', 'classes': {'title': '2027 A/L Theory', 'duration_minutes': 180}},
];

final sampleExams = [
  {'id': 'e1', 'title': 'Calculus MCQ 05', 'exam_type': 'mcq', 'duration_minutes': 40, 'total_questions': 20, 'opens_at': _iso(const Duration(hours: -2)), 'closes_at': _iso(const Duration(days: 2)), 'classes': {'title': '2027 A/L Theory'}},
  {'id': 'e2', 'title': 'Vectors MCQ 04', 'exam_type': 'mcq', 'duration_minutes': 40, 'total_questions': 20, 'opens_at': _iso(const Duration(days: -5)), 'closes_at': _iso(const Duration(days: -3)), 'classes': {'title': '2027 A/L Theory'}},
  {'id': 'e3', 'title': 'Statics structured 02', 'exam_type': 'structured', 'duration_minutes': 120, 'total_questions': 6, 'opens_at': _iso(const Duration(days: 3)), 'closes_at': _iso(const Duration(days: 4)), 'classes': {'title': 'Paper Class'}},
];

Map<String, dynamic> sampleStart() => {
      'status': 'in_progress',
      'deadline': _iso(const Duration(minutes: 27, seconds: 41)),
      'server_now': _now.toIso8601String(),
      'answers': {'q1': 2, 'q2': 0, 'q3': 3},
      'questions': [
        for (var i = 1; i <= 20; i++)
          i == 1
              ? {
                  'id': 'q1',
                  'question_text': 'If y = ln(x² + 1), what is dy/dx when x = 1?',
                  'options': ['0', '1/2', '1', '2', 'ln 2'],
                  'marks': 2,
                }
              : {'id': 'q$i', 'question_text': 'Question $i', 'options': ['A', 'B', 'C', 'D', 'E'], 'marks': 2},
      ],
    };

final _papers = [
  {'id': 'p1', 'title': 'Model Paper 12', 'paper_type': 'Model', 'paper_date': _iso(const Duration(days: -4)), 'total_marks': 100, 'al_year': 2027, 'paper_path': 'p/12.pdf', 'answers_path': 'p/12a.pdf'},
  {'id': 'p2', 'title': 'Model Paper 11', 'paper_type': 'Model', 'paper_date': _iso(const Duration(days: -11)), 'total_marks': 100, 'al_year': 2027, 'paper_path': 'p/11.pdf', 'answers_path': 'p/11a.pdf'},
  {'id': 'p3', 'title': 'Pure Maths Unit Test 3', 'paper_type': 'Unit test', 'paper_date': _iso(const Duration(days: -18)), 'total_marks': 50, 'al_year': 2027, 'paper_path': 'p/u3.pdf'},
];

const _leaders = [
  ['Kavindu Silva', 'Kurunegala', 40],
  ['Sachini Fernando', 'Colombo', 38],
  ['Ravindu Jayasinghe', 'Kandy', 38],
  ['Nethmi Perera', 'Gampaha', 34],
  ['Dinuka Bandara', 'Kegalle', 32],
  ['Hiruni Wickramasinghe', 'Matara', 30],
  ['Pasindu Rathnayake', 'Galle', 28],
];

Object? route(http.BaseRequest req) {
  final path = req.url.path;
  if (path.startsWith('/api/rest/rpc/')) {
    switch (path.substring('/api/rest/rpc/'.length)) {
      case 'unread_notification_count':
        return 3;
      case 'get_leaderboard':
        return [
          for (var i = 0; i < _leaders.length; i++)
            {'rank': i == 2 ? 2 : (i < 2 ? i + 1 : i + 1), 'full_name': _leaders[i][0], 'town': _leaders[i][1], 'score': _leaders[i][2], 'total_marks': 40, 'is_me': i == 3},
        ];
      case 'get_my_paper_stats':
        return {'papers': 11, 'avg_pct': 71.4, 'best_pct': 86, 'streaks': {'attend': {'current': 6}}, 'last': {'rank_island': 142, 'entrants_island': 2380}};
      default:
        return null;
    }
  }
  final table = path.replaceFirst('/api/rest/', '');
  switch (table) {
    case 'profiles':
      return [sampleProfile];
    case 'enrollments':
      return [
        for (final c in sampleClasses) {'id': 'en-${c['id']}', 'class_id': c['id'], 'month': thisMonth, 'status': 'approved', 'classes': c},
        {'id': 'en-old', 'class_id': 'c1', 'month': lastMonth, 'status': 'approved', 'classes': sampleClasses[0]},
      ];
    case 'classes':
      return [
        {'id': 'c4', 'title': 'Free Seminar: Exam strategy', 'class_type': 'Seminar', 'is_free': true, 'is_active': true, 'free_batch_years': [2027], 'duration_minutes': 90},
      ];
    case 'lessons':
      if (req.url.queryParameters.containsKey('live_start_time')) {
        return [..._lessons.where((l) => l['live_start_time'] != null)]
          ..sort((a, b) => '${a['live_start_time']}'.compareTo('${b['live_start_time']}'));
      }
      return _lessons;
    case 'lesson_live_links':
      return [{'lesson_id': 'l3', 'live_url': 'https://zoom.us/j/1'}];
    case 'notices':
      return [
        {'id': 'n1', 'title': 'Model Paper 13 this Sunday', 'content': 'Paper starts at 8.30 AM at all centres. Online paper opens at 2 PM for students outside the centres.', 'tag': 'Exam', 'is_pinned': true, 'created_at': _iso(const Duration(hours: -5))},
        {'id': 'n2', 'title': 'Class fee for next month', 'content': 'You can pay the fee for next month from the 25th.', 'tag': 'Payment', 'created_at': _iso(const Duration(days: -1))},
        {'id': 'n3', 'title': 'New tute: Integration', 'content': 'The integration tute is now in your class page.', 'tag': 'General', 'created_at': _iso(const Duration(days: -3))},
      ];
    case 'notifications':
      return [
        {'id': 'a1', 'kind': 'marks', 'title': 'Marks released', 'body': 'Your marks for Model Paper 12 are out.', 'created_at': _iso(const Duration(minutes: -40))},
        {'id': 'a2', 'kind': 'payment', 'title': 'Payment approved', 'body': 'Your payment for this month was approved.', 'created_at': _iso(const Duration(hours: -6))},
        {'id': 'a3', 'kind': 'lesson', 'title': 'New recording', 'body': 'Differentiation: chain rule is ready to watch.', 'created_at': _iso(const Duration(days: -1))},
        {'id': 'a4', 'kind': 'update', 'title': 'Exam opens tomorrow', 'body': 'Calculus MCQ 05 opens tomorrow at 6 PM.', 'read_at': _iso(const Duration(days: -1)), 'created_at': _iso(const Duration(days: -2))},
      ];
    case 'exams':
      return sampleExams;
    case 'exam_submissions':
      return [{'exam_id': 'e2', 'status': 'graded', 'score': 34, 'total_marks': 40}];
    case 'papers':
      return _papers;
    case 'paper_marks':
      return [
        {'paper_id': 'p1', 'marks': 78, 'remark': 'Good work on vectors'},
        {'paper_id': 'p2', 'marks': 64},
        {'paper_id': 'p3', 'marks': 41},
      ];
    case 'combo_items':
      return [];
  }
  return [];
}
