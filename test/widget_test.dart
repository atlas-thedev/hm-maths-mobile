import 'package:flutter_test/flutter_test.dart';
import 'package:hm_maths/core/strings.dart';

void main() {
  test('Sinhala and English have the same keys and placeholders', () {
    final si = kStrings['si']!;
    final en = kStrings['en']!;
    expect(si.keys.toSet(), en.keys.toSet());
    final ph = RegExp(r'\{(\w+)\}');
    for (final k in si.keys) {
      final a = ph.allMatches(si[k]!).map((m) => m[1]).toSet();
      final b = ph.allMatches(en[k]!).map((m) => m[1]).toSet();
      expect(a, b, reason: 'placeholders differ for "$k"');
    }
  });
}
