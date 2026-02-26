import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_app/features/bank/domain/bank_skill_matcher.dart';

void main() {
  group('BankSkillMatcher', () {
    test('matches known aliases in english and arabic forms', () {
      expect(BankSkillMatcher.hasKnownSkillAlias('arithmetic'), isTrue);
      expect(BankSkillMatcher.hasKnownSkillAlias('geometry'), isTrue);
      expect(BankSkillMatcher.hasKnownSkillAlias('احتمالات'), isTrue);
      expect(BankSkillMatcher.hasKnownSkillAlias('الجبر'), isTrue);
      expect(BankSkillMatcher.hasKnownSkillAlias('legacy_skill'), isFalse);
    });

    test('normalizes arabic prefixes and hamza variations', () {
      final tokens = BankSkillMatcher.expandToken('الإحصاء');
      expect(tokens, isNotEmpty);
      final normalized = tokens.map(BankSkillMatcher.normalizeToken).toList();
      expect(normalized, contains('احصاء'));
    });

    test('extracts unique sorted skill keys from tags and raw type', () {
      final keys = BankSkillMatcher.extractSkillKeys(
        tags: const ['arithmetic', 'هندسة', 'legacy'],
        rawType: 'equations',
      );
      expect(keys, equals(const ['algebra', 'arith', 'geometry']));
    });

    test('supports split tokens with separators', () {
      final keys = BankSkillMatcher.extractSkillKeys(
        tags: const ['stats/probability', 'geo'],
        rawType: null,
      );
      expect(keys, equals(const ['geometry', 'stats_prob']));
    });
  });
}
