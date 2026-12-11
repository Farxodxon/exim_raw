import 'package:flutter/material.dart';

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
      builder: (ctx) => AlertDialog(
        title: const Text('Grammni tahrirlash',
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: Form(
          key: formKey,
          child: TextFormField(
            initialValue: current,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: '1 dona uchun necha gram *',
              border: OutlineInputBorder(),
              isDense: true,
              suffixText: 'g',
            ),
            validator: (v) {
              final n =
                  double.tryParse((v ?? '').trim().replaceAll(',', '.'));
              if (n == null || !n.isFinite || n <= 0) {
                return 'Musbat son kiriting';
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
              child: const Text('Bekor')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1565C0),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              formKey.currentState!.save();
              Navigator.pop(ctx, value);
            },
            child: const Text('Saqlash'),
          ),
        ],
      ),
    );
    if (result != null) await onEdit?.call(result);
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final barcode = product['product_barcode']?.toString() ?? '';
    final name = product['product_name']?.toString() ?? "Noma'lum";
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Biriktirish olib tashlansinmi?",
            style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(barcode.isEmpty ? name : '$barcode - $name'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Bekor')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("O'chirish"),
          ),
        ],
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
    final name = product['product_name']?.toString() ?? "Noma'lum";
    final grams = product['grams_per_unit']?.toString() ?? '-';

    return Container(
      width: width,
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: active ? Colors.white : Colors.grey[100],
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: active
              ? Colors.green.withValues(alpha: 0.4)
              : Colors.grey.withValues(alpha: 0.3),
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
                color: active ? Colors.green : Colors.grey,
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
                  color: const Color(0xFF1565C0),
                  tooltip: 'Tahrirlash',
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 24, minHeight: 24),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _showEditDialog(context),
                ),
              if (onDelete != null)
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 14),
                  color: Colors.red,
                  tooltip: "O'chirish",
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
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.blueGrey,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$grams g/dona',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1565C0),
            ),
          ),
          if (activeFrom.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              '$activeFrom dan',
              style: const TextStyle(fontSize: 9, color: Colors.grey),
            ),
          ],
        ],
      ),
    );
  }
}
