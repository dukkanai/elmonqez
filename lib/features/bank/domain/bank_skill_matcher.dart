import 'bank_exam_models.dart';

class BankSkillMatcher {
  static final Map<String, Set<String>> _aliasesBySkill = <String, Set<String>>{
    for (final skill in kBankSkills)
      skill.key: skill.aliases
          .map(normalizeToken)
          .where((token) => token.isNotEmpty)
          .toSet(),
  };

  static final Set<String> _allAliasTokens = _aliasesBySkill.values
      .expand((aliases) => aliases)
      .toSet();

  static List<String> extractSkillKeys({
    required Iterable<String> tags,
    String? rawType,
  }) {
    final normalizedTokens = <String>{};
    for (final tag in tags) {
      for (final part in expandToken(tag)) {
        final token = normalizeToken(part);
        if (token.isNotEmpty) normalizedTokens.add(token);
      }
    }
    final type = rawType?.trim() ?? '';
    if (type.isNotEmpty) {
      for (final part in expandToken(type)) {
        final token = normalizeToken(part);
        if (token.isNotEmpty) normalizedTokens.add(token);
      }
    }

    final out = <String>{};
    for (final entry in _aliasesBySkill.entries) {
      final matches = normalizedTokens.any(entry.value.contains);
      if (matches) out.add(entry.key);
    }
    return out.toList(growable: false)..sort();
  }

  static bool hasKnownSkillAlias(String rawTag) {
    for (final part in expandToken(rawTag)) {
      final token = normalizeToken(part);
      if (_allAliasTokens.contains(token)) return true;
    }
    return false;
  }

  static List<String> expandToken(String token) {
    final raw = token.trim();
    if (raw.isEmpty) return const <String>[];
    final normalized = raw
        .replaceAll('_', ' ')
        .replaceAll('-', ' ')
        .replaceAll('/', ' ')
        .replaceAll(',', ' ')
        .replaceAll('،', ' ');
    return normalized
        .split(RegExp(r'\s+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList(growable: false);
  }

  static String normalizeToken(String token) {
    var value = token.trim().toLowerCase();
    if (value.isEmpty) return '';
    if (RegExp(r'^[\u0600-\u06FF]+$').hasMatch(value)) {
      value = value.replaceFirst(RegExp(r'^و'), '');
      value = value.replaceFirst(RegExp(r'^ال'), '');
      if (value.startsWith('إ')) {
        value = 'ا${value.substring(1)}';
      }
    }
    return value;
  }
}
