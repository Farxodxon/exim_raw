/// Material income source: import (51-regime) or local.
const String kIncomeSourceImport = 'import';
const String kIncomeSourceLocal = 'local';

/// Normalizes a raw source value; empty/null/unknown values default to import.
String normalizeIncomeSource(String? v) {
  final value = (v ?? '').trim();
  return value == kIncomeSourceLocal ? kIncomeSourceLocal : kIncomeSourceImport;
}

/// Human-readable label for a material income source.
String incomeSourceLabel(String source) {
  return normalizeIncomeSource(source) == kIncomeSourceLocal
      ? 'Mahalliy'
      : 'Import (51-rejim)';
}

/// Validates an optional local document number.
///
/// Returns null when the trimmed value is empty or at most 100 characters.
String? validateLocalDocNumber(String? v) {
  final value = (v ?? '').trim();
  if (value.isEmpty) return null;
  if (value.length > 100) {
    return 'Hujjat raqami 100 belgidan oshmasligi kerak';
  }
  return null;
}
