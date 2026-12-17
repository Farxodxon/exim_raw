/// Resolves the `section` value sent with a permit material payload.
///
/// New materials (material == null) always use 'import'. Edited materials
/// keep the section received from the server unchanged, including null.
String? resolveMaterialSection(Map<String, dynamic>? material) {
  if (material == null) return 'import';
  final value = material['section'];
  if (value == null) return null;
  return value is String ? value : value.toString();
}
