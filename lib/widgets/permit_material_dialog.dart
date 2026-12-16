// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../core/api_error_message.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import 'raw_material_picker.dart';

Future<bool?> showPermitMaterialDialog(
  BuildContext context, {
  required ApiService api,
  required int permitId,
  required List<Map<String, dynamic>> catalog,
  required int nextLineNo,
  Map<String, dynamic>? material,
}) {
  return showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _PermitMaterialDialog(
      api: api,
      permitId: permitId,
      catalog: catalog,
      nextLineNo: nextLineNo,
      material: material,
    ),
  );
}

class _PermitMaterialDialog extends StatefulWidget {
  final ApiService api;
  final int permitId;
  final List<Map<String, dynamic>> catalog;
  final int nextLineNo;
  final Map<String, dynamic>? material;

  const _PermitMaterialDialog({
    required this.api,
    required this.permitId,
    required this.catalog,
    required this.nextLineNo,
    required this.material,
  });

  @override
  State<_PermitMaterialDialog> createState() => _PermitMaterialDialogState();
}

class _PermitMaterialDialogState extends State<_PermitMaterialDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _lineNoCtrl;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _tnvedCtrl;
  late final TextEditingController _netKgCtrl;
  late final TextEditingController _valueUsdCtrl;
  String? _section;
  int? _rawMaterialId;
  bool _saving = false;
  String? _errorText;

  bool get _editing => widget.material != null;

  @override
  void initState() {
    super.initState();
    final material = widget.material;
    _lineNoCtrl = TextEditingController(
      text: material == null
          ? '${widget.nextLineNo}'
          : _text(material['line_no']),
    );
    _nameCtrl = TextEditingController(
      text: material == null ? '' : _text(material['name']),
    );
    _tnvedCtrl = TextEditingController(
      text: material == null ? '' : _text(material['tnved']),
    );
    _netKgCtrl = TextEditingController(
      text: material == null ? '' : _text(material['net_kg']),
    );
    _valueUsdCtrl = TextEditingController(
      text: material == null ? '' : _text(material['value_usd']),
    );
    _section = material == null ? 'import' : _nullText(material['section']);
    _rawMaterialId =
        material == null ? null : _asInt(material['raw_material_id']);
  }

  @override
  void dispose() {
    _lineNoCtrl.dispose();
    _nameCtrl.dispose();
    _tnvedCtrl.dispose();
    _netKgCtrl.dispose();
    _valueUsdCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickRawMaterial() async {
    final picked = await showRawMaterialPicker(
      context,
      catalog: widget.catalog,
      currentId: _rawMaterialId,
      suggestionsFor: _nameCtrl.text.trim(),
    );
    if (picked == null || !mounted) return;
    setState(() => _rawMaterialId = picked.rawMaterialId);
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _errorText = null;
    });

    final lineNoText = _lineNoCtrl.text.trim();
    final payload = <String, dynamic>{
      'line_no': lineNoText.isEmpty ? null : int.tryParse(lineNoText),
      'name': _nameCtrl.text.trim(),
      'tnved': _trimOrNull(_tnvedCtrl.text),
      'net_kg': _parseNumberOrNull(_netKgCtrl.text),
      'value_usd': _parseNumberOrNull(_valueUsdCtrl.text),
      'section': _section,
      'raw_material_id': _rawMaterialId,
    };

    try {
      if (_editing) {
        final materialId = _asInt(widget.material!['id']);
        if (materialId == null) {
          throw const FormatException('material id');
        }
        await widget.api.updatePermitMaterial(
          widget.permitId,
          materialId,
          payload,
        );
      } else {
        await widget.api.addPermitMaterial(widget.permitId, payload);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorText = ApiErrorMessage.exceptionFromError(e).message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final rawMaterialName = _rawMaterialName(
      widget.catalog,
      _rawMaterialId,
    );
    return AlertDialog(
      title: Text(
        _editing
            ? 'Xom ashyo qatorini tahrirlash'
            : 'Yangi xom ashyo qatori',
      ),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 110,
                      child: TextFormField(
                        controller: _lineNoCtrl,
                        enabled: !_saving,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Qator raqami',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        validator: _validateLineNo,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _nameCtrl,
                        enabled: !_saving,
                        decoration: const InputDecoration(
                          labelText: 'Nomi *',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Majburiy';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _tnvedCtrl,
                  enabled: !_saving,
                  decoration: const InputDecoration(
                    labelText: 'TN VED',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _netKgCtrl,
                        enabled: !_saving,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Netto, kg',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        validator: _validateNonNegative,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _valueUsdCtrl,
                        enabled: !_saving,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Qiymat, USD',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        validator: _validateNonNegative,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  "Bo'lim",
                  style: TextStyle(
                    color: AppColors.secondaryText,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment<String>(
                      value: 'import',
                      label: Text('Import'),
                    ),
                    ButtonSegment<String>(
                      value: 'local',
                      label: Text('Local'),
                    ),
                  ],
                  selected: _section == null
                      ? const <String>{}
                      : <String>{_section!},
                  emptySelectionAllowed: true,
                  onSelectionChanged: _saving
                      ? null
                      : (values) {
                          setState(() {
                            _section = values.isEmpty ? null : values.first;
                          });
                        },
                ),
                const SizedBox(height: 12),
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Xom ashyo',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          rawMaterialName ??
                              (_rawMaterialId == null
                                  ? "Bog'lanmagan"
                                  : '#$_rawMaterialId'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _rawMaterialId == null
                                ? AppColors.secondaryText
                                : AppColors.text,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      if (_rawMaterialId != null)
                        IconButton(
                          tooltip: "Bog'lashni olib tashlash",
                          onPressed: _saving
                              ? null
                              : () => setState(() => _rawMaterialId = null),
                          icon: const Icon(Icons.link_off, size: 18),
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(4),
                        ),
                      TextButton(
                        onPressed: _saving ? null : _pickRawMaterial,
                        child: Text(
                          _rawMaterialId == null ? 'Tanlash' : 'Almashtirish',
                        ),
                      ),
                    ],
                  ),
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _errorText!,
                      style: const TextStyle(
                        color: Color(0xFFB91C1C),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Bekor'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.indigo600,
            foregroundColor: Colors.white,
          ),
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(_editing ? 'Saqlash' : "Qo'shish"),
        ),
      ],
    );
  }
}

String? _validateLineNo(String? value) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return null;
  final parsed = int.tryParse(text);
  if (parsed == null || parsed <= 0) return 'Musbat butun son';
  return null;
}

String? _validateNonNegative(String? value) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return null;
  final parsed = double.tryParse(text);
  if (parsed == null || !parsed.isFinite || parsed < 0) {
    return '0 yoki undan katta son';
  }
  return null;
}

String? _rawMaterialName(
  List<Map<String, dynamic>> catalog,
  int? rawMaterialId,
) {
  if (rawMaterialId == null) return null;
  for (final item in catalog) {
    if (_asInt(item['id']) == rawMaterialId) {
      return _text(item['name']);
    }
  }
  return null;
}

String _text(dynamic value) => value == null ? '' : value.toString();

String? _nullText(dynamic value) {
  final text = _text(value).trim();
  return text.isEmpty ? null : text;
}

String? _trimOrNull(String value) {
  final text = value.trim();
  return text.isEmpty ? null : text;
}

double? _parseNumberOrNull(String value) {
  final text = value.trim();
  if (text.isEmpty) return null;
  final parsed = double.tryParse(text);
  return parsed != null && parsed.isFinite ? parsed : null;
}

int? _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}
