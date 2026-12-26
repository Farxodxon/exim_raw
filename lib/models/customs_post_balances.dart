// Bojxona posti qoldiqlar modeli (GET /api/customs-posts/<code>/balances).

class CustomsPostBalanceMaterial {
  final int rawMaterialId;
  final String name;
  final String code;
  final String unit;
  final String nettoKg;
  final String spentKg;
  final String remainingKg;
  final List<CustomsPostBalanceIncome> incomes;

  CustomsPostBalanceMaterial({
    required this.rawMaterialId,
    required this.name,
    required this.code,
    required this.unit,
    required this.nettoKg,
    required this.spentKg,
    required this.remainingKg,
    this.incomes = const <CustomsPostBalanceIncome>[],
  });

  factory CustomsPostBalanceMaterial.fromJson(Map<String, dynamic> json) {
    return CustomsPostBalanceMaterial(
      rawMaterialId: _asInt(json['raw_material_id']) ?? 0,
      name: _text(json['name']),
      code: _text(json['code']),
      unit: _text(json['unit']),
      nettoKg: _text(json['netto_kg']),
      spentKg: _text(json['spent_kg']),
      remainingKg: _text(json['remaining_kg']),
      incomes: _parseIncomes(json['incomes']),
    );
  }
}

class CustomsPostBalanceIncome {
  final int incomeId;
  final String docNumber;
  final String incomeDate;
  final String? permitNumber;
  final String nettoKg;
  final String spentKg;
  final String remainingKg;

  CustomsPostBalanceIncome({
    required this.incomeId,
    required this.docNumber,
    required this.incomeDate,
    this.permitNumber,
    required this.nettoKg,
    required this.spentKg,
    required this.remainingKg,
  });

  factory CustomsPostBalanceIncome.fromJson(Map<String, dynamic> json) {
    final permit = _text(json['permit_number']);
    return CustomsPostBalanceIncome(
      incomeId: _asInt(json['income_id']) ?? 0,
      docNumber: _text(json['doc_number']),
      incomeDate: _text(json['income_date']),
      permitNumber: permit.isEmpty ? null : permit,
      nettoKg: _text(json['netto_kg']),
      spentKg: _text(json['spent_kg']),
      remainingKg: _text(json['remaining_kg']),
    );
  }
}

class CustomsPostBalances {
  final String code;
  final List<CustomsPostBalanceMaterial> materials;

  CustomsPostBalances({
    required this.code,
    required this.materials,
  });

  factory CustomsPostBalances.fromJson(Map<String, dynamic> json) {
    final rawMaterials = json['materials'];
    final items = rawMaterials is List ? rawMaterials : const <dynamic>[];
    return CustomsPostBalances(
      code: _text(json['code']),
      materials: items
          .map((e) => CustomsPostBalanceMaterial.fromJson(
                Map<String, dynamic>.from(e as Map),
              ))
          .toList(),
    );
  }
}

int? _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim());
  return null;
}

String _text(dynamic value) => value == null ? '' : value.toString();

List<CustomsPostBalanceIncome> _parseIncomes(dynamic value) {
  if (value is! List) return const <CustomsPostBalanceIncome>[];
  return value
      .map((e) => CustomsPostBalanceIncome.fromJson(
            Map<String, dynamic>.from(e as Map),
          ))
      .toList();
}
