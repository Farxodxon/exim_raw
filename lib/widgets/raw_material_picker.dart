// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../core/raw_material_suggest.dart';
import '../theme/app_palette.dart';

class RawMaterialPickerResult {
  final int? rawMaterialId;

  const RawMaterialPickerResult(this.rawMaterialId);
}

Future<RawMaterialPickerResult?> showRawMaterialPicker(
  BuildContext context, {
  required List<Map<String, dynamic>> catalog,
  int? currentId,
  String? suggestionsFor,
}) {
  return showDialog<RawMaterialPickerResult>(
    context: context,
    builder: (_) => _RawMaterialPickerDialog(
      catalog: catalog,
      currentId: currentId,
      suggestionsFor: suggestionsFor,
    ),
  );
}

class _RawMaterialPickerDialog extends StatefulWidget {
  final List<Map<String, dynamic>> catalog;
  final int? currentId;
  final String? suggestionsFor;

  const _RawMaterialPickerDialog({
    required this.catalog,
    required this.currentId,
    required this.suggestionsFor,
  });

  @override
  State<_RawMaterialPickerDialog> createState() =>
      _RawMaterialPickerDialogState();
}

class _RawMaterialPickerDialogState extends State<_RawMaterialPickerDialog> {
  late final TextEditingController _searchCtrl;
  late final List<Map<String, dynamic>> _suggestions;
  int? _selectedId;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController();
    _selectedId = widget.currentId;
    _suggestions = suggestRawMaterials(
      widget.suggestionsFor ?? '',
      widget.catalog,
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _visibleItems() {
    final query = _searchCtrl.text.trim().toLowerCase();
    if (query.isEmpty) return widget.catalog;
    return widget.catalog.where((item) {
      final name = _nameOf(item).toLowerCase();
      final code = _codeOf(item).toLowerCase();
      return name.contains(query) || code.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final visibleItems = _visibleItems();
    return AlertDialog(
      title: const Text('Xom ashyo tanlash'),
      contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: "Nom yoki kod bo'yicha qidirish",
                prefixIcon: Icon(Icons.search, size: 20),
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            if (_suggestions.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                'Takliflar',
                style: TextStyle(
                  color: context.palette.secondaryText,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final item in _suggestions)
                    ChoiceChip(
                      label: Text(
                        _nameOf(item),
                        overflow: TextOverflow.ellipsis,
                      ),
                      selected: _selectedId == _idOf(item),
                      onSelected: (_) {
                        final id = _idOf(item);
                        if (id == null) return;
                        setState(() => _selectedId = id);
                      },
                    ),
                ],
              ),
            ],
            const SizedBox(height: 8),
            SizedBox(
              height: 320,
              child: visibleItems.isEmpty
                  ? Center(
                      child: Text(
                        'Xom ashyo topilmadi',
                        style: TextStyle(
                          color: context.palette.secondaryText,
                          fontSize: 13,
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: visibleItems.length,
                      itemBuilder: (context, index) {
                        final item = visibleItems[index];
                        final id = _idOf(item);
                        final selected = id != null && id == _selectedId;
                        final code = _codeOf(item);
                        return ListTile(
                          dense: true,
                          selected: selected,
                          selectedTileColor: context.palette.surfaceVariant,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          title: Text(_nameOf(item)),
                          subtitle: code.isEmpty ? null : Text(code),
                          trailing: selected
                              ? Icon(
                                  Icons.check,
                                  color: context.palette.accent,
                                  size: 20,
                                )
                              : null,
                          onTap: id == null
                              ? null
                              : () => setState(() => _selectedId = id),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        if (widget.currentId != null)
          TextButton(
            onPressed: () => Navigator.pop(
              context,
              const RawMaterialPickerResult(null),
            ),
            child: const Text("Bog'lashni olib tashlash"),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Bekor'),
        ),
        ElevatedButton(
          onPressed: _selectedId == null
              ? null
              : () => Navigator.pop(
                    context,
                    RawMaterialPickerResult(_selectedId),
                  ),
          child: const Text('Tanlash'),
        ),
      ],
    );
  }
}

String _nameOf(Map<String, dynamic> item) {
  final value = item['name'];
  return value == null ? '' : value.toString();
}

String _codeOf(Map<String, dynamic> item) {
  final value = item['code'];
  return value == null ? '' : value.toString();
}

int? _idOf(Map<String, dynamic> item) {
  final value = item['id'];
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}
