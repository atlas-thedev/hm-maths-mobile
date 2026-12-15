import 'package:flutter/widgets.dart';

import 'app_state.dart';

/// Dates and months in the app's language (Sinhala month names come from strings.dart).
class Fmt {
  Fmt(this.context);
  final BuildContext context;

  List<String> get _months => context.t('months').split(',');

  /// "2026-12" → "December 2026".
  String month(String ym) {
    final parts = ym.split('-');
    if (parts.length != 2) return ym;
    final m = int.tryParse(parts[1]) ?? 1;
    return '${_months[(m - 1).clamp(0, 11)]} ${parts[0]}';
  }

  String day(DateTime d) => '${_months[d.month - 1]} ${d.day}';

  String time(DateTime d) {
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final mm = d.minute.toString().padLeft(2, '0');
    return '$h:$mm ${d.hour < 12 ? 'AM' : 'PM'}';
  }

  String dateTime(DateTime d) => '${day(d)} · ${time(d)}';

  static String currentMonth() {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}';
  }

  static String marks(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
}
