// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../core/api_error_message.dart';
import '../core/bulk_result.dart';
import '../core/number_format.dart';
import '../core/permit_header_form.dart';
import '../core/permit_lines.dart';
import '../core/permit_materials_view.dart';
import '../core/permit_status.dart';
import '../models/product.dart';
import '../services/api_service.dart';
import '../theme/app_palette.dart';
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
  bool _lineBusy = false;
  bool _productBusy = false;
  bool _headerBusy = false;
  List<Map<String, dynamic>>? _rawMaterialsCatalog;
  List<Product>? _productsCatalog;
  Future<List<Product>?>? _productsRequest;

  @override
  void initState() {
    super.initState();
    _load();
    _ensureProducts();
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
      SnackBar(content: Text(message), backgroundColor: context.palette.danger),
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

  Future<List<Product>?> _ensureProducts() {
    final cached = _productsCatalog;
    if (cached != null) return Future.value(cached);
    return _productsRequest ??= _loadProducts();
  }

  Future<List<Product>?> _loadProducts() async {
    try {
      final products = await _api.getProducts();
      if (!mounted) return null;
      setState(() {
        _productsCatalog = products;
        _productsRequest = null;
      });
      return products;
    } catch (e) {
      _productsRequest = null;
      _showError(ApiErrorMessage.exceptionFromError(e).message);
      return null;
    }
  }

  Map<String, String> _productNames() {
    final names = <String, String>{};
    for (final product in _productsCatalog ?? const <Product>[]) {
      final barcode = product.barcode.trim();
      if (barcode.isNotEmpty) names[barcode] = product.name;
    }
    return names;
  }

  Map<String, Product> _productLookup() {
    final lookup = <String, Product>{};
    for (final product in _productsCatalog ?? const <Product>[]) {
      final barcode = product.barcode.trim();
      if (barcode.isNotEmpty) lookup[barcode] = product;
    }
    return lookup;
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

  Future<void> _openHeaderDialog() async {
    final permit = _permit;
    if (permit == null || _headerBusy) return;
    setState(() => _headerBusy = true);
    try {
      final saved = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _PermitHeaderDialog(
          api: _api,
          permitId: widget.permitId,
          permit: permit,
        ),
      );
      if (saved != true || !mounted) return;
      await _load(showLoader: false);
    } finally {
      if (mounted) setState(() => _headerBusy = false);
    }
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
              backgroundColor: context.palette.danger,
              foregroundColor: context.palette.surface,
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

  Future<void> _openLineDialog([Map<String, dynamic>? line]) async {
    if (_lineBusy) return;
    setState(() => _lineBusy = true);
    try {
      final saved = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _PermitLineDialog(
          api: _api,
          permitId: widget.permitId,
          line: line,
        ),
      );
      if (saved != true || !mounted) return;
      await _load(showLoader: false);
    } finally {
      if (mounted) setState(() => _lineBusy = false);
    }
  }

  Future<void> _confirmDeleteLine(Map<String, dynamic> line) async {
    if (_lineBusy) return;
    final lineId = _asInt(line['id']);
    if (lineId == null) return;

    setState(() => _lineBusy = true);
    try {
      final linkedProducts = countLinkedProducts(
        _list(_permit?['products']),
        lineId,
      );
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text("Qatorni o'chirish"),
          content: Text(
            lineDeleteMessage(_text(line['line_name']), linkedProducts),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Bekor'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: context.palette.danger,
                foregroundColor: context.palette.surface,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text("O'chirish"),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;

      await _api.deletePermitLine(widget.permitId, lineId);
      await _load(showLoader: false);
    } catch (e) {
      _showError(ApiErrorMessage.exceptionFromError(e).message);
    } finally {
      if (mounted) setState(() => _lineBusy = false);
    }
  }

  Future<void> _openAddProducts() async {
    if (_productBusy) return;
    setState(() => _productBusy = true);
    try {
      final catalog = await _ensureProducts();
      if (catalog == null || !mounted) return;

      final existingBarcodes = _list(_permit?['products'])
          .map((item) => _text(item['product_barcode']))
          .where((barcode) => barcode.isNotEmpty)
          .toSet();
      final result = await showDialog<BulkAddResult>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _ProductPickerDialog(
          api: _api,
          permitId: widget.permitId,
          products: catalog,
          existingBarcodes: existingBarcodes,
          lines: _list(_permit?['product_lines']),
        ),
      );
      if (result == null || !mounted) return;

      if (result.added > 0) {
        await _load(showLoader: false);
      }
      if (!mounted) return;
      await _showBulkResult(result);
    } finally {
      if (mounted) setState(() => _productBusy = false);
    }
  }

  Future<void> _showBulkResult(BulkAddResult result) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Qo'shish natijasi"),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                result.summary,
                style: TextStyle(
                  color: context.palette.primaryText,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (result.errors.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Xatolar:',
                  style: TextStyle(
                    color: context.palette.secondaryText,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 240),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final error in result.errors)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(
                              '${error.barcode} - ${error.message}',
                              style: TextStyle(
                                color: context.palette.danger,
                                fontSize: 12,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Yopish'),
          ),
        ],
      ),
    );
  }

  Future<void> _openEditProduct(Map<String, dynamic> product) async {
    if (_productBusy) return;
    setState(() => _productBusy = true);
    try {
      final saved = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _ProductLineDialog(
          api: _api,
          permitId: widget.permitId,
          product: product,
          lines: _list(_permit?['product_lines']),
        ),
      );
      if (saved != true || !mounted) return;
      await _load(showLoader: false);
    } finally {
      if (mounted) setState(() => _productBusy = false);
    }
  }

  Future<void> _confirmDeleteProduct(Map<String, dynamic> product) async {
    if (_productBusy) return;
    final productId = _asInt(product['id']);
    if (productId == null) return;

    setState(() => _productBusy = true);
    try {
      final barcode = _text(product['product_barcode']);
      final name = _productNames()[barcode] ?? '';
      final label = name.isEmpty ? barcode : '$name ($barcode)';
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text("Mahsulotni o'chirish"),
          content: Text(
            label.isEmpty ? "Mahsulot o'chiriladi." : "$label o'chiriladi.",
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Bekor'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: context.palette.danger,
                foregroundColor: context.palette.surface,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text("O'chirish"),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;

      await _api.deletePermitProduct(widget.permitId, productId);
      await _load(showLoader: false);
    } catch (e) {
      _showError(ApiErrorMessage.exceptionFromError(e).message);
    } finally {
      if (mounted) setState(() => _productBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final permit = _permit;
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        backgroundColor: context.palette.surface,
        foregroundColor: context.palette.primaryText,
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
          Icon(Icons.error_outline, size: 48, color: context.palette.danger),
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
    final materials = visiblePermitMaterials(_list(permit['materials']));
    final products = _list(permit['products']);
    final unlinkedCount = unlinkedMaterialCount(materials);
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
          trailing: FilledButton.tonal(
            onPressed: _lineBusy ? null : () => _openLineDialog(),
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
                "Bog'lanmagan: $unlinkedCount / ${materials.length}",
                style: TextStyle(
                  color: context.palette.secondaryText,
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
          trailing: FilledButton.tonal(
            onPressed: _productBusy ? null : _openAddProducts,
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: const Text('+ Mahsulot'),
          ),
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
                  style: TextStyle(
                    color: context.palette.primaryText,
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _statusBadge(status),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: _headerBusy ? null : _openHeaderDialog,
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Tahrirlash'),
              ),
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
          style: TextStyle(
            color: context.palette.secondaryText,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(color: context.palette.primaryText, fontSize: 13),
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
                  style: TextStyle(
                    color: context.palette.primaryText,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: context.palette.surfaceVariant,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      color: context.palette.accent,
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
          Divider(height: 1, color: context.palette.border),
          child,
        ],
      ),
    );
  }

  Widget _linesTable(List<Map<String, dynamic>> lines) {
    const flex = [3, 2, 1, 1, 1, 2];
    return Column(
      children: [
        _tableHeader(
          const ['Nomi', 'TN VED', 'Dona', 'Netto, kg', 'USD', 'Amallar'],
          flex,
        ),
        for (var i = 0; i < lines.length; i++) ...[
          if (i > 0) Divider(height: 1, color: context.palette.border),
          _tableRow(
            [
              _cell(_text(lines[i]['line_name'])),
              _cell(_text(lines[i]['tnved'])),
              _cell(formatQty(lines[i]['qty_pcs'])),
              _cell(formatQty(lines[i]['net_kg'])),
              _cell(formatUsd(lines[i]['value_usd'])),
              _lineActions(lines[i]),
            ],
            flex,
          ),
        ],
      ],
    );
  }

  Widget _lineActions(Map<String, dynamic> line) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Tahrirlash',
          onPressed: _lineBusy ? null : () => _openLineDialog(line),
          icon: const Icon(Icons.edit_outlined, size: 18),
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints(),
          padding: const EdgeInsets.all(6),
        ),
        IconButton(
          tooltip: "O'chirish",
          onPressed: _lineBusy ? null : () => _confirmDeleteLine(line),
          icon: Icon(
            Icons.delete_outline,
            size: 18,
            color: context.palette.danger,
          ),
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints(),
          padding: const EdgeInsets.all(6),
        ),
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
          if (i > 0) Divider(height: 1, color: context.palette.border),
          _tableRow(
            [
              _cell(_text(materials[i]['line_no'])),
              _cell(_text(materials[i]['name'])),
              _cell(_text(materials[i]['section'])),
              _cell(formatQty(materials[i]['net_kg'])),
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
          icon: Icon(
            Icons.delete_outline,
            size: 18,
            color: context.palette.danger,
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
    final catalog = _productLookup();
    const flex = [3, 4, 2, 2, 2];
    return Column(
      children: [
        _tableHeader(
          const ['Shtrixkod', 'Nomi', 'TN VED', 'Qator', 'Amallar'],
          flex,
        ),
        for (var i = 0; i < products.length; i++) ...[
          if (i > 0) Divider(height: 1, color: context.palette.border),
          _tableRow(
            _productCells(products[i], catalog, lineNames),
            flex,
          ),
        ],
      ],
    );
  }

  List<Widget> _productCells(
    Map<String, dynamic> product,
    Map<String, Product> catalog,
    Map<int, String> lineNames,
  ) {
    final barcode = _text(product['product_barcode']);
    final catalogProduct = catalog[barcode.trim()];
    return [
      _cell(barcode),
      _productNameCell(catalogProduct?.name ?? ''),
      _tnvedCell(catalogProduct?.tnved ?? ''),
      _cell(_lineLabel(product['line_id'], lineNames)),
      _productActions(product),
    ];
  }

  Widget _productNameCell(String name) {
    final text = name.trim();
    if (text.isEmpty) return _cell('');
    return Tooltip(
      message: text,
      child: Text(
        text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: context.palette.primaryText, fontSize: 12),
      ),
    );
  }

  Widget _tnvedCell(String tnved) {
    final value = tnved.trim();
    if (RegExp(r'^\d{10}$').hasMatch(value)) {
      return _cell(value);
    }
    return Tooltip(
      message: "TN VED noto'g'ri yoki kiritilmagan (10 xonali raqam)",
      child: Text(
        value.isEmpty ? '-' : value,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: context.palette.warning, fontSize: 12),
      ),
    );
  }

  Widget _productActions(Map<String, dynamic> product) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: "Qatorni o'zgartirish",
          onPressed: _productBusy ? null : () => _openEditProduct(product),
          icon: const Icon(Icons.edit_outlined, size: 18),
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints(),
          padding: const EdgeInsets.all(6),
        ),
        IconButton(
          tooltip: "O'chirish",
          onPressed:
              _productBusy ? null : () => _confirmDeleteProduct(product),
          icon: Icon(
            Icons.delete_outline,
            size: 18,
            color: context.palette.danger,
          ),
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints(),
          padding: const EdgeInsets.all(6),
        ),
      ],
    );
  }

  Widget _tableHeader(List<String> labels, List<int> flex) {
    return Container(
      color: context.palette.surfaceVariant,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              flex: flex[i],
              child: Text(
                labels[i],
                style: TextStyle(
                  color: context.palette.secondaryText,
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
      style: TextStyle(color: context.palette.primaryText, fontSize: 12),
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
    final color = linked ? context.palette.success : context.palette.warning;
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
    final color = _statusColor(status, context.palette);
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
        style: TextStyle(color: context.palette.secondaryText, fontSize: 13),
      ),
    );
  }
}

