import 'package:flutter/material.dart';
import '../models/order.dart';
import '../models/partner.dart';
import '../models/product.dart';
import '../models/product_category.dart';
import '../services/excel_service.dart';
import '../services/api_service.dart';
import '../core/api_error_message.dart';
import '../widgets/order_result_tile.dart';
import '../widgets/product_form_dialog.dart';

class OrderScreen extends StatefulWidget {
  const OrderScreen({super.key});

  @override
  State<OrderScreen> createState() => _OrderScreenState();
}

class _OrderScreenState extends State<OrderScreen> {
  final ApiService _api = ApiService();
  bool _isLoading = false;
  String _status = 'Excel fayl tanlang';
  List<Map<String, dynamic>> _results = [];
  List<Map<String, dynamic>> _expenseResults = [];
  List<OrderLine> _orderLines = [];
  List<int> _skippedRows = [];
  List<ProductCategory>? _categories;
  OrderModel? _currentOrder;
  String? _orderExpenseDate;

  static const Color _primary = Color(0xFF1565C0);

  Future<void> _showOrderDialog() async {
    final orderNumCtrl = TextEditingController();
    final certificationCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    int? selectedPartnerId;
    bool isSaving = false;
    bool useNow = true;
    final now = DateTime.now();
    String selectedDate = now.toIso8601String().substring(0, 10);

    List<PartnerModel> partners;
    try {
      partners = await _api.getPartners();
    } catch (e) {
      _showMsg('Hamkorlarni yuklashda xato: $e', isError: true);
      return;
    }
    if (!mounted) return;
    if (partners.isEmpty) {
      _showMsg("Avval Hamkorlar bo'limidan hamkor qo'shing", isError: true);
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('Yangi buyurtma',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          content: SizedBox(
            width: 400,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextFormField(
                    controller: orderNumCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Buyurtma raqami *',
                      hintText: 'Nr 138',
                      border: OutlineInputBorder(), isDense: true,
                    ),
                    validator: (v) => v == null || v.isEmpty ? 'Majburiy' : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Hamkor (Firma) *',
                      border: OutlineInputBorder(), isDense: true,
                    ),
                    items: partners.map((p) => DropdownMenuItem(
                      value: p.id,
                      child: Text(p.firmaNomi, overflow: TextOverflow.ellipsis),
                    )).toList(),
                    onChanged: (v) => setS(() => selectedPartnerId = v),
                    validator: (v) => v == null ? 'Majburiy' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: certificationCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Sertifikatsiya raqami',
                      border: OutlineInputBorder(), isDense: true,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Buyurtma ketgan sana',
                          style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Row(children: [
                        Checkbox(
                          value: useNow,
                          onChanged: (v) => setS(() => useNow = v ?? true),
                          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        const Text('Hozirgi vaqt', style: TextStyle(fontSize: 13)),
                      ]),
                      if (!useNow) ...[
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: DateTime.tryParse(selectedDate) ?? DateTime.now(),
                              firstDate: DateTime(2024),
                              lastDate: DateTime.now(),
                            );
                            if (picked != null) {
                              setS(() => selectedDate = picked.toIso8601String().substring(0, 10));
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              border: Border.all(color: _primary),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(children: [
                              const Icon(Icons.calendar_today, size: 16, color: _primary),
                              const SizedBox(width: 8),
                              Text(selectedDate,
                                  style: const TextStyle(fontSize: 14, color: _primary, fontWeight: FontWeight.w600)),
                            ]),
                          ),
                        ),
                      ],
                    ]),
                  ),
                ]),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Bekor')),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: _primary, foregroundColor: Colors.white),
              onPressed: isSaving ? null : () async {
                if (!formKey.currentState!.validate()) return;
                setS(() => isSaving = true);
                try {
                  final expDate = useNow ? null : selectedDate;
                  final order = await _api.createOrder({
                    'order_number': orderNumCtrl.text.trim(),
                    'partner_id': selectedPartnerId,
                    'certification_number':
                        certificationCtrl.text.trim().isEmpty ? null : certificationCtrl.text.trim(),
                    'order_date': useNow ? null : selectedDate,
                  });
                  final selectedPartner = partners.firstWhere((p) => p.id == selectedPartnerId);
                  final enrichedOrder = OrderModel(
                    id: order.id,
                    orderNumber: order.orderNumber,
                    partnerId: order.partnerId,
                    certificationNumber: order.certificationNumber,
                    firmaNomi: selectedPartner.firmaNomi,
                    davlati: selectedPartner.davlati,
                    orderDate: order.orderDate,
                    createdAt: order.createdAt,
                    totalItems: order.totalItems,
                    foundItems: order.foundItems,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  setState(() {
                    _currentOrder = enrichedOrder;
                    _orderExpenseDate = expDate;
                    _results = [];
                    _expenseResults = [];
                    _status = 'Excel fayl tanlang';
                  });
                  _showMsg('Buyurtma yaratildi: ${order.orderNumber}');
                } catch (e) {
                  setS(() => isSaving = false);
                  _showMsg('Xato: $e', isError: true);
                }
              },
              child: isSaving
                  ? const SizedBox(width: 16, height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Yaratish'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _uploadExcel() async {
    if (_currentOrder == null) {
      _showMsg('Avval buyurtma yarating!', isError: true);
      _showOrderDialog();
      return;
    }
    final file = await ExcelService.pickExcelFile();
    if (file == null) return;

    setState(() {
      _isLoading = true;
      _status = "Fayl o'qilmoqda...";
      _results = [];
      _expenseResults = [];
      _orderLines = [];
      _skippedRows = [];
    });

    try {
      final parsed = await ExcelService.readOrderLinesDetailed(file);
      final orderLines = parsed.lines;
      final barcodes = orderLines.map((l) => l.barcode).toList();
      setState(() {
        _orderLines = orderLines;
        _skippedRows = parsed.skippedRows;
        _status = "${barcodes.length} ta shtrix kod...";
      });

      final response = await _api.checkBarcodes(barcodes);
      final results = List<Map<String, dynamic>>.from(response['results']);

      final qtyMap = {for (var l in orderLines) l.barcode: l.quantity};
      final items = results.map((r) => {
        'barcode': r['barcode'],
        'product_name': r['found'] == true ? ((r['product'] as Map)['name'] ?? '') : '',
        'quantity': qtyMap[r['barcode']] ?? 0,
        'price_usd': r['found'] == true ? (r['product'] as Map)['price_usd'] : null,
        'found': r['found'],
      }).toList();

      for (var r in results) {
        r['quantity'] = qtyMap[r['barcode']] ?? 0;
      }

      await _api.saveOrderItems(_currentOrder!.id, items);

      final expResult = await _api.calculateOrderExpensesWithDate(
        _currentOrder!.id,
        expenseDate: _orderExpenseDate,
      );

      List<Map<String, dynamic>> expenses = [];
      try {
        final report = await _api.getOrderExpenseReport(_currentOrder!.id);
        expenses = List<Map<String, dynamic>>.from(report['materials'] ?? []);
      } catch (_) {}

      setState(() {
        _results = results;
        _expenseResults = expenses;
        _status = 'Topildi: ${response['found']} | Topilmadi: ${response['not_found']}';
        _isLoading = false;
      });
      _showMsg("Saqlandi ✅ | Siryo chiqimi: ${expResult['expense_records']} ta");
      final seen = <String>{};
      for (final warning in ApiErrorMessage.warnings(expResult)) {
        if (seen.add(warning)) {
          _showMsg(warning);
        }
      }
    } catch (e) {
      setState(() { _status = 'Xatolik: $e'; _isLoading = false; });
      if (e is ApiException) {
        _showMsg(e.toString(), isError: true);
      }
    }
  }

  Future<void> _recheckBarcodes() async {
    if (_orderLines.isEmpty) return;
    setState(() => _isLoading = true);
    try {
      final barcodes = _orderLines.map((l) => l.barcode).toList();
      final response = await _api.checkBarcodes(barcodes);
      final results = List<Map<String, dynamic>>.from(response['results']);
      final qtyMap = {for (var l in _orderLines) l.barcode: l.quantity};
      for (var r in results) {
        r['quantity'] = qtyMap[r['barcode']] ?? 0;
      }
      if (!mounted) return;
      setState(() {
        _results = results;
        _status = 'Topildi: ${response['found']} | Topilmadi: ${response['not_found']}';
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _status = 'Xatolik: $e';
      });
      _showMsg('Xato: $e', isError: true);
    }
  }

  Future<List<ProductCategory>?> _ensureCategories() async {
    if (_categories != null) return _categories;
    try {
      final categories = await _api.getCategoryTree();
      _categories = categories;
      return categories;
    } catch (e) {
      _showMsg('Toifalarni yuklashda xato: $e', isError: true);
      return null;
    }
  }

  String _excelName(String? barcode) {
    for (final line in _orderLines) {
      if (line.barcode == barcode) return line.name;
    }
    return '';
  }

  Future<void> _addNewProduct(Map<String, dynamic> item) async {
    final categories = await _ensureCategories();
    if (categories == null || !mounted) return;
    final barcode = item['barcode']?.toString() ?? '';
    final qtyRaw = item['quantity'];
    final quantity = qtyRaw is num
        ? qtyRaw.toInt()
        : int.tryParse(qtyRaw?.toString() ?? '') ?? 0;
    final saved = await showProductFormDialog(
      context,
      api: _api,
      categories: categories,
      initialBarcode: barcode,
      initialName: _excelName(barcode),
      orderQuantity: quantity,
    );
    if (saved == true) {
      _showMsg("Mahsulot qo'shildi");
      await _recheckBarcodes();
    }
  }

  Future<void> _fixExistingProduct(Map<String, dynamic> item) async {
    final barcode = item['barcode']?.toString() ?? '';
    final product = await _showProductSearchDialog(_excelName(barcode));
    if (product == null || !mounted) return;
    final categories = await _ensureCategories();
    if (categories == null || !mounted) return;
    final saved = await showProductFormDialog(
      context,
      api: _api,
      categories: categories,
      product: product,
      warnOnBarcodeChange: true,
    );
    if (saved == true) {
      _showMsg('Mahsulot yangilandi');
      await _recheckBarcodes();
    }
  }

  Future<Product?> _showProductSearchDialog(String initialQuery) async {
    final searchCtrl = TextEditingController(text: initialQuery);
    List<Product> results = [];
    bool loading = false;
    String? error;
    bool dialogClosed = false;

    Future<void> search(StateSetter setS) async {
      setS(() {
        loading = true;
        error = null;
      });
      try {
        final list = await _api.getProducts(search: searchCtrl.text.trim());
        if (dialogClosed) return;
        setS(() {
          results = list;
          loading = false;
        });
      } catch (e) {
        if (dialogClosed) return;
        setS(() {
          loading = false;
          error = 'Xato: $e';
        });
      }
    }

    if (initialQuery.trim().isNotEmpty) {
      try {
        results = await _api.getProducts(search: initialQuery.trim());
      } catch (e) {
        error = 'Xato: $e';
      }
    }
    if (!mounted) return null;

    try {
      return await showDialog<Product>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setS) => AlertDialog(
            title: const Text('Mavjud mahsulotni tuzatish',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            content: SizedBox(
              width: 560,
              height: 420,
              child: Column(children: [
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: searchCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nom yoki shtrix kod',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onSubmitted: (_) => search(setS),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: _primary,
                        foregroundColor: Colors.white),
                    onPressed: loading ? null : () => search(setS),
                    child: const Text('Qidirish'),
                  ),
                ]),
                const SizedBox(height: 10),
                Expanded(
                  child: loading
                      ? const Center(child: CircularProgressIndicator())
                      : error != null
                          ? Center(child: Text(error!))
                          : results.isEmpty
                              ? Center(
                                  child: Text(searchCtrl.text.trim().isEmpty
                                      ? 'Nom yoki shtrix kod kiriting'
                                      : 'Mahsulot topilmadi'))
                              : ListView.separated(
                                  itemCount: results.length,
                                  separatorBuilder: (_, _) =>
                                      const Divider(height: 1),
                                  itemBuilder: (_, i) {
                                    final p = results[i];
                                    return ListTile(
                                      dense: true,
                                      title: Text(p.name),
                                      subtitle:
                                          Text('Shtrix kod: ${p.barcode}'),
                                      trailing:
                                          const Icon(Icons.chevron_right),
                                      onTap: () => Navigator.pop(ctx, p),
                                    );
                                  },
                                ),
                ),
              ]),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Bekor')),
            ],
          ),
        ),
      );
    } finally {
      dialogClosed = true;
    }
  }

  void _showMsg(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? Colors.red : Colors.green,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        backgroundColor: _primary,
        foregroundColor: Colors.white,
        title: const Text('Buyurtma'),
        actions: [
          if (_currentOrder != null)
            IconButton(
              icon: const Icon(Icons.close),
              tooltip: 'Yopish',
              onPressed: () => setState(() {
                _currentOrder = null;
                _results = [];
                _expenseResults = [];
                _orderLines = [];
                _skippedRows = [];
                _orderExpenseDate = null;
                _status = 'Excel fayl tanlang';
              }),
            ),
        ],
      ),
      body: Column(children: [
        if (_currentOrder == null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: _primary, foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 48),
              ),
              onPressed: _showOrderDialog,
              icon: const Icon(Icons.add_box_outlined),
              label: const Text('Yangi buyurtma yaratish'),
            ),
          )
        else
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _primary.withValues(alpha: 0.3)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.assignment, color: _primary, size: 20),
                const SizedBox(width: 8),
                Text('Buyurtma ${_currentOrder!.orderNumber}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                const Spacer(),
                if (_orderExpenseDate != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: Colors.orange.shade200),
                    ),
                    child: Text(_orderExpenseDate!,
                        style: TextStyle(fontSize: 11, color: Colors.orange.shade700, fontWeight: FontWeight.w600)),
                  ),
              ]),
              const SizedBox(height: 4),
              Text('Firma: ${_currentOrder!.firmaNomi ?? '-'}', style: const TextStyle(fontSize: 13)),
              if ((_currentOrder!.davlati ?? '').isNotEmpty)
                Text('Davlat: ${_currentOrder!.davlati}', style: const TextStyle(fontSize: 13)),
              if ((_currentOrder!.certificationNumber ?? '').isNotEmpty)
                Text('Sertifikat: ${_currentOrder!.certificationNumber}', style: const TextStyle(fontSize: 13)),
            ]),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: _currentOrder != null ? Colors.green.shade600 : Colors.grey,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 44),
            ),
            onPressed: _isLoading ? null : _uploadExcel,
            icon: const Icon(Icons.upload_file),
            label: const Text('Excel yuklash'),
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(_status, style: TextStyle(fontSize: 13, color: Colors.grey[700])),
        ),
        const SizedBox(height: 4),
        if (_skippedRows.isNotEmpty)
          Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.amber.shade300),
            ),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.warning_amber_rounded,
                  color: Colors.amber.shade800, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  "${_skippedRows.length} ta qator o'qilmadi (qatorlar: ${_skippedRows.join(', ')})",
                  style: TextStyle(fontSize: 12, color: Colors.amber.shade900),
                ),
              ),
            ]),
          ),
        if (_expenseResults.isNotEmpty)
          Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.orange.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.orange.shade200),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.science, color: Colors.orange.shade700, size: 18),
                const SizedBox(width: 6),
                Text('Siryo chiqimi',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.orange.shade700)),
              ]),
              const SizedBox(height: 8),
              ..._expenseResults.map((mat) {
                final totalKg = double.tryParse(mat['total_kg'].toString()) ?? 0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(children: [
                    Expanded(child: Text(
                      "${mat['material_name']} (${mat['material_code'] ?? '-'})",
                      style: const TextStyle(fontSize: 12),
                    )),
                    Text('${totalKg.toStringAsFixed(3)} kg',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.orange.shade800)),
                  ]),
                );
              }),
            ]),
          ),
        if (_isLoading)
          const Expanded(child: Center(child: CircularProgressIndicator()))
        else if (_results.isNotEmpty)
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
              itemCount: _results.length,
              itemBuilder: (ctx, i) {
                final item = _results[i];
                return OrderResultTile(
                  item: item,
                  onAddNewProduct: () => _addNewProduct(item),
                  onFixExistingProduct: () => _fixExistingProduct(item),
                );
              },
            ),
          )
        else
          Expanded(
            child: Center(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(Icons.upload_file_outlined, size: 60, color: Colors.grey[300]),
                const SizedBox(height: 12),
                Text('Excel faylni yuklang',
                    style: TextStyle(color: Colors.grey[400], fontSize: 15)),
              ]),
            ),
          ),
      ]),
    );
  }
}
