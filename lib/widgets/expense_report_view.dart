import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../core/api_error_message.dart';
import '../i18n/translate.dart';
import '../theme/app_palette.dart';

double expenseReportDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

List<Map<String, dynamic>> expenseMaterialsFromReport(
  Map<String, dynamic> report,
) {
  final raw = report['materials'];
  if (raw is! List) return [];
  return raw
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList();
}

List<Map<String, dynamic>> _sortedMaterials(
  List<Map<String, dynamic>> materials,
) {
  final withExpense = <Map<String, dynamic>>[];
  final withoutExpense = <Map<String, dynamic>>[];
  for (final material in materials) {
    if (expenseReportDouble(material['total_kg']) != 0) {
      withExpense.add(material);
    } else {
      withoutExpense.add(material);
    }
  }
  return [...withExpense, ...withoutExpense];
}

String _fill(String text, List<String> args) {
  var out = text;
  for (var i = 0; i < args.length; i++) {
    out = out.replaceAll('{$i}', args[i]);
  }
  return out;
}

class ExpenseReportView extends StatelessWidget {
  final List<Map<String, dynamic>> materials;
  final VoidCallback? onCalculate;

  const ExpenseReportView({
    super.key,
    required this.materials,
    this.onCalculate,
  });

  @override
  Widget build(BuildContext context) {
    if (materials.isEmpty) {
      return _EmptyExpenseReport(onCalculate: onCalculate);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final material in _sortedMaterials(materials))
          _ExpenseMaterialTile(material: material),
      ],
    );
  }
}

class _EmptyExpenseReport extends StatelessWidget {
  final VoidCallback? onCalculate;

  const _EmptyExpenseReport({this.onCalculate});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: context.palette.border),
      ),
      child: Column(
        children: [
          Icon(Icons.science_outlined, size: 34, color: context.palette.muted),
          const SizedBox(height: 8),
          Text(
            context.t('history.expense.not_calculated'),
            style: TextStyle(fontSize: 13, color: context.palette.secondaryText),
          ),
          if (onCalculate != null) ...[
            const SizedBox(height: 10),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: context.palette.brand,
                foregroundColor: context.palette.surface,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              ),
              onPressed: onCalculate,
              icon: const Icon(Icons.calculate, size: 16),
              label: Text(context.t('history.expense.calculate'),
                  style: const TextStyle(fontSize: 12)),
            ),
          ],
        ],
      ),
    );
  }
}

class _ExpenseMaterialTile extends StatelessWidget {
  final Map<String, dynamic> material;

  const _ExpenseMaterialTile({required this.material});

  @override
  Widget build(BuildContext context) {
    final name = material['material_name']?.toString() ?? '-';
    final code = material['material_code']?.toString() ?? '-';
    final totalKg = expenseReportDouble(material['total_kg']);
    final isZero = totalKg == 0;
    final rawItems = material['items'];
    final items = rawItems is List
        ? rawItems
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];

    final tile = Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isZero
              ? context.palette.border
              : context.palette.warning.withValues(alpha: 0.25),
        ),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 12),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        shape: const Border(),
        collapsedShape: const Border(),
        title: Row(
          children: [
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: isZero ? context.palette.secondaryText : context.palette.primaryText,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${totalKg.toStringAsFixed(3)} kg',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: isZero ? context.palette.muted : context.palette.warning,
              ),
            ),
          ],
        ),
        subtitle: Text(
          _fill(context.t('history.expense.code'), [code]),
          style: TextStyle(fontSize: 11, color: context.palette.muted),
        ),
        children: items.isEmpty
            ? <Widget>[
                Padding(
                  padding: EdgeInsets.only(bottom: 6),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      context.t('history.expense.no_distribution'),
                      style: TextStyle(fontSize: 11, color: context.palette.muted),
                    ),
                  ),
                ),
              ]
            : items
                .map<Widget>((item) => _ExpenseProductRow(item: item))
                .toList(),
      ),
    );

    return isZero ? Opacity(opacity: 0.55, child: tile) : tile;
  }
}

class _ExpenseProductRow extends StatelessWidget {
  final Map<String, dynamic> item;

  const _ExpenseProductRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final name = item['product_name']?.toString() ??
        context.t('history.expense.unknown_product');
    final barcode = item['product_barcode']?.toString() ?? '-';
    final quantity = expenseReportDouble(item['product_qty']);
    final quantityKg = expenseReportDouble(item['quantity_kg']);
    final grams = expenseReportDouble(item['grams_per_unit']);
    final quantityText = quantity == quantity.roundToDouble()
        ? quantity.toStringAsFixed(0)
        : quantity.toStringAsFixed(1);

