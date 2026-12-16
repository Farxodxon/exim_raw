const List<String> ownCompanyPayloadKeys = [
  'nomi',
  'yuridik_manzil',
  'direktor_ismi',
  'inn',
  'okpo',
  'okonx',
  'bank_nomi',
  'bank_manzili',
  'hisob_raqami',
  'swift_bik',
  'korrespondent_bank',
  'korrespondent_swift',
  'korrespondent_ass',
];

String? validateOwnCompanyName(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Kompaniya nomi kiritilmagan';
  }
  return null;
}

Map<String, dynamic> buildOwnCompanyPayload({
  required String nomi,
  String yuridikManzil = '',
  String direktorIsmi = '',
  String inn = '',
  String okpo = '',
  String okonx = '',
  String bankNomi = '',
  String bankManzili = '',
  String hisobRaqami = '',
  String swiftBik = '',
  String korrespondentBank = '',
  String korrespondentSwift = '',
  String korrespondentAss = '',
}) {
  final name = nomi.trim();
  if (name.isEmpty) {
    throw ArgumentError('Kompaniya nomi kiritilmagan');
  }

  String? optional(String value) {
    final text = value.trim();
    return text.isEmpty ? null : text;
  }

  return {
    'nomi': name,
    'yuridik_manzil': optional(yuridikManzil),
    'direktor_ismi': optional(direktorIsmi),
    'inn': optional(inn),
    'okpo': optional(okpo),
    'okonx': optional(okonx),
    'bank_nomi': optional(bankNomi),
    'bank_manzili': optional(bankManzili),
    'hisob_raqami': optional(hisobRaqami),
    'swift_bik': optional(swiftBik),
    'korrespondent_bank': optional(korrespondentBank),
    'korrespondent_swift': optional(korrespondentSwift),
    'korrespondent_ass': optional(korrespondentAss),
  };
}
