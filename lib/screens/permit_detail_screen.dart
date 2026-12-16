// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../core/api_error_message.dart';
import '../core/permit_status.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/date_format.dart';
import '../widgets/app_card.dart';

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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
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
    final visibleMaterials = _onlyUnlinked
        ? materials
            .where((item) => _asInt(item['raw_material_id']) == null)
            .toList()
        : materials;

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
          trailing: FilterChip(
            label: const Text("Bog'lanmaganlar"),
            selected: _onlyUnlinked,
            onSelected: (value) => setState(() => _onlyUnlinked = value),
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
    const flex = [1, 3, 2, 2, 2];
    return Column(
      children: [
        _tableHeader(
          const ['№', 'Nomi', "Bo'lim", 'Netto, kg', 'Holat'],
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
            ],
            flex,
          ),
        ],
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
