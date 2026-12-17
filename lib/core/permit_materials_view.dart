/// Returns permit materials that should be visible in the app.
///
/// Rows with section == 'local' are hidden. Rows with section 'import',
/// an empty section, or no section are kept in their original order.
List<Map<String, dynamic>> visiblePermitMaterials(List<dynamic> materials) {
  final visible = <Map<String, dynamic>>[];
  for (final item in materials) {
    if (item is! Map) continue;
    final material = Map<String, dynamic>.from(item);
    if (material['section'] == 'local') continue;
    visible.add(material);
  }
  return visible;
}

/// Counts visible permit materials that have no raw material linked.
int unlinkedMaterialCount(List<Map<String, dynamic>> visible) {
  var count = 0;
  for (final material in visible) {
    if (material['raw_material_id'] == null) count++;
  }
  return count;
}
