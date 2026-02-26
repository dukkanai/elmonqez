import 'package:flutter/widgets.dart';

const String _lri = '\u2066';
const String _pdi = '\u2069';

final RegExp _mathRunPattern = RegExp(
  r'([0-9A-Za-z٠-٩]+(?:\s*[+\-*/×÷=<>≤≥^%:]\s*[0-9A-Za-z٠-٩().]+)+|[0-9A-Za-z٠-٩]+[\/⁄][0-9A-Za-z٠-٩]+)',
);

String stabilizeMathRuns(String text) {
  return text.replaceAllMapped(_mathRunPattern, (match) {
    final run = match.group(0) ?? '';
    if (run.isEmpty) return run;
    if (run.contains(_lri) || run.contains(_pdi)) return run;
    return '$_lri$run$_pdi';
  });
}

class ArabicMathText extends StatelessWidget {
  const ArabicMathText(
    this.text, {
    super.key,
    this.style,
    this.textAlign = TextAlign.start,
    this.maxLines,
    this.overflow,
  });

  final String text;
  final TextStyle? style;
  final TextAlign textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    return Text(
      stabilizeMathRuns(text),
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}
