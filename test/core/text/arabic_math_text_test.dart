import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/core/text/arabic_math_text.dart';

void main() {
  group('stabilizeMathRuns', () {
    test('does not alter plain Arabic text', () {
      const input = 'هذا نص عربي بدون صياغة رياضية.';
      expect(stabilizeMathRuns(input), input);
    });

    test('isolates latin fraction/equation runs for RTL safety', () {
      const input = 'احسب 3/4 + 1/2 ثم قارن مع 2:3';
      final output = stabilizeMathRuns(input);
      expect(output, contains('\u2066'));
      expect(output, contains('\u2069'));
      expect(output, contains('3/4 + 1/2'));
      expect(output, contains('2:3'));
    });

    test('isolates Arabic-Indic fraction runs with operators', () {
      const input = 'ناتج ٣⁄٤ + ١⁄٢ يساوي كم؟';
      final output = stabilizeMathRuns(input);
      expect(output, contains('\u2066٣⁄٤ + ١⁄٢\u2069'));
    });

    test('isolates radical expressions with implicit multiplication', () {
      const input = 'النتيجة ٢√٥ أو ١٦√٣ + ١٦ ط';
      final output = stabilizeMathRuns(input);
      expect(output, contains('\u2066٢√٥\u2069'));
      expect(output, contains('\u2066١٦√٣ + ١٦ ط\u2069'));
    });

    test('isolates radical expressions with parentheses and exponents', () {
      const input = 'تحقق من √(٣ أس ٢ + ٤ أس ٢) = ٥';
      final output = stabilizeMathRuns(input);
      expect(output, contains('\u2066√(٣ أس ٢ + ٤ أس ٢) = ٥\u2069'));
    });

    test('does not wrap an already isolated math run again', () {
      const input = 'القيمة \u2066٢√٥\u2069 ثابتة';
      expect(stabilizeMathRuns(input), input);
    });
  });
}
