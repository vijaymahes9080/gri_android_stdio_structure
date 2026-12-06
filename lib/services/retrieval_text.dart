/// Deterministic text-retrieval helpers shared by the offline answer engines.
///
/// The assistant must never answer a question because a keyword happened to be
/// a substring of an unrelated word ("coffee" contains "fee", "message" is
/// built from "mess", "prevent" contains "event", "Frank" contains "rank").
/// Every keyword match therefore goes through token-boundary + stemming
/// comparison instead of [String.contains].
class RetrievalText {
  RetrievalText._();

  /// Common English function words that carry no retrieval signal.
  static const Set<String> stopWords = {
    'the', 'a', 'an', 'is', 'are', 'was', 'were', 'of', 'in', 'on', 'at', 'to',
    'for', 'and', 'or', 'how', 'what', 'when', 'where', 'who', 'whom', 'whose',
    'do', 'does', 'did', 'can', 'could', 'would', 'should', 'i', 'my', 'me',
    'we', 'our', 'you', 'your', 'it', 'its', 'this', 'that', 'these', 'those',
    'with', 'about', 'be', 'been', 'being', 'there', 'please', 'tell', 'want',
    'need', 'know', 'any', 'have', 'has', 'had', 'from', 'give', 'some', 'show',
    'find', 'get', 'got', 'help', 'explain', 'details', 'more', 'also', 'than',
    'then', 'into', 'onto', 'over', 'under', 'between', 'during', 'before',
    'after', 'up', 'down', 'out', 'off', 'per', 'via', 'using', 'use', 'used',
    'available', 'provided', 'provide', 'visit', 'page', 'official', 'institute',
    'university', 'gri', 'gandhigram', 'rural', 'tamil', 'nadu',
  };

  static final RegExp _tokenPattern =
      RegExp(r'[a-zA-Z0-9\u0B80-\u0BFF]+');

  /// Dotted abbreviations such as "M.C.A.", "B.Sc" and "M.Tech".
  static final RegExp _dottedAbbreviation =
      RegExp(r'\b(?:[A-Za-z]\.)+[A-Za-z]*\.?');

  /// Lowercases and normalises punctuation/apostrophes so that "Dr. Frank's"
  /// and "dr franks" tokenise identically, and collapses dotted abbreviations
  /// ("M.C.A." → "mca") so a programme can be found by its common acronym.
  static String normalize(String input) {
    var value = input
        .toLowerCase()
        .replaceAll(RegExp(r"[\u2018\u2019']"), '');
    value = value.replaceAllMapped(
      _dottedAbbreviation,
      (match) => match.group(0)!.replaceAll('.', ''),
    );
    return value.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Unicode-aware tokens (English + Tamil). Never drops Tamil text.
  static List<String> tokens(String input) {
    return _tokenPattern
        .allMatches(normalize(input))
        .map((m) => m.group(0)!)
        .where((t) => t.isNotEmpty)
        .toList();
  }

  /// Lightweight, language-agnostic suffix stemmer.
  ///
  /// It only folds common English inflections, which is enough to make
  /// `hostels → hostel`, `fees → fee` and `classes → class` while leaving
  /// unrelated words (`coffee`, `message`, `frank`, `prevent`) untouched.
  static String stem(String word) {
    final w = word.toLowerCase();
    if (w.length <= 3) return w;
    if (w.endsWith('ies') && w.length > 4) {
      return '${w.substring(0, w.length - 3)}y';
    }
    if (w.endsWith('sses')) return w.substring(0, w.length - 2);
    if (w.endsWith('es') && w.length > 4) return w.substring(0, w.length - 2);
    if (w.endsWith('s') &&
        !w.endsWith('ss') &&
        !w.endsWith('us') &&
        !w.endsWith('is')) {
      return w.substring(0, w.length - 1);
    }
    if (w.endsWith('ing') && w.length > 5) {
      return w.substring(0, w.length - 3);
    }
    if (w.endsWith('ed') && w.length > 4) {
      return w.substring(0, w.length - 2);
    }
    return w;
  }

  static List<String> _stems(String input) =>
      tokens(input).map(stem).toList();

  /// True when [query] contains [term] as a whole token or multi-word phrase
  /// (plural-insensitive). Substrings inside unrelated words never match.
  static bool containsTerm(String query, String term) {
    final termTokens = _stems(term);
    if (termTokens.isEmpty) return false;
    final queryTokens = _stems(query);
    if (termTokens.length == 1) {
      return queryTokens.contains(termTokens.first);
    }
    for (var i = 0; i + termTokens.length <= queryTokens.length; i++) {
      var matched = true;
      for (var j = 0; j < termTokens.length; j++) {
        if (queryTokens[i + j] != termTokens[j]) {
          matched = false;
          break;
        }
      }
      if (matched) return true;
    }
    return false;
  }

  static bool containsAny(String query, Iterable<String> terms) =>
      terms.any((term) => containsTerm(query, term));

  /// Content tokens with stop words, single characters and purely numeric
  /// fragments removed.
  static List<String> contentTokens(String input) {
    return tokens(input)
        .where((t) => t.length >= 2)
        .where((t) => !stopWords.contains(t))
        .where((t) => !RegExp(r'^\d+$').hasMatch(t))
        .toList();
  }

  static List<String> contentStems(String input) =>
      contentTokens(input).map(stem).toSet().toList();

  /// True when the query is explicitly asking for a notice/circular rather
  /// than merely matching a word that happens to appear in one.
  static bool isNoticeIntent(String input) {
    return containsAny(input, const [
      'notice', 'notices', 'circular', 'circulars', 'announcement',
      'announcements', 'latest', 'recent', 'news', 'update', 'updates',
      'அறிவிப்பு', 'சுற்றறிக்கை', 'புதிய',
    ]);
  }
}
