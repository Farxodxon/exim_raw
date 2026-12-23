// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../core/api_error_message.dart';
import '../core/bulk_result.dart';
import '../core/number_format.dart';
import '../core/permit_header_form.dart';
import '../core/permit_lines.dart';
import '../core/permit_materials_view.dart';
import '../core/permit_status.dart';
import '../i18n/app_lang.dart';
import '../i18n/translate.dart';
import '../models/product.dart';
import '../services/api_service.dart';
import '../theme/app_palette.dart';
import '../utils/date_format.dart';
import '../widgets/app_card.dart';
import '../widgets/permit_material_dialog.dart';
import '../widgets/raw_material_picker.dart';

String _fill(String text, List<String> args) {
  var out = text;
  for (var i = 0; i < args.length; i++) {
    out = out.replaceAll('{$i}', args[i]);
  }
  return out;
}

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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lang = LangController.instance;
    lang.removeListener(_onLangChanged);
    lang.addListener(_onLangChanged);
  }

  void _onLangChanged() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    LangController.instance.removeListener(_onLangChanged);
    super.dispose();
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
      _showError(_fill(context.t('permits.detail.msg.error'), [message]));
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
      _showError(
        _fill(context.t('permits.detail.msg.error'),
            [ApiErrorMessage.exceptionFromError(e).message]),
      );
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
      _showError(
        _fill(context.t('permits.detail.msg.error'),
            [ApiErrorMessage.exceptionFromError(e).message]),
      );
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
      _showError(context.t('permits.detail.material.id_missing'));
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
      if (!mounted) return;
      _showError(
        _fill(context.t('permits.detail.msg.error'),
            [ApiErrorMessage.exceptionFromError(e).message]),
      );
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
      builder: (ctx) => ListenableBuilder(
        listenable: LangController.instance,
        builder: (dctx, _) => AlertDialog(
          title: Text(dctx.t('permits.detail.delete.title')),
          content: Text(
            _fill(dctx.t('permits.detail.delete.material_message'), [name]),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dctx, false),
              child: Text(dctx.t('action.cancel')),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: context.palette.danger,
                foregroundColor: context.palette.surface,
              ),
              onPressed: () => Navigator.pop(dctx, true),
              child: Text(dctx.t('action.delete')),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _materialBusy = true);
    try {
      await _api.deletePermitMaterial(widget.permitId, materialId);
      await _load(showLoader: false);
    } catch (e) {
      if (!mounted) return;
      _showError(
        _fill(context.t('permits.detail.msg.error'),
            [ApiErrorMessage.exceptionFromError(e).message]),
      );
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
      final lineName = _text(line['line_name']);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => ListenableBuilder(
          listenable: LangController.instance,
          builder: (dctx, _) => AlertDialog(
            title: Text(dctx.t('permits.detail.delete.title')),
            content: Text(
              _lineDeleteMessage(dctx, lineName, linkedProducts),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dctx, false),
                child: Text(dctx.t('action.cancel')),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.palette.danger,
                  foregroundColor: context.palette.surface,
                ),
                onPressed: () => Navigator.pop(dctx, true),
                child: Text(dctx.t('action.delete')),
              ),
            ],
          ),
        ),
      );
      if (confirmed != true || !mounted) return;

      await _api.deletePermitLine(widget.permitId, lineId);
      await _load(showLoader: false);
    } catch (e) {
      if (!mounted) return;
      _showError(
        _fill(context.t('permits.detail.msg.error'),
            [ApiErrorMessage.exceptionFromError(e).message]),
      );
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
      builder: (ctx) => ListenableBuilder(
        listenable: LangController.instance,
        builder: (dctx, _) => AlertDialog(
          title: Text(dctx.t('permits.detail.bulk.title')),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _fill(dctx.t('permits.detail.bulk.summary'),
                    ['${result.added}', '${result.failed}']),
                style: TextStyle(
                  color: context.palette.primaryText,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (result.errors.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  dctx.t('permits.detail.bulk.errors'),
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
              onPressed: () => Navigator.pop(dctx),
              child: Text(dctx.t('action.close')),
            ),
          ],
        ),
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
        builder: (ctx) => ListenableBuilder(
          listenable: LangController.instance,
          builder: (dctx, _) => AlertDialog(
            title: Text(dctx.t('permits.detail.delete.product_title')),
            content: Text(
              label.isEmpty
                  ? dctx.t('permits.detail.delete.product_message_empty')
                  : _fill(dctx.t('permits.detail.delete.product_message'),
                      [label]),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dctx, false),
                child: Text(dctx.t('action.cancel')),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.palette.danger,
                  foregroundColor: context.palette.surface,
                ),
                onPressed: () => Navigator.pop(dctx, true),
                child: Text(dctx.t('action.delete')),
              ),
            ],
          ),
        ),
      );
      if (confirmed != true || !mounted) return;

      await _api.deletePermitProduct(widget.permitId, productId);
      await _load(showLoader: false);
    } catch (e) {
      if (!mounted) return;
      _showError(
        _fill(context.t('permits.detail.msg.error'),
            [ApiErrorMessage.exceptionFromError(e).message]),
      );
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
              ? context.t('permits.detail.title')
              : _fill(
                  context.t('permits.detail.title_number'),
                  [_text(permit['permit_number'])],
                ),
        ),
        actions: [
          IconButton(
            tooltip: context.t('permits.detail.tooltip.refresh'),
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
          Text(
            _error == null
                ? context.t('permits.detail.error.generic')
                : _fill(context.t('permits.detail.msg.error'), [_error!]),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _load,
            child: Text(context.t('permits.detail.action.retry')),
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
          title: context.t('permits.detail.section.lines'),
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
            child: Text(context.t('permits.detail.action.add_line')),
          ),
          child: lines.isEmpty
              ? _emptyRow(context.t('permits.detail.empty.lines'))
              : _linesTable(lines),
        ),
        const SizedBox(height: 16),
        _section(
          title: context.t('permits.detail.section.materials'),
          count: materials.length,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _fill(
                  context.t('permits.detail.materials.unlinked'),
                  ['$unlinkedCount', '${materials.length}'],
                ),
                style: TextStyle(
                  color: context.palette.secondaryText,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 10),
              FilterChip(
                label: Text(context.t('permits.detail.materials.only_unlinked')),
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
                child: Text(context.t('permits.detail.action.add_line')),
              ),
            ],
          ),
          child: visibleMaterials.isEmpty
              ? _emptyRow(
                  _onlyUnlinked
                      ? context.t('permits.detail.empty.unlinked_materials')
                      : context.t('permits.detail.empty.materials'),
                )
              : _materialsTable(visibleMaterials),
        ),
        const SizedBox(height: 16),
        _section(
          title: context.t('permits.detail.section.products'),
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
            child: Text(context.t('permits.detail.action.add_product')),
          ),
          child: products.isEmpty
              ? _emptyRow(context.t('permits.detail.empty.products'))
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
                  _fill(
                    context.t('permits.detail.title_number'),
                    [_text(permit['permit_number'])],
                  ),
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
                label: Text(context.t('permits.detail.action.edit')),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 24,
            runSpacing: 10,
            children: [
              _info(
                context.t('permits.detail.info.date'),
                _dateText(permit['permit_date']),
              ),
              _info(
                context.t('permits.detail.info.valid_until'),
                _dateText(permit['valid_until']),
              ),
              if (contracts.isNotEmpty)
                _info(context.t('permits.detail.info.contracts'), contracts),
              if (notes.isNotEmpty)
                _info(context.t('permits.detail.info.notes'), notes),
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
          [
            context.t('permits.detail.field.name'),
            context.t('permits.detail.field.tnved'),
            context.t('permits.detail.field.qty'),
            context.t('permits.detail.field.net_kg'),
            context.t('permits.detail.field.usd'),
            context.t('permits.detail.column.actions'),
          ],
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
          tooltip: context.t('permits.detail.action.edit'),
          onPressed: _lineBusy ? null : () => _openLineDialog(line),
          icon: const Icon(Icons.edit_outlined, size: 18),
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints(),
          padding: const EdgeInsets.all(6),
        ),
        IconButton(
          tooltip: context.t('action.delete'),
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
          [
            '№',
            context.t('permits.detail.field.name'),
            context.t('permits.detail.column.section'),
            context.t('permits.detail.field.net_kg'),
            context.t('permits.detail.column.status'),
            context.t('permits.detail.column.actions'),
          ],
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
            child: Text(context.t('permits.detail.action.link')),
          ),
        IconButton(
          tooltip: context.t('permits.detail.action.edit'),
          onPressed: _materialBusy ? null : () => _openMaterialDialog(material),
          icon: const Icon(Icons.edit_outlined, size: 18),
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints(),
          padding: const EdgeInsets.all(6),
        ),
        IconButton(
          tooltip: context.t('action.delete'),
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
          [
            context.t('permits.detail.column.barcode'),
            context.t('permits.detail.field.name'),
            context.t('permits.detail.field.tnved'),
            context.t('permits.detail.field.line'),
            context.t('permits.detail.column.actions'),
          ],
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
      message: context.t('permits.detail.tooltip.tnved_invalid'),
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
          tooltip: context.t('permits.detail.action.change_line'),
          onPressed: _productBusy ? null : () => _openEditProduct(product),
          icon: const Icon(Icons.edit_outlined, size: 18),
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints(),
          padding: const EdgeInsets.all(6),
        ),
        IconButton(
          tooltip: context.t('action.delete'),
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
    if (id == null) return context.t('permits.detail.label.line_unlinked');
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
          linked
              ? context.t('permits.detail.badge.linked')
              : context.t('permits.detail.badge.unlinked'),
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
            _statusLabel(status, context),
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
    return ListenableBuilder(
      listenable: LangController.instance,
      builder: (context, _) => AlertDialog(
        title: Text(context.t('permits.detail.header.title')),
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
                  decoration: InputDecoration(
                    labelText: context.t('permits.detail.header.number'),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  validator: (value) {
                    final error = validatePermitNumber(value);
                    if (error == null) return null;
                    return context
                        .t('permits.detail.validation.number_required');
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _permitDateCtrl,
                  enabled: !_saving,
                  decoration: InputDecoration(
                    labelText: context.t('permits.detail.header.date'),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  validator: (value) {
                    final error = validatePermitDate(value);
                    if (error == null) return null;
                    final text = (value ?? '').trim();
                    return context.t(
                      text.isEmpty
                          ? 'permits.detail.validation.date_required'
                          : 'permits.detail.validation.date_invalid',
                    );
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _validUntilCtrl,
                  enabled: !_saving,
                  decoration: InputDecoration(
                    labelText:
                        context.t('permits.detail.header.valid_until'),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  validator: (value) {
                    final error =
                        validateValidUntil(value, _permitDateCtrl.text);
                    if (error == null) return null;
                    if (validateValidUntil(value, null) != null) {
                      return context.t(
                        'permits.detail.validation.valid_until_invalid',
                      );
                    }
                    return context.t(
                      'permits.detail.validation.valid_until_before',
                    );
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _contractsCtrl,
                  enabled: !_saving,
                  decoration: InputDecoration(
                    labelText: context.t('permits.detail.info.contracts'),
                    helperText:
                        context.t('permits.detail.header.contracts_hint'),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesCtrl,
                  enabled: !_saving,
                  minLines: 2,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: context.t('permits.detail.info.notes'),
                    border: const OutlineInputBorder(),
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
                : Text(context.t('action.save')),
          ),
        ],
      ),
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
    return ListenableBuilder(
      listenable: LangController.instance,
      builder: (context, _) => AlertDialog(
        title: Text(
          _editing
              ? context.t('permits.detail.line.title_edit')
              : context.t('permits.detail.line.title_new'),
        ),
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
                  decoration: InputDecoration(
                    labelText:
                        context.t('permits.detail.field.name_required'),
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return context.t('permits.validation.required');
                    }
                    return null;
                  },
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
                        controller: _qtyCtrl,
                        enabled: !_saving,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: context.t('permits.detail.field.qty'),
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                        validator: (value) =>
                            _validateQtyPcs(context, value),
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
                        decoration: InputDecoration(
                          labelText:
                              context.t('permits.detail.field.net_kg'),
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                        validator: (value) =>
                            _validateNonNegativeNumber(context, value),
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
                            _validateNonNegativeNumber(context, value),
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
    return ListenableBuilder(
      listenable: LangController.instance,
      builder: (context, _) => AlertDialog(
        title: Text(context.t('permits.detail.product_picker.title')),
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
              decoration: InputDecoration(
                hintText: context.t('permits.detail.product_picker.search'),
                prefixIcon: const Icon(Icons.search, size: 20),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 300,
              child: visible.isEmpty
                  ? Center(
                      child: Text(
                        context.t('permits.detail.product_picker.not_found'),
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
                                ? _fill(
                                    context.t(
                                      'permits.detail.product_picker.already_added',
                                    ),
                                    [
                                      product.barcode,
                                      _tnvedText(product.tnved),
                                    ],
                                  )
                                : _fill(
                                    context.t(
                                      'permits.detail.product_picker.subtitle',
                                    ),
                                    [
                                      product.barcode,
                                      _tnvedText(product.tnved),
                                    ],
                                  ),
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              initialValue: _lineChoice,
              decoration: InputDecoration(
                labelText: context.t('permits.detail.field.line'),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              items: _lineDropdownItems(context, widget.lines),
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _lineChoice = value ?? 0),
            ),
            const SizedBox(height: 4),
            Text(
              context.t('permits.detail.product_picker.line_hint'),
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
            child: Text(context.t('action.cancel')),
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
                : Text(
                    _fill(
                      context.t('permits.detail.product_picker.submit'),
                      ['${_selected.length}'],
                    ),
                  ),
          ),
        ],
      ),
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
      setState(
        () => _errorText =
            context.t('permits.detail.product_line.id_missing'),
      );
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
    return ListenableBuilder(
      listenable: LangController.instance,
      builder: (context, _) => AlertDialog(
        title: Text(context.t('permits.detail.product_line.title')),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _fill(
                context.t('permits.detail.product_line.barcode'),
                [_text(widget.product['product_barcode'])],
              ),
              style: TextStyle(
                color: context.palette.secondaryText,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _lineChoice,
              decoration: InputDecoration(
                labelText: context.t('permits.detail.field.line'),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
              items: _lineDropdownItems(context, widget.lines),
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
                : Text(context.t('action.save')),
          ),
        ],
      ),
    );
  }
}

List<DropdownMenuItem<int>> _lineDropdownItems(
  BuildContext context,
  List<Map<String, dynamic>> lines,
) {
  final items = <DropdownMenuItem<int>>[
    DropdownMenuItem<int>(
      value: 0,
      child: Text(context.t('permits.detail.label.line_unlinked')),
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

String? _validateQtyPcs(BuildContext context, String? value) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return null;
  final parsed = int.tryParse(text);
  if (parsed == null || parsed < 0) {
    return context.t('permits.detail.validation.qty_pcs');
  }
  return null;
}

String? _validateNonNegativeNumber(BuildContext context, String? value) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return null;
  final parsed = double.tryParse(text);
  if (parsed == null || !parsed.isFinite || parsed < 0) {
    return context.t('permits.detail.validation.non_negative');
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

String _lineDeleteMessage(
  BuildContext context,
  String lineName,
  int linkedProducts,
) {
  final name = lineName.trim();
  if (name.isEmpty) {
    return linkedProducts <= 0
        ? context.t('permits.detail.delete.line_message_plain')
        : _fill(
            context.t('permits.detail.delete.line_linked_plain'),
            ['$linkedProducts'],
          );
  }
  return linkedProducts <= 0
      ? _fill(context.t('permits.detail.delete.line_message'), [name])
      : _fill(
          context.t('permits.detail.delete.line_linked'),
          [name, '$linkedProducts'],
        );
}

String _statusLabel(PermitStatus status, BuildContext context) {
  switch (status) {
    case PermitStatus.expired:
      return context.t('permits.status.expired');
    case PermitStatus.soon:
      return context.t('permits.status.soon');
    case PermitStatus.active:
      return context.t('permits.status.active');
    case PermitStatus.unknown:
      return context.t('permits.status.unknown');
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
