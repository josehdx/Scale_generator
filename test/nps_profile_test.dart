import 'package:flutter_test/flutter_test.dart';
import 'package:tab_generator/utils/nps_profile.dart';

// NOTE: replace `tab_generator` with the `name:` from your pubspec.yaml.

void main() {
  group('NpsProfile order and parsing', () {
    test('first value = string 1 (high e), last value = string 6 (low E)', () {
      final NpsProfile p = NpsProfile.parse('3,3,4,3,4,3');
      expect(p.isValid, isTrue);
      expect(p.counts, [3, 3, 4, 3, 4, 3]);
      expect(p.forString(1), 3); // e
      expect(p.forString(3), 4); // G
      expect(p.forString(5), 4); // A
      expect(p.forString(6), 3); // E
      expect(p.total, 20);
      expect(p.canonical, '3,3,4,3,4,3');
      expect(p.summary, 'e 3 | B 3 | G 4 | D 3 | A 4 | E 3');
    });

    test('string names follow the same order as the numbers', () {
      expect(NpsProfile.stringNames, ['e', 'B', 'G', 'D', 'A', 'E']);
    });

    test('spaces, semicolons and a trailing comma are accepted', () {
      for (final String text in ['3, 4, 3, 4, 3, 3', '3 4 3 4 3 3', '3;4;3;4;3;3', '3,4,3,4,3,3,', ' 3,4,3,4,3,3 ']) {
        final NpsProfile p = NpsProfile.parse(text);
        expect(p.isValid, isTrue, reason: text);
        expect(p.counts, [3, 4, 3, 4, 3, 3], reason: text);
      }
    });

    test('invalid texts are reported and never silently reshaped', () {
      const List<String> bad = [
        '', '   ', '3,3,4,3,4', '3,3,4,3,4,3,3', '3,3,4,3,4,x', '3,3,4,3,4,12',
        '-1,3,3,3,3,3', '0,0,0,0,0,0', '3.5,3,3,3,3,3',
      ];
      for (final String text in bad) {
        final NpsProfile p = NpsProfile.parse(text);
        expect(p.isValid, isFalse, reason: 'should be invalid: "$text"');
        expect(p.error, isNotNull, reason: text);
        expect(p.counts, NpsProfile.defaultCounts, reason: text);
      }
    });

    test('error messages say what is wrong', () {
      expect(NpsProfile.parse('3,3,4,3,4,x').error, contains('"x"'));
      expect(NpsProfile.parse('3,3,4,3,4').error, contains('found 5'));
      expect(NpsProfile.parse('3,3,4,3,4,12').error, contains('12'));
    });

    test('0 on a string is allowed when another string has notes', () {
      final NpsProfile p = NpsProfile.parse('0,3,3,3,3,3');
      expect(p.isValid, isTrue);
      expect(p.forString(1), 0);
    });
  });
}
