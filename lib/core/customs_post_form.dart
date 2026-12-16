const List<String> customsPostPayloadKeys = [
  'code',
  'name',
  'department',
  'transport',
  'specialization',
  'address',
  'note',
];

final RegExp _customsPostCodePattern = RegExp(r'^[0-9]{5}$');

String? validateCustomsPostCode(String? value) {
  final text = value?.trim() ?? '';
  if (text.isEmpty) {
    return "Bojxona posti kodi kiritilmagan";
  }
  if (!_customsPostCodePattern.hasMatch(text)) {
    return "Bojxona posti kodi 5 xonali raqam bo'lishi kerak";
  }
  return null;
}

String? validateCustomsPostName(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Post nomi majburiy';
  }
  return null;
}

Map<String, dynamic> buildCustomsPostPayload({
  required String code,
  required String name,
  String department = '',
  String transport = '',
  String specialization = '',
  String address = '',
  String note = '',
}) {
  final postCode = code.trim();
  if (!_customsPostCodePattern.hasMatch(postCode)) {
    throw ArgumentError("Bojxona posti kodi 5 xonali raqam bo'lishi kerak");
  }
  final postName = name.trim();
  if (postName.isEmpty) {
    throw ArgumentError('Post nomi majburiy');
  }

  String? optional(String value) {
    final text = value.trim();
    return text.isEmpty ? null : text;
  }

  return {
    'code': postCode,
    'name': postName,
    'department': optional(department),
    'transport': optional(transport),
    'specialization': optional(specialization),
    'address': optional(address),
    'note': optional(note),
  };
}
