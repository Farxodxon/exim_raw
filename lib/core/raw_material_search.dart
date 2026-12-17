// Xom ashyo qidiruv yordamchisi.
//
// Nom va kodi bo'yicha qidiradi:
//   - registrga bag'riqsiz
//   - lotin va kirill nomda ishlaydi
//   - kodda bo'shliq va defis e'tiborsiz ("c007" = "C 007")
//   - o'xshash kirill/lotin harflar bir xil hisoblash
List<Map<String, dynamic>> searchRawMaterials({
  required String query,
  required List<Map<String, dynamic>> catalog,
}) {
  final normQuery = _prepareForMatch(query);
  if (normQuery.isEmpty) return const [];

  return catalog.where((item) {
    final normName = _prepareForMatch(item['name']?.toString() ?? '');
    final normCode = _prepareForMatch(item['code']?.toString() ?? '');
    return normName.contains(normQuery) || normCode.contains(normQuery);
  }).toList();
}

String _prepareForMatch(String text) {
  return _normalizeText(text).replaceAll(RegExp(r'[\s\-]+'), '');
}

/// Xom ashyo nom va kodini "Nom (kod)" shaklida qaytaradi.
/// Kod bo'sh bo'lsa faqat nomni qaytaradi.
String formatMaterialNameCode(String? name, String? code) {
  final n = (name ?? '').toString().trim();
  final c = (code ?? '').toString().trim();
  if (c.isEmpty) return n;
  return '$n ($c)';
}

int _toLatinLike(int codeUnit) {
  switch (codeUnit) {
    case 0x0410: return 0x0041; // \u0410 -> A
    case 0x0430: return 0x0061; // \u0430 -> a
    case 0x0421: return 0x0043; // \u0421 -> C
    case 0x0441: return 0x0063; // \u0441 -> c
    case 0x0415: return 0x0045; // \u0415 -> E
    case 0x0435: return 0x0065; // \u0435 -> e
    case 0x041a: return 0x004b; // \u041a -> K
    case 0x043a: return 0x006b; // \u043a -> k
    case 0x041c: return 0x004d; // \u041c -> M
    case 0x043c: return 0x006d; // \u043c -> m
    case 0x041d: return 0x0048; // \u041d -> H
    case 0x043d: return 0x0068; // \u043d -> h
    case 0x041e: return 0x004f; // \u041e -> O
    case 0x043e: return 0x006f; // \u043e -> o
    case 0x0420: return 0x0050; // \u0420 -> P
    case 0x0440: return 0x0070; // \u0440 -> p
    case 0x0422: return 0x0054; // \u0422 -> T
    case 0x0442: return 0x0074; // \u0442 -> t
    case 0x0425: return 0x0058; // \u0425 -> X
    case 0x0445: return 0x0078; // \u0445 -> x
    default: return codeUnit;
  }
}

String _normalizeText(String text) {
  final buffer = StringBuffer();
  for (final ch in text.toLowerCase().codeUnits) {
    buffer.writeCharCode(_toLatinLike(ch));
  }
  return buffer.toString();
}
