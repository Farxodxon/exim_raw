// Ruxsatnoma qatorlari bo'yicha sof yordamchilar.

int countLinkedProducts(
  List<Map<String, dynamic>> products,
  int lineId,
) {
  var count = 0;
  for (final product in products) {
    if (_asInt(product['line_id']) == lineId) {
      count++;
    }
  }
  return count;
}

String lineDeleteMessage(String lineName, int linkedProducts) {
  final name = lineName.trim();
  final base =
      name.isEmpty ? "Qator o'chiriladi" : "\"$name\" qatori o'chiriladi";
  if (linkedProducts <= 0) return '$base.';
  return "$base va unga bog'langan $linkedProducts ta mahsulot ham o'chiriladi.";
}

int? _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}
