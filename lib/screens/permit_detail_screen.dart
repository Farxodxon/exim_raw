// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../core/api_error_message.dart';
import '../core/permit_status.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/date_format.dart';
import '../widgets/app_card.dart';
import '../widgets/permit_material_dialog.dart';
import '../widgets/raw_material_picker.dart';

class PermitDetailScreen extends StatefulWidget {
  final int permitId;

  const PermitDetailScreen({super.key, required this.permitId});

  @override
  State<PermitDetailScreen> createState() => _PermitDetailScreenState();
}

class _PermitDetailScreenState extends State<PermitDetailScreen> {
  final ApiService _api = ApiService();
  Map<String, dynamic>? _permit;
  bool _isLoading = true;
  String? _error;
  bool _onlyUnlinked = false;
  bool _materialBusy = false;
  List<Map<String, dynamic>>? _rawMaterialsCatalog;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool showLoader = true}) async {
    setState(() {
      if (showLoader) _isLoading = true;
      _error = null;
    });
    try {
      final permit = await _api.getPermit(widget.permitId);
      if (!mounted) return;
      setState(() {
        _permit = permit;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      final message = ApiErrorMessage.exceptionFromError(e).message;
      setState(() {
        _isLoading = false;
        _error = message;
      });
      _showError(message);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  Future<List<Map<String, dynamic>>?> _ensureCatalog() async {
    final cached = _rawMaterialsCatalog;
    if (cached != null) return cached;
    try {
      final catalog = await _api.getRawMaterialsCatalog();
      if (!mounted) return null;
      setState(() => _rawMaterialsCatalog = catalog);
      return catalog;
    } catch (e) {
      _showError(ApiErrorMessage.exceptionFromError(e).message);
      return null;
    }
  }

  int _nextLineNo() {
    var maxLineNo = 0;
    for (final item in _list(_permit?['materials'])) {
      final lineNo = _asInt(item['line_no']);
      if (lineNo != null && lineNo > maxLineNo) {
        maxLineNo = lineNo;
      }
    }
    return maxLineNo + 1;
  }

  Map<String, dynamic> _materialPutPayload(
    Map<String, dynamic> material, {
    required int? rawMaterialId,
  }) {
    return {
      'line_no': _asInt(material['line_no']),
      'name': _text(material['name']),
      'tnved': _nullText(material['tnved']),
      'net_kg': _asDouble(material['net_kg']),
      'value_usd': _asDouble(material['value_usd']),
      'section': _nullText(material['section']),
      'raw_material_id': rawMaterialId,
    };
  }

  Future<void> _openMaterialDialog([Map<String, dynamic>? material]) async {
    if (_materialBusy) return;
    setState(() => _materialBusy = true);
    List<Map<String, dynamic>>? catalog;
    try {
      catalog = await _ensureCatalog();
    } finally {
      if (mounted) setState(() => _materialBusy = false);
    }
    if (catalog == null || !mounted) return;

    final saved = await showPermitMaterialDialog(
      context,
      api: _api,
      permitId: widget.permitId,
      catalog: catalog,
      nextLineNo: _nextLineNo(),
      material: material,
    );
    if (saved != true || !mounted) return;

    setState(() => _materialBusy = true);
    try {
      await _load(showLoader: false);
    } finally {
      if (mounted) setState(() => _materialBusy = false);
    }
  }

  Future<void> _openLinkMaterial(Map<String, dynamic> material) async {
    if (_materialBusy) return;
    setState(() => _materialBusy = true);
    List<Map<String, dynamic>>? catalog;
    try {
      catalog = await _ensureCatalog();
    } finally {
      if (mounted) setState(() => _materialBusy = false);
    }
    if (catalog == null || !mounted) return;

    final currentRawId = _asInt(material['raw_material_id']);
    final result = await showRawMaterialPicker(
      context,
      catalog: catalog,
      currentId: currentRawId,
      suggestionsFor: _text(material['name']),
    );
    if (result == null || !mounted) return;
    if (result.rawMaterialId == currentRawId) return;

    final materialId = _asInt(material['id']);
    if (materialId == null) {
      _showError('Xom ashyo qatorining ID topilmadi');
      return;
    }

    setState(() => _materialBusy = true);
    try {
      await _api.updatePermitMaterial(
        widget.permitId,
        materialId,
        _materialPutPayload(material, rawMaterialId: result.rawMaterialId),
      );
      await _load(showLoader: false);
    } catch (e) {
      _showError(ApiErrorMessage.exceptionFromError(e).message);
    } finally {
      if (mounted) setState(() => _materialBusy = false);
    }
  }

  Future<void> _confirmDeleteMaterial(Map<String, dynamic> material) async {
    if (_materialBusy) return;
    final materialId = _asInt(material['id']);
    if (materialId == null) return;

    final name = _text(material['name']);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Qatorni o'chirish"),
        content: Text("$name qatori o'chiriladi."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Bekor'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("O'chirish"),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _materialBusy = true);
    try {
      await _api.deletePermitMaterial(widget.permitId, materialId);
      await _load(showLoader: false);
    } catch (e) {
      _showError(ApiErrorMessage.exceptionFromError(e).message);
    } finally {
      if (mounted) setState(() => _materialBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final permit = _permit;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          permit == null
              ? 'Ruxsatnoma'
              : 'Ruxsatnoma ${_text(permit['permit_number'])}',
        ),
        actions: [
          IconButton(
            tooltip: 'Yangilash',
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _errorState()
              : permit == null
                  ? const SizedBox.shrink()
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: _content(permit),
                    ),
    );
  }

  Widget _errorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
          const SizedBox(height: 12),
          Text(_error ?? "Xatolik yuz berdi"),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _load,
            child: const Text('Qayta urinish'),
          ),
        ],
      ),
    );
  }

  Widget _content(Map<String, dynamic> permit) {
    final lines = _list(permit['product_lines']);
    final materials = _list(permit['materials']);
    final products = _list(permit['products']);
    final unlinkedMaterials = materials
        .where((item) => _asInt(item['raw_material_id']) == null)
        .toList();
    final visibleMaterials = _onlyUnlinked ? unlinkedMaterials : materials;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        _headerCard(permit),
        const SizedBox(height: 16),
        _section(
          title: 'Ruxsatnoma qatorlari',
          count: lines.length,
          child:
              lines.isEmpty ? _emptyRow("Qatorlar yo'q") : _linesTable(lines),
        ),
        const SizedBox(height: 16),
        _section(
          title: 'Xom ashyo qatorlari',
          count: materials.length,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "Bog'lanmagan: ${unlinkedMaterials.length} / ${materials.length}",
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 10),
              FilterChip(
                label: const Text("Bog'lanmaganlar"),
                selected: _onlyUnlinked,
                onSelected: _materialBusy
                    ? null
                    : (value) => setState(() => _onlyUnlinked = value),
              ),
              const SizedBox(width: 8),
              FilledButton.tonal(
                onPressed: _materialBusy ? null : () => _openMaterialDialog(),
                style: FilledButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: const Text('+ Qator'),
              ),
            ],
          ),
          child: visibleMaterials.isEmpty
              ? _emptyRow(
                  _onlyUnlinked
                      ? "Bog'lanmagan xom ashyo yo'q"
                      : "Xom ashyolar yo'q",
                )
              : _materialsTable(visibleMaterials),
        ),
        const SizedBox(height: 16),
        _section(
          title: 'Mahsulotlar',
          count: products.length,
          child: products.isEmpty
              ? _emptyRow("Mahsulotlar yo'q")
              : _productsTable(products, lines),
        ),
      ],
    );
  }

  Widget _headerCard(Map<String, dynamic> permit) {
    final status = permitStatus(_text(permit['valid_until']), DateTime.now());
    final contracts = _contractsText(permit['contract_ids']);
    final notes = _text(permit['notes']);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Ruxsatnoma ${_text(permit['permit_number'])}',
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _statusBadge(status),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 24,
            runSpacing: 10,
            children: [
              _info('Sana', _dateText(permit['permit_date'])),
              _info('Amal qiladi', _dateText(permit['valid_until'])),
              if (contracts.isNotEmpty) _info('Shartnomalar', contracts),
              if (notes.isNotEmpty) _info('Izoh', notes),
            ],
          ),
        ],
      ),
    );
  }

  Widget _info(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.secondaryText,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(color: AppColors.text, fontSize: 13),
        ),
      ],
    );
  }

  Widget _section({
    required String title,
    required int count,
    required Widget child,
    Widget? trailing,
  }) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 10),
            child: Row(
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.indigo50,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$count',
                    style: const TextStyle(
                      color: AppColors.indigo700,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Spacer(),
                ?trailing,
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          child,
        ],
      ),
    );
  }

  Widget _linesTable(List<Map<String, dynamic>> lines) {
    const flex = [3, 2, 1, 1, 1];
    return Column(
      children: [
        _tableHeader(
          const ['Nomi', 'TN VED', 'Dona', 'Netto, kg', 'USD'],
          flex,
        ),
        for (var i = 0; i < lines.length; i++) ...[
          if (i > 0) const Divider(height: 1, color: AppColors.border),
          _tableRow(
            [
              _cell(_text(lines[i]['line_name'])),
              _cell(_text(lines[i]['tnved'])),
              _cell(_text(lines[i]['qty_pcs'])),
              _cell(_text(lines[i]['net_kg'])),
              _cell(_text(lines[i]['value_usd'])),
            ],
            flex,
          ),
        ],
      ],
    );
  }

  Widget _materialsTable(List<Map<String, dynamic>> materials) {
    const flex = [1, 3, 2, 2, 2, 3];
    return Column(
      children: [
        _tableHeader(
          const ['№', 'Nomi', "Bo'lim", 'Netto, kg', 'Holat', 'Amallar'],
          flex,
        ),
        for (var i = 0; i < materials.length; i++) ...[
          if (i > 0) const Divider(height: 1, color: AppColors.border),
          _tableRow(
            [
              _cell(_text(materials[i]['line_no'])),
              _cell(_text(materials[i]['name'])),
              _cell(_text(materials[i]['section'])),
              _cell(_text(materials[i]['net_kg'])),
              _linkedBadge(_asInt(materials[i]['raw_material_id']) != null),
              _materialActions(materials[i]),
            ],
            flex,
          ),
        ],
      ],
    );
  }

  Widget _materialActions(Map<String, dynamic> material) {
    final linked = _asInt(material['raw_material_id']) != null;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!linked)
          FilledButton.tonal(
            onPressed: _materialBusy ? null : () => _openLinkMaterial(material),
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              minimumSize: const Size(0, 30),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: const Text("Bog'lash"),
          ),
        IconButton(
          tooltip: 'Tahrirlash',
          onPressed: _materialBusy ? null : () => _openMaterialDialog(material),
          icon: const Icon(Icons.edit_outlined, size: 18),
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints(),
          padding: const EdgeInsets.all(6),
        ),
        IconButton(
          tooltip: "O'chirish",
          onPressed:
              _materialBusy ? null : () => _confirmDeleteMaterial(material),
          icon: const Icon(
            Icons.delete_outline,
            size: 18,
            color: Color(0xFFDC2626),
          ),
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints(),
          padding: const EdgeInsets.all(6),
        ),
      ],
    );
  }

  Widget _productsTable(
    List<Map<String, dynamic>> products,
    List<Map<String, dynamic>> lines,
  ) {
    final lineNames = <int, String>{};
    for (final line in lines) {
      final id = _asInt(line['id']);
      if (id != null) {
        lineNames[id] = _text(line['line_name']);
      }
    }
    const flex = [3, 3];
    return Column(
      children: [
        _tableHeader(const ['Shtrixkod', 'Qator'], flex),
        for (var i = 0; i < products.length; i++) ...[
          if (i > 0) const Divider(height: 1, color: AppColors.border),
          _tableRow(
            [
              _cell(_text(products[i]['product_barcode'])),
              _cell(_lineLabel(products[i]['line_id'], lineNames)),
            ],
            flex,
          ),
        ],
      ],
    );
  }

  Widget _tableHeader(List<String> labels, List<int> flex) {
    return Container(
      color: const Color(0xFFF8FAFC),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              flex: flex[i],
              child: Text(
                labels[i],
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _tableRow(List<Widget> cells, List<int> flex) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      child: Row(
        children: [
          for (var i = 0; i < cells.length; i++)
            Expanded(flex: flex[i], child: cells[i]),
        ],
      ),
    );
  }

  Widget _cell(String text) {
    return Text(
      text.isEmpty ? '-' : text,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(color: AppColors.text, fontSize: 12),
    );
  }

  String _lineLabel(dynamic lineId, Map<int, String> lineNames) {
    final id = _asInt(lineId);
    if (id == null) return "Qatorga bog'lanmagan";
    final name = lineNames[id];
    if (name == null || name.isEmpty) return '-';
    return name;
  }

  Widget _linkedBadge(bool linked) {
    final color = linked ? const Color(0xFF16A34A) : const Color(0xFFD97706);
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          linked ? "Bog'langan" : "Bog'lanmagan",
          style: TextStyle(
            color: color,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _statusBadge(PermitStatus status) {
    final color = _statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            _statusLabel(status),
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyRow(String text) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Text(
        text,
        style: const TextStyle(color: AppColors.secondaryText, fontSize: 13),
      ),
    );
  }
}

String _text(dynamic value) => value == null ? '' : value.toString();

String? _nullText(dynamic value) {
  final text = _text(value).trim();
  return text.isEmpty ? null : text;
}

double? _asDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '');
}

int? _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}

String _dateText(dynamic value) {
  final text = fmtDate(value);
  return text.isEmpty ? '-' : text;
}

String _contractsText(dynamic value) {
  if (value is List) {
    return value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .join(', ');
  }
  return _text(value);
}

List<Map<String, dynamic>> _list(dynamic value) {
  if (value is! List) return const [];
  return value
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList();
}

String _statusLabel(PermitStatus status) {
  switch (status) {
    case PermitStatus.expired:
      return 'Muddati tugagan';
    case PermitStatus.soon:
      return 'Tez tugaydi';
    case PermitStatus.active:
      return 'Faol';
    case PermitStatus.unknown:
      return "Sana yo'q";
  }
}

Color _statusColor(PermitStatus status) {
  switch (status) {
    case PermitStatus.expired:
      return const Color(0xFFDC2626);
    case PermitStatus.soon:
      return const Color(0xFFD97706);
    case PermitStatus.active:
      return const Color(0xFF16A34A);
    case PermitStatus.unknown:
      return const Color(0xFF94A3B8);
  }
}
