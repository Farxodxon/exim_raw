// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../core/raw_material_search.dart';
import '../theme/app_palette.dart';

Future<int?> showRawMaterialSearchDialog({
  required BuildContext context,
  required List<Map<String, dynamic>> catalog,
  int? currentId,
  String title = 'Xom ashyo tanlash',
  String searchHint = "Nom yoki kod bo'yicha qidirish",
  String foundTemplate = '{0} ta topildi',
  String emptyText = 'Hech narsa topilmadi',
  String cancelText = 'Bekor',
}) {
  return showDialog<int>(
    context: context,
    builder: (_) => _RawMaterialSearchDialog(
      catalog: catalog,
      currentId: currentId,
      title: title,
      searchHint: searchHint,
      foundTemplate: foundTemplate,
      emptyText: emptyText,
      cancelText: cancelText,
    ),
  );
}

class _RawMaterialSearchDialog extends StatefulWidget {
  final List<Map<String, dynamic>> catalog;
  final int? currentId;
  final String title;
  final String searchHint;
  final String foundTemplate;
  final String emptyText;
  final String cancelText;

  const _RawMaterialSearchDialog({
    required this.catalog,
    required this.currentId,
    required this.title,
    required this.searchHint,
    required this.foundTemplate,
    required this.emptyText,
    required this.cancelText,
  });

  @override
  State<_RawMaterialSearchDialog> createState() => _RawMaterialSearchDialogState();
}

class _RawMaterialSearchDialogState extends State<_RawMaterialSearchDialog> {
  late final TextEditingController _searchCtrl;
  List<Map<String, dynamic>> _visibleItems = [];

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController();
    _visibleItems = List.from(widget.catalog);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _applySearch() {
    final query = _searchCtrl.text.trim();
    setState(() {
      _visibleItems = searchRawMaterials(query: query, catalog: widget.catalog);
    });
  }

  void _pickFirst() {
    if (_visibleItems.isNotEmpty) {
      final id = _idOf(_visibleItems.first);
      if (id != null) {
        Navigator.pop(context, id);
      }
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

  Widget _buildTitle(Map<String, dynamic> item) {
    final code = _codeOf(item);
    final children = <Widget>[
      Expanded(
        child: Text(
          _nameOf(item),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    ];
    if (code.isNotEmpty) {
      children.add(
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: context.palette.surfaceVariant,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: context.palette.border, width: 1),
          ),
          child: Text(
            code,
            style: TextStyle(
              color: context.palette.accent,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      );
    }
    return Row(children: children);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: context.palette.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 560,
          maxHeight: MediaQuery.of(context).size.height * 0.7,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  widget.title,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 18),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: TextField(
                  controller: _searchCtrl,
                  autofocus: true,
                  onChanged: (_) => _applySearch(),
                  onSubmitted: (_) => _pickFirst(),
                  decoration: InputDecoration(
                    hintText: widget.searchHint,
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 20),
                            onPressed: () {
                              _searchCtrl.clear();
                              _applySearch();
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: context.palette.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: context.palette.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: context.palette.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: context.palette.border),
                    ),
                    isDense: true,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    widget.foundTemplate
                        .replaceFirst('{0}', '${_visibleItems.length}'),
                    style: TextStyle(
                      color: context.palette.secondaryText,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.35,
                ),
                child: _visibleItems.isEmpty
                    ? Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            widget.emptyText,
                            style: TextStyle(
                              color: context.palette.secondaryText,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: _visibleItems.length,
                        itemBuilder: (context, index) {
                          final item = _visibleItems[index];
                          final id = _idOf(item);
                          return ListTile(
                            dense: true,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            title: _buildTitle(item),
                            onTap: id == null
                                ? null
                                : () => Navigator.pop(context, id),
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(widget.cancelText),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
