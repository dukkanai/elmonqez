import 'package:flutter/widgets.dart';

const String _lri = '\u2066';
const String _pdi = '\u2069';

final RegExp _digitPattern = RegExp(r'[0-9٠-٩]');
final RegExp _mathSignalPattern = RegExp(r'[√∛+\-−*/×÷=<>≤≥^%:\/⁄^٫.]');
final RegExp _implicitRadicalPattern = RegExp(
  r'([0-9A-Za-z٠-٩طسص]\s*[√∛])|([√∛]\s*[[({0-9A-Za-z٠-٩طسص])',
);
final RegExp _mathCandidatePattern = RegExp(
  r'[0-9A-Za-z٠-٩طسص+\-−*/×÷=<>≤≥^%:(){}\[\]\/⁄√∛٫.\s]',
);

String stabilizeMathRuns(String text) {
  if (text.isEmpty) return text;

  final buffer = StringBuffer();
  var index = 0;

  while (index < text.length) {
    final char = text[index];
    if (_isWhitespace(char) || !_isMathCandidateChar(text, index)) {
      buffer.write(char);
      index++;
      continue;
    }

    var end = index + 1;
    while (end < text.length && _isMathCandidateChar(text, end)) {
      end++;
    }

    final segment = text.substring(index, end);
    final trailingWhitespaceLength =
        segment.length - segment.trimRight().length;
    final core = segment.trimRight();
    final trailingWhitespace = trailingWhitespaceLength == 0
        ? ''
        : segment.substring(segment.length - trailingWhitespaceLength);

    final alreadyIsolated =
        index > 0 &&
        text[index - 1] == _lri &&
        end < text.length &&
        text[end] == _pdi;

    if (alreadyIsolated) {
      buffer.write(segment);
    } else if (_isMathRun(core)) {
      buffer.write('$_lri$core$_pdi$trailingWhitespace');
    } else {
      buffer.write(segment);
    }
    index = end;
  }

  return buffer.toString();
}

bool _isMathCandidateChar(String text, int index) {
  final char = text[index];
  if (char == 'أ') {
    return index + 1 < text.length && text[index + 1] == 'س';
  }
  return _mathCandidatePattern.hasMatch(char);
}

bool _isWhitespace(String char) {
  return char.trim().isEmpty;
}

bool _isMathRun(String text) {
  if (text.isEmpty) return false;
  if (text.contains(_lri) || text.contains(_pdi)) return false;

  final hasDigit = _digitPattern.hasMatch(text);
  final hasSignal = _mathSignalPattern.hasMatch(text);
  final hasExponentWord = text.contains('أس');
  final hasImplicitRadical = _implicitRadicalPattern.hasMatch(text);

  if (hasImplicitRadical) return true;
  if (hasExponentWord && hasDigit) return true;
  if (!hasSignal) return false;

  return hasDigit || text.contains('ط') || text.contains('س') || text.contains('ص');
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
