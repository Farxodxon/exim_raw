// Ko'p qo'shish natijalarini yig'ish uchun sof funksiyalar.

class BulkAddError {
  final String barcode;
  final String message;

  const BulkAddError({required this.barcode, required this.message});
}

class BulkAddItemResult {
  final String barcode;
  final String? message;

  const BulkAddItemResult.success(this.barcode) : message = null;

  const BulkAddItemResult.failure(this.barcode, this.message);

  bool get isSuccess => message == null;
}

class BulkAddResult {
  final int added;
  final int failed;
  final List<BulkAddError> errors;

  const BulkAddResult({
    required this.added,
    required this.failed,
    required this.errors,
  });

  String get summary => "$added qo'shildi, $failed xato";
}

BulkAddResult summarizeBulkAdd(List<BulkAddItemResult> results) {
  var added = 0;
  final errors = <BulkAddError>[];
  for (final item in results) {
    if (item.isSuccess) {
      added++;
      continue;
    }
    errors.add(
      BulkAddError(
        barcode: item.barcode,
        message: item.message ?? "Xatolik",
      ),
    );
  }
  return BulkAddResult(
    added: added,
    failed: errors.length,
    errors: errors,
  );
}
