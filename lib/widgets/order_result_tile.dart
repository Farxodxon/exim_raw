import 'package:flutter/material.dart';
import '../i18n/translate.dart';
import '../theme/app_palette.dart';

class OrderResultTile extends StatelessWidget {
  final Map<String, dynamic> item;
  final VoidCallback? onAddNewProduct;
  final VoidCallback? onFixExistingProduct;

  const OrderResultTile({
    super.key,
    required this.item,
    this.onAddNewProduct,
    this.onFixExistingProduct,
  });

  @override
  Widget build(BuildContext context) {
    final found = item['found'] == true;
    final product = item['product'];
    final productName =
        product is Map ? (product['name']?.toString() ?? '') : '';
    final quantity = item['quantity'] is num
        ? (item['quantity'] as num).toInt()
        : 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 5),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
            color: found
                ? context.palette.success.withValues(alpha: 0.3)
                : context.palette.danger.withValues(alpha: 0.3)),
      ),
      child: Column(children: [
        ListTile(
          dense: true,
          leading: Icon(found ? Icons.check_circle : Icons.cancel,
              color: found ? context.palette.success : context.palette.danger, size: 22),
          title: Text(item['barcode'],
              style:
                  const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          subtitle: Text(
            found ? productName : context.t('order.result.not_found'),
            style: TextStyle(
                fontSize: 11,
                color: found ? context.palette.secondaryText : context.palette.danger),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(found ? 'OK' : '—',
                  style: TextStyle(
                      color: found ? context.palette.success : context.palette.danger,
                      fontWeight: FontWeight.bold,
                      fontSize: 12)),
              if (quantity > 0)
                Text(
                    context.t('order.result.quantity').replaceFirst(
                        '{0}', '$quantity'),
                    style: TextStyle(
                        fontSize: 10, color: context.palette.secondaryText)),
            ],
          ),
        ),
        if (!found &&
            (onAddNewProduct != null || onFixExistingProduct != null))
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.end,
              children: [
                if (onAddNewProduct != null)
                  OutlinedButton.icon(
                    onPressed: onAddNewProduct,
                    icon: const Icon(Icons.add, size: 16),
                    label: Text(context.t('order.result.add_product'),
                        style: const TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: context.palette.success,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                if (onFixExistingProduct != null)
                  OutlinedButton.icon(
                    onPressed: onFixExistingProduct,
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: Text(context.t('order.result.fix_product'),
                        style: const TextStyle(fontSize: 12)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: context.palette.brand,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
              ],
            ),
          ),
      ]),
    );
  }
}
