// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../core/api_error_message.dart';
import '../core/permit_material_section.dart';
import '../i18n/app_lang.dart';
import '../i18n/translate.dart';
import '../services/api_service.dart';
import '../theme/app_palette.dart';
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
      'section': resolveMaterialSection(widget.material),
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
    return ListenableBuilder(
      listenable: LangController.instance,
      builder: (context, _) => AlertDialog(
        title: Text(
          _editing
              ? context.t('permits.detail.material.title_edit')
              : context.t('permits.detail.material.title_new'),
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
                        decoration: InputDecoration(
                          labelText:
                              context.t('permits.detail.material.line_no'),
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        validator: (value) =>
                            _validateLineNo(context, value),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _nameCtrl,
                        enabled: !_saving,
                        decoration: InputDecoration(
                          labelText: context
                              .t('permits.detail.field.name_required'),
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return context
                                .t('permits.validation.required');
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
                  decoration: InputDecoration(
                    labelText: context.t('permits.detail.field.tnved'),
                    border: const OutlineInputBorder(),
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
                        decoration: InputDecoration(
                          labelText:
                              context.t('permits.detail.field.net_kg'),
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                        validator: (value) =>
                            _validateNonNegative(context, value),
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
                        decoration: InputDecoration(
                          labelText:
                              context.t('permits.detail.field.value_usd'),
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                        validator: (value) =>
                            _validateNonNegative(context, value),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                InputDecorator(
                  decoration: InputDecoration(
                    labelText:
                        context.t('permits.detail.material.raw_material'),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          rawMaterialName ??
                              (_rawMaterialId == null
                                  ? context
                                      .t('permits.detail.badge.unlinked')
                                  : '#$_rawMaterialId'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _rawMaterialId == null
                                ? context.palette.secondaryText
                                : context.palette.primaryText,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      if (_rawMaterialId != null)
                        IconButton(
                          tooltip: context.t('permits.detail.action.unlink'),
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
                          _rawMaterialId == null
                              ? context.t('permits.detail.action.select')
                              : context.t('permits.detail.action.change'),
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
                      color: context.palette.danger.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _errorText!,
                      style: TextStyle(
                        color: context.palette.danger,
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
            onPressed:
                _saving ? null : () => Navigator.pop(context, false),
            child: Text(context.t('action.cancel')),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: context.palette.accent,
              foregroundColor: context.palette.onAccent,
            ),
            onPressed: _saving ? null : _submit,
            child: _saving
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: context.palette.onAccent,
                    ),
                  )
                : Text(
                    _editing
                        ? context.t('action.save')
                        : context.t('action.add'),
                  ),
          ),
        ],
      ),
    );
  }
}

String? _validateLineNo(BuildContext context, String? value) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return null;
  final parsed = int.tryParse(text);
  if (parsed == null || parsed <= 0) {
    return context.t('permits.detail.validation.positive_int');
  }
  return null;
}

String? _validateNonNegative(BuildContext context, String? value) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return null;
  final parsed = double.tryParse(text);
  if (parsed == null || !parsed.isFinite || parsed < 0) {
    return context.t('permits.detail.validation.non_negative');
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