    return Container(
      margin: const EdgeInsets.only(bottom: 5),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: context.palette.surfaceVariant.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _fill(context.t('history.expense.barcode'), [barcode]),
                  style: TextStyle(fontSize: 10, color: context.palette.muted),
                ),
                if (grams > 0)
                  Text(
                    _fill(context.t('history.expense.grams_per_unit'),
                        [grams.toStringAsFixed(1)]),
                    style: TextStyle(fontSize: 10, color: context.palette.muted),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _fill(context.t('history.quantity'), [quantityText]),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: context.palette.brand,
                ),
              ),
              Text(
                '${quantityKg.toStringAsFixed(3)} kg',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: context.palette.warning,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<Map<String, dynamic>?> showExpenseCalculationDialog(
  BuildContext context, {
  required ApiService api,
  required int orderId,
  required String orderNumber,
  required String defaultDate,
  int? totalItems,
  int? foundItems,
  required void Function(String text, {bool err}) onMessage,
}) async {
  final dateCtrl = TextEditingController(text: defaultDate);
  bool calculating = false;

  final result = await showDialog<Map<String, dynamic>>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        title: Text(
          _fill(ctx.t('history.expense.dialog_title'), [orderNumber]),
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              ctx.t('history.expense.dialog_description'),
              style: TextStyle(fontSize: 12, color: context.palette.secondaryText),
            ),
            const SizedBox(height: 14),
            InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: ctx,
                  initialDate:
                      DateTime.tryParse(dateCtrl.text) ?? DateTime.now(),
                  firstDate: DateTime(2024),
                  lastDate: DateTime.now(),
                );
                if (picked != null) {
                  setS(
                    () => dateCtrl.text =
                        picked.toIso8601String().substring(0, 10),
                  );
                }
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                decoration: BoxDecoration(
                  border: Border.all(color: context.palette.brand),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.calendar_today, size: 18, color: context.palette.brand),
                    const SizedBox(width: 10),
                    Text(
                      dateCtrl.text,
                      style: TextStyle(
                        fontSize: 15,
                        color: context.palette.brand,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: context.palette.chipBlue.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 14, color: context.palette.chipBlue),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _fill(ctx.t('history.expense.dialog_stats'),
                          ['${totalItems ?? 0}', '${foundItems ?? 0}']),
                      style: TextStyle(fontSize: 11, color: context.palette.chipBlue),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.t('action.cancel')),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: context.palette.warning,
              foregroundColor: context.palette.surface,
            ),
            onPressed: calculating
                ? null
                : () async {
                    setS(() => calculating = true);
                    final calculatedText = ctx.t('history.expense.calculated');
                    final errorText = ctx.t('history.error');
                    try {
                      final result = await api.calculateOrderExpensesWithDate(
                        orderId,
                        expenseDate: dateCtrl.text,
                      );
                      if (ctx.mounted) Navigator.pop(ctx, result);
                      onMessage(_fill(calculatedText,
                          ['${result['expense_records']}']));
                      final seen = <String>{};
                      for (final warning in ApiErrorMessage.warnings(result)) {
                        if (seen.add(warning)) {
                          onMessage(warning);
                        }
                      }
                    } catch (e) {
                      setS(() => calculating = false);
                      onMessage(
                          _fill(errorText, [ApiErrorMessage.exceptionFromError(e).message]), err: true);
                    }
                  },
            icon: calculating
                ? SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: context.palette.surface,
                    ),
                  )
                : const Icon(Icons.calculate, size: 16),
            label: Text(ctx.t('history.expense.calculate')),
          ),
        ],
      ),
    ),
  );

  dateCtrl.dispose();
  return result;
}

Future<void> showExpenseReportSheet(
  BuildContext context, {
  required String orderNumber,
  required List<Map<String, dynamic>> materials,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    // keep: shaffof fon (pastki oyna o'z fonini chizadi)
    backgroundColor: Colors.transparent,
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      minChildSize: 0.35,
      maxChildSize: 0.92,
      builder: (ctx, scrollController) => Container(
        decoration: BoxDecoration(
          color: context.palette.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        ),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: 10, bottom: 8),
              decoration: BoxDecoration(
                color: context.palette.muted,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
              child: Row(
                children: [
                  Icon(
                    Icons.science_outlined,
                    color: context.palette.brand,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _fill(ctx.t('history.expense.sheet_title'), [orderNumber]),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: ctx.t('action.close'),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                children: [ExpenseReportView(materials: materials)],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
