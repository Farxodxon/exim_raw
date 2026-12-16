/// Xom ashyo nomi bo'yicha katalogdan mos variantlarni tanlaydi.
///
/// Nom kichik harflarga keltiriladi, harf va raqam bo'lmagan belgilar
/// bo'shliqqa almashtiriladi, 3 belgidan qisqa tokenlar tashlab yuboriladi.
/// Reyting tokenlar kesishuvi soni bo'yicha hisoblanadi. Kirill va lotin
/// harflari bir xil qoida bilan ishlanadi.
List<Map<String, dynamic>> suggestRawMaterials(
  String name,
  List<Map<String, dynamic>> catalog, {
  int limit = 5,
}) {
  if (limit <= 0) return const [];

  final queryTokens = _tokens(name);
  if (queryTokens.isEmpty) return const [];

  final scored = <_ScoredSuggestion>[];
  for (final item in catalog) {
    final itemTokens = _tokens(_text(item['name']));
    final score = queryTokens.intersection(itemTokens).length;
    if (score > 0) {
      scored.add(_ScoredSuggestion(item, score));
    }
  }

  scored.sort((a, b) {
    final byScore = b.score.compareTo(a.score);
    if (byScore != 0) return byScore;
    final byName = a.name.compareTo(b.name);
    if (byName != 0) return byName;
    return a.id.compareTo(b.id);
  });

  return scored.take(limit).map((entry) => entry.item).toList();
}

class _ScoredSuggestion {
  final Map<String, dynamic> item;
  final int score;
  final String name;
  final int id;

  _ScoredSuggestion(this.item, this.score)
      : name = _text(item['name']).toLowerCase(),
        id = _asInt(item['id']) ?? 0;
}

Set<String> _tokens(String value) {
  final normalized = value
      .toLowerCase()
      .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
      .trim();
  if (normalized.isEmpty) return const {};
  return normalized
      .split(RegExp(r'\s+'))
      .where((token) => token.length >= 3)
      .toSet();
}

String _text(dynamic value) => value == null ? '' : value.toString();

int? _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}
