import 'package:flutter/material.dart';
import '../i18n/app_lang.dart';
import '../i18n/translate.dart';
import '../theme/app_palette.dart';

class LinkedProductCard extends StatelessWidget {
  final Map<String, dynamic> product;
  final double width;
  final Future<void> Function(double grams)? onEdit;
  final Future<void> Function()? onDelete;

  const LinkedProductCard({
    super.key,
    required this.product,
    this.width = 260,
    this.onEdit,
    this.onDelete,
  });

  Future<void> _showEditDialog(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    final current = product['grams_per_unit']?.toString() ?? '';
    double? value;
    final result = await showDialog<double>(
      context: context,
      builder: (ctx) => ListenableBuilder(
        listenable: LangController.instance,
        builder: (ctx, _) => AlertDialog(
        title: Text(ctx.t('materials.link.edit_title'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Form(
          key: formKey,
          child: TextFormField(
            initialValue: current,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: ctx.t('materials.attach.grams'),
              border: const OutlineInputBorder(),
              isDense: true,
              suffixText: 'g',
            ),
            validator: (v) {
              final n =
                  double.tryParse((v ?? '').trim().replaceAll(',', '.'));
              if (n == null || !n.isFinite || n <= 0) {
                return ctx.t('materials.validation.positive_number');
              }
              return null;
            },
            onSaved: (v) => value =
                double.tryParse((v ?? '').trim().replaceAll(',', '.')),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(ctx.t('action.cancel'))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: context.palette.accent,
              foregroundColor: context.palette.onAccent,
            ),
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              formKey.currentState!.save();
              Navigator.pop(ctx, value);
            },
            child: Text(ctx.t('action.save')),
          ),
        ],
      ),
      ),
    );
    if (result != null) await onEdit?.call(result);
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final barcode = product['product_barcode']?.toString() ?? '';
    final name = product['product_name']?.toString() ?? context.t('materials.link.unknown');
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => ListenableBuilder(
        listenable: LangController.instance,
        builder: (ctx, _) => AlertDialog(
        title: Text(ctx.t('materials.link.delete_title'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text(barcode.isEmpty ? name : '$barcode - $name'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ctx.t('action.cancel'))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: context.palette.danger,
              foregroundColor: context.palette.onAccent,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.t('action.delete')),
          ),
        ],
      ),
      ),
    );
    if (confirmed == true) await onDelete?.call();
  }

  @override
  Widget build(BuildContext context) {
    final active = product['is_active'] == true;
    final rawActiveFrom = product['active_from']?.toString() ?? '';
    final activeFrom = rawActiveFrom.length >= 10
        ? rawActiveFrom.substring(0, 10)
        : rawActiveFrom;
    final barcode = product['product_barcode']?.toString() ?? '';
    final name = product['product_name']?.toString() ?? context.t('materials.link.unknown');
    final grams = product['grams_per_unit']?.toString() ?? '-';

    return Container(
      width: width,
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: active ? context.palette.surface : context.palette.surfaceVariant,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: active
              ? context.palette.success.withValues(alpha: 0.4)
              : context.palette.muted.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                active ? Icons.check_circle : Icons.pause_circle,
                size: 14,
                color: active ? context.palette.success : context.palette.muted,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  barcode,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (onEdit != null)
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 14),
                  color: context.palette.brand,
                  tooltip: context.t('materials.tooltip.edit'),
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 24, minHeight: 24),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _showEditDialog(context),
                ),
              if (onDelete != null)
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 14),
                  color: context.palette.danger,
                  tooltip: context.t('materials.tooltip.delete'),
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 24, minHeight: 24),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _confirmDelete(context),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            name,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: context.palette.muted,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            context.t('materials.link.grams_per_unit').replaceAll('{0}', grams),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: context.palette.brand,
            ),
          ),
          if (activeFrom.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              context.t('materials.link.active_from').replaceAll('{0}', activeFrom),
              style: TextStyle(fontSize: 9, color: context.palette.muted),
            ),
          ],
        ],
      ),
    );
  }
}
