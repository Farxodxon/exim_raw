// Pure helpers for the category-based product-material attach dialog.
import 'package:exim_raw/models/product.dart';
import 'package:exim_raw/models/product_category.dart';

class CategoryOption {
  final int id;
  final String label;

  const CategoryOption({required this.id, required this.label});
}

class BulkAttachCandidate {
  final String barcode;
  final String name;
  final bool attached;
  final bool selected;

  const BulkAttachCandidate({
    required this.barcode,
    required this.name,
    required this.attached,
    required this.selected,
  });
}

class BulkAttachPayloadResult {
  final Map<String, dynamic>? payload;
  final String? error;

  const BulkAttachPayloadResult({this.payload, this.error});

  bool get isValid => error == null && payload != null;
}

final RegExp _decimalPattern = RegExp(r'^\d+(?:\.\d{1,3})?$');
final RegExp _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

String? normalizeGramsText(String? text) {
  final normalized = (text ?? '').trim().replaceAll(',', '.');
  if (!_decimalPattern.hasMatch(normalized)) return null;
  final value = num.tryParse(normalized);
  if (value == null || !value.isFinite || value <= 0) return null;
  return normalized;
}

String? validateActiveFromText(String? text) {
  final value = (text ?? '').trim();
  if (value.isEmpty) return null;
  if (!_datePattern.hasMatch(value)) {
    return "Sana YYYY-MM-DD formatida bo'lishi kerak";
  }
  final parsed = DateTime.tryParse(value);
  final parts = value.split('-').map(int.parse).toList();
  if (parsed == null ||
      parsed.year != parts[0] ||
      parsed.month != parts[1] ||
      parsed.day != parts[2]) {
    return "Sana noto'g'ri";
  }
  return null;
}

List<CategoryOption> buildCategoryOptions(List<ProductCategory> categories) {
  final options = <CategoryOption>[];
  final seen = <int>{};
  for (final main in categories) {
    if (seen.add(main.id)) {
      options.add(CategoryOption(id: main.id, label: main.name));
    }
    for (final series in main.series) {
      if (!seen.add(series.id)) continue;
      final label = main.name.isEmpty ? series.name : '${main.name} / ${series.name}';
      options.add(CategoryOption(id: series.id, label: label));
    }
  }
  return options;
}

List<BulkAttachCandidate> buildBulkAttachCandidates(
  List<Product> products,
  Set<String> attachedBarcodes, {
  Set<String>? selectedBarcodes,
}) {
  final seen = <String>{};
  final result = <BulkAttachCandidate>[];
  for (final product in products) {
    final barcode = product.barcode.trim();
    if (barcode.isEmpty || !seen.add(barcode)) continue;
    final attached = attachedBarcodes.contains(barcode);
    result.add(BulkAttachCandidate(
      barcode: barcode,
      name: product.name,
      attached: attached,
      selected: !attached && (selectedBarcodes?.contains(barcode) ?? true),
    ));
  }
  return result;
}

BulkAttachPayloadResult buildBulkAttachPayload({
  required int categoryId,
  required String gramsText,
  required String? activeFromText,
  required bool isActive,
  required List<BulkAttachCandidate> candidates,
}) {
  final grams = normalizeGramsText(gramsText);
  if (grams == null) {
    return const BulkAttachPayloadResult(
      error: "1 dona uchun gram musbat son va ko'pi bilan 3 xona bo'lishi kerak",
    );
  }
  final dateError = validateActiveFromText(activeFromText);
  if (dateError != null) return BulkAttachPayloadResult(error: dateError);

  final activeFrom = (activeFromText ?? '').trim();
  final barcodes = <String>[];
  final seen = <String>{};
  for (final candidate in candidates) {
    if (candidate.attached || !candidate.selected) continue;
    final barcode = candidate.barcode.trim();
    if (barcode.isEmpty || !seen.add(barcode)) continue;
    barcodes.add(barcode);
  }
  if (barcodes.isEmpty) {
    return const BulkAttachPayloadResult(
      error: "Kamida bitta mahsulot tanlang",
    );
  }

  return BulkAttachPayloadResult(
    payload: <String, dynamic>{
      'category_id': categoryId,
      'grams_per_unit': num.parse(grams),
      'active_from': activeFrom.isEmpty ? null : activeFrom,
      'is_active': isActive,
      'barcodes': barcodes,
    },
  );
}

String bulkAttachMessage(Map<String, dynamic> response) {
  final created = (response['created'] as num?)?.toInt() ?? 0;
  final skipped = (response['skipped'] as num?)?.toInt() ?? 0;
  return "Qo'shildi $created, o'tkazildi $skipped";
}
