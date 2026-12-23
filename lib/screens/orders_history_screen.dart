import 'package:flutter/material.dart';
import '../models/order.dart';
import '../core/app_shell_controller.dart';
import '../core/api_error_message.dart';
import '../i18n/app_lang.dart';
import '../i18n/translate.dart';
import 'combined_documents_screen.dart';
import '../services/api_service.dart';
import '../theme/app_palette.dart';
import '../widgets/app_motion.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/confirm_delete_dialog.dart';
import '../widgets/expense_report_view.dart';

String _fill(String text, List<String> args) {
  var out = text;
  for (var i = 0; i < args.length; i++) {
    out = out.replaceAll('{$i}', args[i]);
  }
  return out;
}

class OrdersHistoryScreen extends StatefulWidget {
  const OrdersHistoryScreen({super.key});

  @override
  State<OrdersHistoryScreen> createState() => _OrdersHistoryScreenState();
}

class _OrdersHistoryScreenState extends State<OrdersHistoryScreen> {
  final ApiService _api = ApiService();
  List<OrderModel> _orders = [];
  bool _isLoading = true;
  bool _ordersLoaded = false;
  AppShellController? _shellController;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = AppShellControllerScope.maybeOf(context);
    if (!identical(controller, _shellController)) {
      _shellController?.unregister('history');
      _shellController = controller;
    }
    final lang = LangController.instance;
    lang.removeListener(_onLangChanged);
    lang.addListener(_onLangChanged);
    _updatePageChrome();
  }

  void _updatePageChrome() {
    _shellController?.update(
      'history',
      PageChrome(
        title: context.t('nav.history'),
        count: _ordersLoaded ? _orders.length : null,
        onRefresh: _load,
      ),
    );
  }

  @override
  void dispose() {
    LangController.instance.removeListener(_onLangChanged);
    _shellController?.unregister('history');
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final orders = await _api.getOrders();
      if (mounted) {
        setState(() {
          _orders = orders;
          _isLoading = false;
          _ordersLoaded = true;
        });
        _updatePageChrome();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _msgKey('history.error',
            args: [ApiErrorMessage.exceptionFromError(e).message], err: true);
      }
    }
  }

  void _msg(String text, {bool err = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(text), backgroundColor: err ? context.palette.danger : context.palette.success));
  }

  void _msgKey(String key, {List<String> args = const [], bool err = false}) {
    _msg(_fill(context.t(key), args), err: err);
  }

  void _onLangChanged() {
    if (!mounted) return;
    setState(() {});
    _updatePageChrome();
  }

  Future<void> _confirmDelete(OrderModel o) async {
    final confirmed = await showConfirmDeleteDialog(
      context: context,
      title: context.t('action.delete'),
      children: [
        Text(_fill(context.t('history.delete.message'), [o.orderNumber])),
      ],
      warningText: context.t('history.delete.warning'),
      confirmText: context.t('action.delete'),
      cancelText: context.t('history.delete.cancel'),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _api.deleteOrder(o.id);
      if (!mounted) return;
      _load();
    } catch (e) {
      _msgKey('history.error',
          args: [ApiErrorMessage.exceptionFromError(e).message], err: true);
    }
  }

  Future<void> _showCalculateDialog(OrderModel o) async {
    final refDate = o.orderDate ?? o.createdAt;
    final defaultDate = (refDate != null && refDate.length >= 10)
        ? refDate.substring(0, 10)
        : DateTime.now().toIso8601String().substring(0, 10);

    final result = await showExpenseCalculationDialog(
      context,
      api: _api,
      orderId: o.id,
      orderNumber: o.orderNumber,
      defaultDate: defaultDate,
      totalItems: o.totalItems,
      foundItems: o.foundItems,
      onMessage: _msg,
    );
    if (result == null || !mounted) return;

    try {
      final report = await _api.getOrderExpenseReport(o.id);
      final materials = expenseMaterialsFromReport(report);
      if (!mounted) return;
      await showExpenseReportSheet(
        context,
        orderNumber: o.orderNumber,
        materials: materials,
      );
    } catch (e) {
      _msgKey('history.error',
          args: [ApiErrorMessage.exceptionFromError(e).message], err: true);
    }
  }

  void _showDetail(OrderModel o) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: o.id)));
  }

  @override
  Widget build(BuildContext context) {
    return _isLoading
          ? const SkeletonList()
          : _orders.isEmpty
              ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.receipt_long_outlined, size: 60, color: context.palette.muted),
                  const SizedBox(height: 12),
                  Text(context.t('history.empty'),
                      style: TextStyle(color: context.palette.muted)),
                ]))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _orders.length,
                    itemBuilder: (ctx, i) {
                      final o = _orders[i];
                      final total = o.totalItems ?? 0;
                      final found = o.foundItems ?? 0;
                      final orderRefDate = o.orderDate ?? o.createdAt;
                      final dateStr = (orderRefDate != null && orderRefDate.length >= 10)
                          ? orderRefDate.substring(0, 10) : '';
                      return FadeSlideIn(index: i, child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: context.palette.surface, borderRadius: BorderRadius.circular(12),
                          // keep: shaffof qora soya
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 6)],
                        ),
                        child: Column(children: [
                          ListTile(
                            onTap: () => _showDetail(o),
                            contentPadding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                            leading: CircleAvatar(
                              backgroundColor: context.palette.brand.withValues(alpha: 0.1),
                              child: Icon(Icons.assignment, color: context.palette.brand)),
                            title: Text(
                                _fill(context.t('history.order'), [o.orderNumber]),
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                            subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('${o.davlati ?? '-'} · ${o.firmaNomi ?? '-'}',
                                  style: const TextStyle(fontSize: 12)),
                              if ((o.certificationNumber ?? '').isNotEmpty)
                                Text(
                                    _fill(context.t('history.certificate'),
                                        ['${o.certificationNumber}']),
                                    style: TextStyle(fontSize: 11, color: context.palette.secondaryText)),
                              if (dateStr.isNotEmpty)
                                Text(_fill(context.t('history.date'), [dateStr]),
                                    style: TextStyle(fontSize: 11, color: context.palette.secondaryText)),
                              const SizedBox(height: 4),
                              Row(children: [
                                _badge(
                                    _fill(context.t('history.total'), ['$total']),
                                    context.palette.chipBlue),
                                const SizedBox(width: 6),
                                _badge(
                                    _fill(context.t('history.found'), ['$found']),
                                    context.palette.success),
                                if (total - found > 0) ...[
                                  const SizedBox(width: 6),
                                  _badge(
                                      _fill(context.t('history.not_found'),
                                          ['${total - found}']),
                                      context.palette.danger),
                                ],
                              ]),
                            ]),
                            isThreeLine: true,
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                            child: Row(children: [
                              Expanded(
                                child: TextButton.icon(
                                  onPressed: total > 0 ? () => _showCalculateDialog(o) : null,
                                  icon: const Icon(Icons.calculate, size: 16),
                                  label: Text(context.t('history.calculate_expenses'),
                                      style: const TextStyle(fontSize: 12)),
                                  style: TextButton.styleFrom(
                                    foregroundColor: context.palette.warning,
                                    padding: const EdgeInsets.symmetric(vertical: 4),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: TextButton.icon(
                                  onPressed: total > 0
                                      ? () => Navigator.push(
                                          context,
                                          MaterialPageRoute(builder: (_) => CombinedDocumentsScreen(orderId: o.id)),
                                        )
                                      : null,
                                  icon: const Icon(Icons.grid_on, size: 16),
                                  label: Text(context.t('history.documents'),
                                      style: const TextStyle(fontSize: 12)),
                                  style: TextButton.styleFrom(
                                    foregroundColor: context.palette.brand,
                                    padding: const EdgeInsets.symmetric(vertical: 4),
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: Icon(Icons.delete_outline, color: context.palette.danger, size: 20),
                                onPressed: () => _confirmDelete(o),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                              ),
                            ]),
                          ),
                        ]),
                      ));
                    },
                  ),
                );
  }

  Widget _badge(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)),
    child: Text(text, style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600)));
}

