// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../core/bulk_attach_payload.dart';
import '../i18n/app_lang.dart';
import '../i18n/translate.dart';
import '../theme/app_palette.dart';

Future<CategoryOption?> showCategoryPicker(
  BuildContext context, {
  required List<CategoryOption> options,
  CategoryOption? current,
}) {
  return showDialog<CategoryOption>(
    context: context,
    builder: (_) => _CategoryPickerDialog(
      options: options,
      currentId: current?.id,
    ),
  );
}

class _CategoryPickerDialog extends StatefulWidget {
  final List<CategoryOption> options;
  final int? currentId;

  const _CategoryPickerDialog({
    required this.options,
    required this.currentId,
  });

  @override
  State<_CategoryPickerDialog> createState() => _CategoryPickerDialogState();
}

class _CategoryPickerDialogState extends State<_CategoryPickerDialog> {
  late final TextEditingController _searchCtrl;
  int? _selectedId;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController();
    _selectedId = widget.currentId;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<CategoryOption> _visible() {
    final query = _searchCtrl.text.trim().toLowerCase();
    if (query.isEmpty) return widget.options;
    return widget.options
        .where((option) => option.label.toLowerCase().contains(query))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible();
    return ListenableBuilder(
      listenable: LangController.instance,
      builder: (context, _) => AlertDialog(
      title: Text(context.t('materials.category_picker.title')),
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
                hintText: context.t('materials.category_picker.search'),
                prefixIcon: const Icon(Icons.search, size: 20),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 320,
              child: visible.isEmpty
                  ? Center(
                      child: Text(
                        context.t('materials.attach.no_category'),
                        style: TextStyle(
                          color: context.palette.secondaryText,
                          fontSize: 13,
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: visible.length,
                      itemBuilder: (context, index) {
                        final option = visible[index];
                        final selected = option.id == _selectedId;
                        return ListTile(
                          dense: true,
                          selected: selected,
                          selectedTileColor: context.palette.surfaceVariant,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          title: Text(option.label),
                          trailing: selected
                              ? Icon(
                                  Icons.check,
                                  color: context.palette.accent,
                                  size: 20,
                                )
                              : null,
                          onTap: () => setState(() => _selectedId = option.id),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.t('action.cancel')),
        ),
        ElevatedButton(
          onPressed: _selectedId == null
              ? null
              : () => Navigator.pop(
                    context,
                    widget.options.firstWhere((option) => option.id == _selectedId),
                  ),
          child: Text(context.t('materials.category_picker.select')),
        ),
      ],
    ),
    );
  }
}
