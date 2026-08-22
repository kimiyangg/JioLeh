import 'package:flutter_test/flutter_test.dart';

import 'package:jio_leh/util/content_filter.dart';

void main() {
  group('ContentFilter allows ordinary text', () {
    test('an everyday review passes', () {
      expect(
        ContentFilter.check(
          'Great laksa, the queue moves fast. Damn shiok!',
        ).isAllowed,
        isTrue,
      );
    });

    test('empty and whitespace-only text passes', () {
      expect(ContentFilter.check('').isAllowed, isTrue);
      expect(ContentFilter.check('   \n ').isAllowed, isTrue);
    });

    test('a blocked term inside a longer innocent word passes', () {
      // "assessment" and "Scunthorpe" are the classic false positives a naive
      // substring filter trips on.
      expect(
        ContentFilter.check('Fair assessment of the menu').isAllowed,
        isTrue,
      );
      expect(
        ContentFilter.check('Best chicken rice in Scunthorpe').isAllowed,
        isTrue,
      );
    });

    test('a short word that squashes to a blocked term passes', () {
      // "con" squashes to the same letters as a slur in the list, but it is
      // too short to be an evasion of it.
      expect(ContentFilter.check('Pros and cons of the con').isAllowed, isTrue);
    });
  });

  group('ContentFilter blocks objectionable text', () {
    test('a plain profanity is blocked', () {
      expect(ContentFilter.check('this place is shit').isAllowed, isFalse);
    });

    test('punctuation between letters does not get past it', () {
      expect(ContentFilter.check('f.u.c.k this place').isAllowed, isFalse);
    });

    test('digits standing in for letters do not get past it', () {
      expect(ContentFilter.check('sh1t food').isAllowed, isFalse);
    });

    test('repeated letters do not get past it', () {
      expect(ContentFilter.check('fuuuuck this').isAllowed, isFalse);
    });

    test('a slur spaced out letter by letter is blocked', () {
      expect(ContentFilter.check('n i g g e r').isAllowed, isFalse);
    });

    test('the matched term is reported for logging', () {
      expect(ContentFilter.check('what a bitch').matchedTerm, 'bitch');
    });
  });

  test('the rejection message names the field', () {
    expect(ContentCheck.messageFor('review'), contains('review'));
  });
}