class OrderDetailScreen extends StatefulWidget {
  final int orderId;
  const OrderDetailScreen({super.key, required this.orderId});
  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  final ApiService _api = ApiService();
  Map<String, dynamic>? _order;
  bool _isLoading = true;
  bool _hideZeroQty = true;
  List<Map<String, dynamic>> _expenseMaterials = [];
  bool _expenseLoading = true;
  String? _expenseError;

  @override
  void initState() {
    super.initState();
    _load();
    _loadExpenseReport();
  }

  Widget _statItem(String label, String value) => Column(children: [
    Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: context.palette.brand)),
    const SizedBox(height: 2),
    Text(label, style: TextStyle(fontSize: 11, color: context.palette.secondaryText)),
  ]);

  Future<void> _load() async {
    try {
      final data = await _api.getOrderDetail(widget.orderId);
      if (mounted) setState(() { _order = data; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadExpenseReport() async {
    if (!mounted) return;
    setState(() {
      _expenseLoading = true;
      _expenseError = null;
    });
    try {
      final report = await _api.getOrderExpenseReport(widget.orderId);
      final materials = expenseMaterialsFromReport(report);
      if (mounted) {
        setState(() {
          _expenseMaterials = materials;
          _expenseLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _expenseError = ApiErrorMessage.exceptionFromError(e).message;
          _expenseLoading = false;
        });
      }
    }
  }

  void _msg(String text, {bool err = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(text), backgroundColor: err ? context.palette.danger : context.palette.success));
  }

  Future<void> _calculateExpenses() async {
    final order = _order;
    if (order == null) return;
    final refDate = (order['order_date'] ?? order['created_at'])?.toString();
    final defaultDate = (refDate != null && refDate.length >= 10)
        ? refDate.substring(0, 10)
        : DateTime.now().toIso8601String().substring(0, 10);
    final rawItems = order['items'];
    final List<dynamic> items = rawItems is List ? rawItems : const [];
    final foundItems = items.where((it) => it is Map && it['found'] == true).length;

    final result = await showExpenseCalculationDialog(
      context,
      api: _api,
      orderId: widget.orderId,
      orderNumber: (order['order_number'] ?? '').toString(),
      defaultDate: defaultDate,
      totalItems: items.length,
      foundItems: foundItems,
      onMessage: _msg,
    );
    if (result != null && mounted) {
      await _loadExpenseReport();
    }
  }

  Widget _buildHeader() {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: context.palette.surface, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if ((_order!['order_date'] ?? '').toString().length >= 10)
          Text(_fill(context.t('history.date'),
              [_order!['order_date'].toString().substring(0, 10)])),
        Text(_fill(context.t('history.company'),
            ['${_order!['firma_nomi'] ?? '-'}'])),
        if ((_order!['davlati'] ?? '').toString().isNotEmpty)
          Text(_fill(context.t('history.country'), ['${_order!['davlati']}'])),
        if ((_order!['certification_number'] ?? '').toString().isNotEmpty)
          Text(_fill(context.t('history.certificate'),
              ['${_order!['certification_number']}'])),
        if ((_order!['shartnoma_raqami'] ?? '').toString().isNotEmpty)
          Text(_fill(context.t('history.contract'),
              ['${_order!['shartnoma_raqami']}'])),
      ]),
    );
  }

  Widget _buildStats() {
    final allItems = (_order!['items'] as List);
    final foundItems = allItems.where((it) => it['found'] == true).toList();
    final totalQty = foundItems.fold<int>(0, (s, it) => s + ((it['quantity'] ?? 0) as num).toInt());
    final totalSum = foundItems.fold<double>(0, (s, it) {
      final qty = ((it['quantity'] ?? 0) as num).toDouble();
      final price = it['price_usd'] != null ? double.tryParse(it['price_usd'].toString()) ?? 0 : 0.0;
      return s + qty * price;
    });
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: context.palette.brand.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(12)),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
        _statItem(context.t('history.stats.types'), '${foundItems.length}'),
        _statItem(context.t('history.stats.total_pieces'), '$totalQty'),
        _statItem(context.t('history.stats.amount'), '\$${totalSum.toStringAsFixed(2)}'),
      ]),
    );
  }

  Widget _buildExpenseSection() {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(color: context.palette.surface, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.science_outlined, size: 18, color: context.palette.brand),
          const SizedBox(width: 6),
          Text(context.t('history.expense.title'),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
          const Spacer(),
          if (_expenseLoading)
            const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
          else
            IconButton(
              icon: const Icon(Icons.refresh, size: 18),
              tooltip: context.t('header.refresh'),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: _loadExpenseReport,
            ),
        ]),
        const SizedBox(height: 8),
        if (_expenseLoading)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Center(
                child: Text(context.t('history.loading'),
                    style: TextStyle(fontSize: 12, color: context.palette.muted))),
          )
        else if (_expenseError != null)
          Column(children: [
            Text(context.t('history.expense.load_failed'),
                style: TextStyle(fontSize: 12, color: context.palette.danger)),
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: _loadExpenseReport,
              icon: const Icon(Icons.refresh, size: 16),
              label: Text(context.t('history.retry')),
            ),
          ])
        else
          ExpenseReportView(
            materials: _expenseMaterials,
            onCalculate: _calculateExpenses,
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        backgroundColor: context.palette.brand, foregroundColor: context.palette.surface,
        title: Text(_order != null
            ? _fill(context.t('history.order'), ['${_order!['order_number']}'])
            : context.t('history.loading')),
        actions: [
          IconButton(
            icon: Icon(_hideZeroQty ? Icons.visibility_off : Icons.visibility),
            onPressed: () => setState(() => _hideZeroQty = !_hideZeroQty),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _order == null
              ? Center(child: Text(context.t('history.detail_error')))
              : Builder(builder: (context) {
                  final allItems = (_order!['items'] as List);
                  final items = _hideZeroQty
                      ? allItems.where((it) => (it['quantity'] ?? 0) != 0).toList()
                      : allItems;
                  return CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Column(children: [
                          _buildHeader(),
                          _buildStats(),
                          _buildExpenseSection(),
                        ]),
                      ),
                      if (items.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.filter_alt_off, size: 50, color: context.palette.muted),
                                const SizedBox(height: 10),
                                Text(context.t('history.no_items'),
                                    style: TextStyle(color: context.palette.muted)),
                                TextButton(
                                  onPressed: () => setState(() => _hideZeroQty = false),
                                  child: Text(context.t('history.show_all')),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (ctx, i) {
                                final item = items[i];
                                final found = item['found'] == true;
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 5),
                                  decoration: BoxDecoration(
                                    color: context.palette.surface, borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: found
                                        ? context.palette.success.withValues(alpha: 0.3)
                                        : context.palette.danger.withValues(alpha: 0.3)),
                                  ),
                                  child: ListTile(
                                    dense: true,
                                    leading: Icon(found ? Icons.check_circle : Icons.cancel,
                                        color: found ? context.palette.success : context.palette.danger, size: 20),
                                    title: Text(item['barcode']?.toString() ?? '',
                                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                    subtitle: Text(item['product_name']?.toString() ??
                                        context.t('history.item_not_found'),
                                        style: const TextStyle(fontSize: 11), maxLines: 2, overflow: TextOverflow.ellipsis),
                                    trailing: (item['quantity'] != null && item['quantity'] != 0)
                                        ? Text(_fill(
                                            context.t('history.quantity'),
                                            ['${item['quantity']}']),
                                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.palette.secondaryText))
                                        : null,
                                  ),
                                );
                              },
                              childCount: items.length,
                            ),
                          ),
                        ),
                    ],
                  );
                }),
    );
  }
}
