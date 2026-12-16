const List<String> permitHeaderPayloadKeys = [
  'permit_number',
  'permit_date',
  'valid_until',
  'contract_ids',
  'notes',
];

Map<String, dynamic> buildPermitHeaderPayload(Map<String, dynamic> source) {
  final permitNumber = (source['permit_number'] ?? '').toString().trim();
  final rawContracts = source['contract_ids'];
  final contractIds = rawContracts is List
      ? rawContracts.map((item) => item.toString()).toList()
      : <String>[];

  return {
    'permit_number': permitNumber,
    'permit_date': _nullText(source['permit_date']),
    'valid_until': _nullText(source['valid_until']),
    'contract_ids': contractIds,
    'notes': _nullText(source['notes']),
  };
}

String? _nullText(dynamic value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}
