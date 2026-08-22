/// Screens user-entered text for objectionable language before it is saved.
///
/// App Store Review Guideline 1.2 asks apps with user-generated content to
/// filter objectionable material, not only to react to reports. This is the
/// filter: a pure rule with no network, applied at the point where text enters
/// the system (reviews, place names, OpenJio captions, chat messages, profile
/// names and bios).
///
/// It is deliberately conservative — it catches slurs and explicit profanity,
/// not rudeness — because a false positive stops someone posting a legitimate
/// review. Reporting and blocking cover what the word list cannot.
class ContentFilter {
  const ContentFilter._();

  /// Whole words that are rejected. Compared against each word of the
  /// normalized text, so "assessment" is fine while "ass" is not.
  static const _blockedWords = {
    'anal',
    'anus',
    'arsehole',
    'asshole',
    'bastard',
    'bitch',
    'blowjob',
    'bollocks',
    'boner',
    'chink',
    'clit',
    'cock',
    'coon',
    'cum',
    'cunt',
    'dick',
    'dildo',
    'dyke',
    'fag',
    'faggot',
    'fuck',
    'fucked',
    'fucker',
    'fucking',
    'gook',
    'handjob',
    'jerkoff',
    'kike',
    'motherfucker',
    'nigga',
    'nigger',
    'paki',
    'pedo',
    'pedophile',
    'penis',
    'porn',
    'prick',
    'pussy',
    'rape',
    'rapist',
    'retard',
    'retarded',
    'scumbag',
    'shit',
    'slut',
    'spastic',
    'spic',
    'tranny',
    'twat',
    'vagina',
    'wank',
    'wanker',
    'whore',
  };

  /// Terms rejected wherever they appear, even glued to other characters.
  /// These have no innocent reading, so spacing tricks such as "n i g g e r"
  /// should not get past the filter.
  static const _blockedPhrases = {
    'childporn',
    'faggot',
    'kiddieporn',
    'killyourself',
    'nigger',
    'rapeyou',
  };

  /// Characters people substitute for letters to slip past a word list.
  static const _lookalikes = {
    '0': 'o',
    '1': 'i',
    '3': 'e',
    '4': 'a',
    '5': 's',
    '7': 't',
    '8': 'b',
    '@': 'a',
    '\$': 's',
    '!': 'i',
    '+': 't',
    '|': 'i',
  };

  /// Screens [text]. Empty or whitespace-only text is allowed; callers decide
  /// separately whether a field is required.
  static ContentCheck check(String text) {
    final normalized = _normalize(text);
    if (normalized.isEmpty) return const ContentCheck.allowed();

    // Squashing repeated letters catches "fuuuck" without needing a spelling of
    // it in the word list. The length guard keeps the squash from working in
    // reverse and flagging a shorter innocent word: "con" squashes to the same
    // thing as a slur in the list, but it is too short to be an evasion of it.
    for (final word in _mergeSpelledOutWords(normalized.split(' '))) {
      if (word.isEmpty) continue;
      for (final blocked in _blockedWords) {
        if (word == blocked) return ContentCheck.blocked(blocked);
        if (word.length >= blocked.length &&
            _squash(word) == _squash(blocked)) {
          return ContentCheck.blocked(blocked);
        }
      }
    }

    // Phrases are matched with the spaces taken out, so "k i l l  y o u r s e
    // l f" does not slip through. Repeated-letter evasion is already handled by
    // the word pass above; squashing here would flag innocent text that happens
    // to contain a shortened spelling.
    final glued = normalized.replaceAll(' ', '');
    for (final phrase in _blockedPhrases) {
      if (glued.contains(phrase)) return ContentCheck.blocked(phrase);
    }

    return const ContentCheck.allowed();
  }

  /// Lowercases [text], swaps look-alike characters back to letters, and turns
  /// anything that is not a letter into a space, so word matching is not
  /// defeated by punctuation such as "f.u.c.k".
  static String _normalize(String text) {
    final buffer = StringBuffer();

    for (final character in text.toLowerCase().split('')) {
      final letter = _lookalikes[character] ?? character;
      final isLetter =
          letter.codeUnitAt(0) >= 97 && letter.codeUnitAt(0) <= 122;
      buffer.write(isLetter ? letter : ' ');
    }

    return buffer.toString().trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Joins runs of single-letter words back into one word, so a term spelled
  /// out as "f u c k" or "f.u.c.k" is matched like the word it is.
  ///
  /// Only runs of two or more single letters are joined, which leaves ordinary
  /// text alone: gluing the whole sentence instead would flag innocent words
  /// that happen to span a blocked term across a boundary.
  static List<String> _mergeSpelledOutWords(List<String> words) {
    final merged = <String>[];
    final run = <String>[];

    void flushRun() {
      if (run.length >= 2) merged.add(run.join());
      run.clear();
    }

    for (final word in words) {
      if (word.length == 1) {
        run.add(word);
        continue;
      }
      flushRun();
      merged.add(word);
    }
    flushRun();

    return merged;
  }

  /// Collapses runs of the same character to a single one: "fuuuck" → "fuck".
  static String _squash(String text) {
    final buffer = StringBuffer();
    String? previous;

    for (final character in text.split('')) {
      if (character != previous) buffer.write(character);
      previous = character;
    }

    return buffer.toString();
  }
}

/// The outcome of screening one piece of text.
class ContentCheck {
  const ContentCheck.allowed() : matchedTerm = null;
  const ContentCheck.blocked(this.matchedTerm);

  /// The blocked term that was matched, or null when the text is fine. Kept for
  /// tests and logging; it is never shown to the user.
  final String? matchedTerm;

  bool get isAllowed => matchedTerm == null;

  /// What to tell the user when their text is rejected. [subject] names the
  /// field, as in "review" or "message".
  static String messageFor(String subject) =>
      'That $subject breaks our community guidelines. '
      'Please take out the offensive language and try again.';
}
