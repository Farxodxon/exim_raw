// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../core/raw_material_suggest.dart';
import '../i18n/app_lang.dart';
import '../i18n/translate.dart';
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
    return ListenableBuilder(
      listenable: LangController.instance,
      builder: (context, _) => AlertDialog(
        title: Text(context.t('permits.detail.raw_picker.title')),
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
              decoration: InputDecoration(
                hintText: context.t('permits.detail.raw_picker.search'),
                prefixIcon: const Icon(Icons.search, size: 20),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
            if (_suggestions.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                context.t('permits.detail.raw_picker.suggestions'),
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
                        context.t('permits.detail.raw_picker.not_found'),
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
              child: Text(context.t('permits.detail.action.unlink')),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.t('action.cancel')),
          ),
          ElevatedButton(
            onPressed: _selectedId == null
                ? null
                : () => Navigator.pop(
                      context,
                      RawMaterialPickerResult(_selectedId),
                    ),
            child: Text(context.t('permits.detail.action.select')),
          ),
        ],
      ),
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