class _PermitHeaderDialog extends StatefulWidget {
  final ApiService api;
  final int permitId;
  final Map<String, dynamic> permit;

  const _PermitHeaderDialog({
    required this.api,
    required this.permitId,
    required this.permit,
  });

  @override
  State<_PermitHeaderDialog> createState() => _PermitHeaderDialogState();
}

class _PermitHeaderDialogState extends State<_PermitHeaderDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _numberCtrl;
  late final TextEditingController _permitDateCtrl;
  late final TextEditingController _validUntilCtrl;
  late final TextEditingController _contractsCtrl;
  late final TextEditingController _notesCtrl;
  bool _saving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final permit = widget.permit;
    _numberCtrl = TextEditingController(text: _text(permit['permit_number']));
    _permitDateCtrl = TextEditingController(
      text: _isoDateInput(permit['permit_date']),
    );
    _validUntilCtrl = TextEditingController(
      text: _isoDateInput(permit['valid_until']),
    );
    _contractsCtrl = TextEditingController(
      text: _contractsText(permit['contract_ids']),
    );
    _notesCtrl = TextEditingController(text: _text(permit['notes']));
  }

  @override
  void dispose() {
    _numberCtrl.dispose();
    _permitDateCtrl.dispose();
    _validUntilCtrl.dispose();
    _contractsCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final permitDate = _permitDateCtrl.text.trim();
    final validUntil = _validUntilCtrl.text.trim();
    final notes = _notesCtrl.text.trim();
    final fields = <String, dynamic>{
      'permit_number': _numberCtrl.text.trim(),
      'permit_date': permitDate,
      'valid_until': validUntil.isEmpty ? null : validUntil,
      'contract_ids': parseContractIds(_contractsCtrl.text),
      'notes': notes.isEmpty ? null : notes,
    };

    setState(() {
      _saving = true;
      _errorText = null;
    });

    try {
      await widget.api.updatePermit(widget.permitId, fields);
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
    return AlertDialog(
      title: const Text('Sarlavhani tahrirlash'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _numberCtrl,
                  enabled: !_saving,
                  decoration: const InputDecoration(
                    labelText: 'Ruxsatnoma raqami *',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  validator: validatePermitNumber,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _permitDateCtrl,
                  enabled: !_saving,
                  decoration: const InputDecoration(
                    labelText: 'Sana (YYYY-MM-DD) *',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  validator: validatePermitDate,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _validUntilCtrl,
                  enabled: !_saving,
                  decoration: const InputDecoration(
                    labelText: 'Amal qilish muddati (YYYY-MM-DD)',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  validator: (value) =>
                      validateValidUntil(value, _permitDateCtrl.text),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _contractsCtrl,
                  enabled: !_saving,
                  decoration: const InputDecoration(
                    labelText: 'Shartnomalar',
                    helperText: "Vergul bilan ajratilgan ro'yxat",
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesCtrl,
                  enabled: !_saving,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Izoh',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 12),
                  Container(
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
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Bekor'),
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
              : const Text('Saqlash'),
        ),
      ],
    );
  }
}

class _PermitLineDialog extends StatefulWidget {
  final ApiService api;
  final int permitId;
  final Map<String, dynamic>? line;

  const _PermitLineDialog({
    required this.api,
    required this.permitId,
    required this.line,
  });

  @override
  State<_PermitLineDialog> createState() => _PermitLineDialogState();
}

class _PermitLineDialogState extends State<_PermitLineDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _tnvedCtrl;
  late final TextEditingController _qtyCtrl;
  late final TextEditingController _netKgCtrl;
  late final TextEditingController _valueUsdCtrl;
  bool _saving = false;
  String? _errorText;

  bool get _editing => widget.line != null;

  @override
  void initState() {
    super.initState();
    final line = widget.line;
    _nameCtrl = TextEditingController(
      text: line == null ? '' : _text(line['line_name']),
    );
    _tnvedCtrl = TextEditingController(
      text: line == null ? '' : _text(line['tnved']),
    );
    _qtyCtrl = TextEditingController(
      text: line == null ? '' : _text(line['qty_pcs']),
    );
    _netKgCtrl = TextEditingController(
      text: line == null ? '' : _text(line['net_kg']),
    );
    _valueUsdCtrl = TextEditingController(
      text: line == null ? '' : _text(line['value_usd']),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _tnvedCtrl.dispose();
    _qtyCtrl.dispose();
    _netKgCtrl.dispose();
    _valueUsdCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _saving = true;
      _errorText = null;
    });

    final payload = <String, dynamic>{
      'line_name': _nameCtrl.text.trim(),
      'tnved': _trimOrNull(_tnvedCtrl.text),
      'qty_pcs': _parseIntOrNull(_qtyCtrl.text),
      'net_kg': _parseDoubleOrNull(_netKgCtrl.text),
      'value_usd': _parseDoubleOrNull(_valueUsdCtrl.text),
    };

    try {
      if (_editing) {
        final lineId = _asInt(widget.line!['id']);
        if (lineId == null) {
          throw const FormatException('line id');
        }
        await widget.api.updatePermitLine(widget.permitId, lineId, payload);
      } else {
        await widget.api.addPermitLine(widget.permitId, payload);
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
    return AlertDialog(
      title: Text(_editing ? 'Qatorni tahrirlash' : 'Yangi qator'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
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
                        controller: _qtyCtrl,
                        enabled: !_saving,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Dona',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        validator: _validateQtyPcs,
                      ),
                    ),
                    const SizedBox(width: 10),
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
                        validator: _validateNonNegativeNumber,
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
                        validator: _validateNonNegativeNumber,
                      ),
                    ),
                  ],
                ),
                if (_errorText != null) ...[
                  const SizedBox(height: 12),
                  Container(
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
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Bekor'),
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
              : Text(_editing ? 'Saqlash' : "Qo'shish"),
        ),
      ],
    );
  }
}

class _ProductPickerDialog extends StatefulWidget {
  final ApiService api;
  final int permitId;
  final List<Product> products;
  final Set<String> existingBarcodes;
  final List<Map<String, dynamic>> lines;

  const _ProductPickerDialog({
    required this.api,
    required this.permitId,
    required this.products,
    required this.existingBarcodes,
    required this.lines,
  });

  @override
  State<_ProductPickerDialog> createState() => _ProductPickerDialogState();
}

class _ProductPickerDialogState extends State<_ProductPickerDialog> {
  late final TextEditingController _searchCtrl;
  final Set<String> _selected = <String>{};
  int _lineChoice = 0;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Product> _visibleProducts() {
    final query = _searchCtrl.text.trim().toLowerCase();
    if (query.isEmpty) return widget.products;
    return widget.products.where((product) {
      final name = product.name.toLowerCase();
      final barcode = product.barcode.toLowerCase();
      return name.contains(query) || barcode.contains(query);
    }).toList();
  }

  void _toggle(Product product, bool? value) {
    if (widget.existingBarcodes.contains(product.barcode)) return;
    setState(() {
      if (value == true) {
        _selected.add(product.barcode);
      } else {
        _selected.remove(product.barcode);
      }
    });
  }

  Future<void> _submit() async {
    if (_saving || _selected.isEmpty) return;
    setState(() => _saving = true);
    final lineId = _lineChoice == 0 ? null : _lineChoice;
    final results = <BulkAddItemResult>[];
    for (final product in widget.products) {
      if (!_selected.contains(product.barcode)) continue;
      try {
        await widget.api.addPermitProduct(widget.permitId, {
          'product_barcode': product.barcode,
          'line_id': lineId,
        });
        results.add(BulkAddItemResult.success(product.barcode));
      } catch (e) {
        results.add(
          BulkAddItemResult.failure(
            product.barcode,
            ApiErrorMessage.exceptionFromError(e).message,
          ),
        );
      }
    }
    if (!mounted) return;
    Navigator.pop(context, summarizeBulkAdd(results));
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleProducts();
    return AlertDialog(
      title: const Text("Mahsulot qo'shish"),
      content: SizedBox(
        width: 560,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _searchCtrl,
              enabled: !_saving,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: "Nom yoki shtrixkod bo'yicha qidirish",
                prefixIcon: Icon(Icons.search, size: 20),
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 300,
              child: visible.isEmpty
                  ? Center(
                      child: Text(
                        'Mahsulot topilmadi',
                        style: TextStyle(
                          color: context.palette.secondaryText,
                          fontSize: 13,
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: visible.length,
                      itemBuilder: (context, index) {
                        final product = visible[index];
                        final existing = widget.existingBarcodes
                            .contains(product.barcode);
                        return CheckboxListTile(
                          dense: true,
                          controlAffinity: ListTileControlAffinity.leading,
                          value:
                              existing || _selected.contains(product.barcode),
                          onChanged: existing || _saving
                              ? null
                              : (value) => _toggle(product, value),
                          title: Text(
                            product.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            existing
                                ? "${product.barcode} - allaqachon "
                                    "qo'shilgan, TN VED: "
                                    "${_tnvedText(product.tnved)}"
                                : "${product.barcode} - TN VED: "
                                    "${_tnvedText(product.tnved)}",
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              initialValue: _lineChoice,
              decoration: const InputDecoration(
                labelText: 'Qator',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: _lineDropdownItems(widget.lines),
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _lineChoice = value ?? 0),
            ),
            const SizedBox(height: 4),
            Text(
              "Qator tanlanmasa, mahsulot qatorsiz qo'shiladi",
              style: TextStyle(
                color: context.palette.secondaryText,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Bekor'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: context.palette.accent,
            foregroundColor: context.palette.onAccent,
          ),
          onPressed: _saving || _selected.isEmpty ? null : _submit,
          child: _saving
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: context.palette.onAccent,
                  ),
                )
              : Text("Qo'shish (${_selected.length})"),
        ),
      ],
    );
  }
}

class _ProductLineDialog extends StatefulWidget {
  final ApiService api;
  final int permitId;
  final Map<String, dynamic> product;
  final List<Map<String, dynamic>> lines;

  const _ProductLineDialog({
    required this.api,
    required this.permitId,
    required this.product,
    required this.lines,
  });

  @override
  State<_ProductLineDialog> createState() => _ProductLineDialogState();
}

class _ProductLineDialogState extends State<_ProductLineDialog> {
  late int _lineChoice;
  bool _saving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final current = _asInt(widget.product['line_id']);
    _lineChoice = current != null && _hasLine(widget.lines, current)
        ? current
        : 0;
  }

  Future<void> _submit() async {
    if (_saving) return;
    final productId = _asInt(widget.product['id']);
    if (productId == null) {
      setState(() => _errorText = 'Mahsulot ID topilmadi');
      return;
    }

    setState(() {
      _saving = true;
      _errorText = null;
    });

    try {
      await widget.api.updatePermitProduct(widget.permitId, productId, {
        'product_barcode': _text(widget.product['product_barcode']),
        'line_id': _lineChoice == 0 ? null : _lineChoice,
      });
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
    return AlertDialog(
      title: const Text("Mahsulot qatorini o'zgartirish"),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Shtrixkod: ${_text(widget.product['product_barcode'])}',
              style: TextStyle(
                color: context.palette.secondaryText,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _lineChoice,
              decoration: const InputDecoration(
                labelText: 'Qator',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              items: _lineDropdownItems(widget.lines),
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _lineChoice = value ?? 0),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 12),
              Container(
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
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Bekor'),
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
              : const Text('Saqlash'),
        ),
      ],
    );
  }
}

List<DropdownMenuItem<int>> _lineDropdownItems(
  List<Map<String, dynamic>> lines,
) {
  final items = <DropdownMenuItem<int>>[
    const DropdownMenuItem<int>(
      value: 0,
      child: Text("Qatorga bog'lanmagan"),
    ),
  ];
  for (final line in lines) {
    final id = _asInt(line['id']);
    if (id == null || id <= 0) continue;
    items.add(
      DropdownMenuItem<int>(
        value: id,
        child: Text(
          _text(line['line_name']),
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
  return items;
}

bool _hasLine(List<Map<String, dynamic>> lines, int lineId) {
  for (final line in lines) {
    if (_asInt(line['id']) == lineId) return true;
  }
  return false;
}

String? _validateQtyPcs(String? value) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return null;
  final parsed = int.tryParse(text);
  if (parsed == null || parsed < 0) return '0 yoki undan katta butun son';
  return null;
}

String? _validateNonNegativeNumber(String? value) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return null;
  final parsed = double.tryParse(text);
  if (parsed == null || !parsed.isFinite || parsed < 0) {
    return '0 yoki undan katta son';
  }
  return null;
}

String? _trimOrNull(String value) {
  final text = value.trim();
  return text.isEmpty ? null : text;
}

int? _parseIntOrNull(String value) {
  final text = value.trim();
  if (text.isEmpty) return null;
  return int.tryParse(text);
}

double? _parseDoubleOrNull(String value) {
  final text = value.trim();
  if (text.isEmpty) return null;
  final parsed = double.tryParse(text);
  return parsed != null && parsed.isFinite ? parsed : null;
}

String _text(dynamic value) => value == null ? '' : value.toString();

String _tnvedText(String? value) {
  final text = (value ?? '').trim();
  return text.isEmpty ? '-' : text;
}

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

String _isoDateInput(dynamic value) {
  final text = _text(value).trim();
  if (text.isEmpty) return '';
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})').firstMatch(text);
  if (match != null) {
    return '${match.group(1)}-${match.group(2)}-${match.group(3)}';
  }
  return text;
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

Color _statusColor(PermitStatus status, AppPalette palette) {
  switch (status) {
    case PermitStatus.expired:
      return palette.danger;
    case PermitStatus.soon:
      return palette.warning;
    case PermitStatus.active:
      return palette.success;
    case PermitStatus.unknown:
      return palette.muted;
  }
}
