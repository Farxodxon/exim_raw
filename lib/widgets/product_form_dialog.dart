import 'package:flutter/material.dart';
import '../models/product.dart';
import '../models/product_category.dart';
import '../services/api_service.dart';
import '../utils/box_volume.dart';
import '../theme/app_palette.dart';

/// Mahsulot qo'shish/tahrirlash formasi. products_screen va order_screen
/// tomonidan bir xil ko'rinish va mantiq bilan ishlatiladi.
Future<bool?> showProductFormDialog(
  BuildContext context, {
  required ApiService api,
  required List<ProductCategory> categories,
  Product? product,
  String? initialBarcode,
  String? initialName,
  int? orderQuantity,
  bool warnOnBarcodeChange = false,
}) {
  return showDialog<bool>(
    context: context,
    builder: (_) => ProductFormDialog(
      api: api,
      categories: categories,
      product: product,
      initialBarcode: initialBarcode,
      initialName: initialName,
      orderQuantity: orderQuantity,
      warnOnBarcodeChange: warnOnBarcodeChange,
    ),
  );
}

class ProductFormDialog extends StatefulWidget {
  final ApiService api;
  final List<ProductCategory> categories;
  final Product? product;
  final String? initialBarcode;
  final String? initialName;
  final int? orderQuantity;
  final bool warnOnBarcodeChange;

  const ProductFormDialog({
    super.key,
    required this.api,
    required this.categories,
    this.product,
    this.initialBarcode,
    this.initialName,
    this.orderQuantity,
    this.warnOnBarcodeChange = false,
  });

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {

  late final TextEditingController barcodeCtrl;
  late final TextEditingController nameCtrl;
  late final TextEditingController tnvedCtrl;
  late final TextEditingController pcsCtrl;
  late final TextEditingController priceCtrl;
  late final TextEditingController nettoCtrl;
  late final TextEditingController lengthCtrl;
  late final TextEditingController widthCtrl;
  late final TextEditingController heightCtrl;
  late final TextEditingController volumeCtrl;
  late final TextEditingController boxNettoCtrl;
  late final TextEditingController boxBruttoCtrl;
  late final TextEditingController compositionCtrl;
  late final TextEditingController orderQtyCtrl;

  int? mainId;
  int? seriesId;
  final formKey = GlobalKey<FormState>();
  bool saving = false;
  String? _barcodeWarning;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    barcodeCtrl = TextEditingController(
        text: product?.barcode ?? widget.initialBarcode ?? '');
    nameCtrl = TextEditingController(
        text: product?.name ?? widget.initialName ?? '');
    tnvedCtrl = TextEditingController(text: product?.tnved ?? '');
    pcsCtrl = TextEditingController(text: product?.pcsInBox?.toString() ?? '');
    priceCtrl = TextEditingController(text: product?.priceUsd?.toString() ?? '');
    nettoCtrl =
        TextEditingController(text: product?.nettoPerPiece?.toString() ?? '');

    lengthCtrl =
        TextEditingController(text: product?.boxLengthCm?.toString() ?? '');
    widthCtrl =
        TextEditingController(text: product?.boxWidthCm?.toString() ?? '');
    heightCtrl =
        TextEditingController(text: product?.boxHeightCm?.toString() ?? '');
    volumeCtrl = TextEditingController(
        text: boxVolumeM3(product?.boxLengthCm, product?.boxWidthCm,
                    product?.boxHeightCm)
                ?.toStringAsFixed(3) ??
            '');
    boxNettoCtrl =
        TextEditingController(text: product?.boxNettoKg?.toString() ?? '');
    boxBruttoCtrl =
        TextEditingController(text: product?.boxBruttoKg?.toString() ?? '');
    compositionCtrl =
        TextEditingController(text: product?.compositionText ?? '');
    orderQtyCtrl =
        TextEditingController(text: widget.orderQuantity?.toString() ?? '');

    mainId = product?.mainCategoryId;
    seriesId = product?.categoryId;

    if (widget.warnOnBarcodeChange && product != null) {
      barcodeCtrl.addListener(_checkBarcodeChange);
    }
  }

  void _checkBarcodeChange() {
    final product = widget.product;
    if (product == null) return;
    final changed = barcodeCtrl.text.trim() != product.barcode.trim();
    final warning = changed
        ? "Diqqat: eski shtrix kod bilan bog'langan product_materials yozuvlari mavjud bo'lishi mumkin."
        : null;
    if (warning != _barcodeWarning) {
      setState(() => _barcodeWarning = warning);
    }
  }

  void _syncVolume() {
    final v = boxVolumeM3(lengthCtrl.text, widthCtrl.text, heightCtrl.text);
    volumeCtrl.text = v == null ? '' : v.toStringAsFixed(3);
  }

  @override
  void dispose() {
    barcodeCtrl.dispose();
    nameCtrl.dispose();
    tnvedCtrl.dispose();
    pcsCtrl.dispose();
    priceCtrl.dispose();
    nettoCtrl.dispose();
    lengthCtrl.dispose();
    widthCtrl.dispose();
    heightCtrl.dispose();
    volumeCtrl.dispose();
    boxNettoCtrl.dispose();
    boxBruttoCtrl.dispose();
    compositionCtrl.dispose();
    orderQtyCtrl.dispose();
    super.dispose();
  }

  Widget _field(TextEditingController ctrl, String label,
      {TextInputType? keyboardType,
      String? Function(String?)? validator,
      bool readOnly = false,
      ValueChanged<String>? onChanged}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboardType,
      validator: validator,
      readOnly: readOnly,
      onChanged: onChanged,
      style: readOnly
          ? TextStyle(color: context.palette.muted)
          : null,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        isDense: true,
        filled: readOnly,
        fillColor: readOnly ? context.palette.surfaceVariant : null,
      ),
    );
  }

  Future<void> _save() async {
    if (!formKey.currentState!.validate()) return;
    setState(() => saving = true);
    try {
      String? categoryLabel;
      if (mainId != null) {
        final main = widget.categories.firstWhere((c) => c.id == mainId);
        if (seriesId != null) {
          final s = main.series.firstWhere((s) => s.id == seriesId);
          categoryLabel = s.name == 'Éclair standart'
              ? main.name
              : '${main.name} · ${s.name}';
        } else {
          categoryLabel = main.name;
        }
      }
      final data = {
        'barcode': barcodeCtrl.text.trim(),
        'name': nameCtrl.text.trim(),
        'category': categoryLabel,
        'category_id': seriesId,
        'tnved':
            tnvedCtrl.text.trim().isEmpty ? null : tnvedCtrl.text.trim(),
        'pcs_in_box':
            pcsCtrl.text.isEmpty ? null : int.tryParse(pcsCtrl.text),
        'price_usd':
            priceCtrl.text.isEmpty ? null : double.tryParse(priceCtrl.text),
        'netto_per_piece': nettoCtrl.text.isEmpty
            ? null
            : double.tryParse(nettoCtrl.text),
        'box_length_cm':
            lengthCtrl.text.isEmpty ? null : double.tryParse(lengthCtrl.text),
        'box_width_cm':
            widthCtrl.text.isEmpty ? null : double.tryParse(widthCtrl.text),
        'box_height_cm':
            heightCtrl.text.isEmpty ? null : double.tryParse(heightCtrl.text),
        'box_volume_m3':
            boxVolumeM3(lengthCtrl.text, widthCtrl.text, heightCtrl.text),
        'box_netto_kg': boxNettoCtrl.text.isEmpty
            ? null
            : double.tryParse(boxNettoCtrl.text),
        'box_brutto_kg': boxBruttoCtrl.text.isEmpty
            ? null
            : double.tryParse(boxBruttoCtrl.text),
        'composition_text': compositionCtrl.text.trim().isEmpty
            ? null
            : compositionCtrl.text.trim(),
      };
      if (widget.product == null) {
        await widget.api.createProduct(data);
      } else {
        await widget.api.updateProduct(widget.product!.id, data);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Xato: $e'),
        backgroundColor: context.palette.danger,
      ));
      setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mainCat = widget.categories.where((c) => c.id == mainId);
    final seriesList =
        mainCat.isNotEmpty ? mainCat.first.series : <CategorySeries>[];

    return AlertDialog(
      title: Text(widget.product == null ? "Yangi mahsulot" : "Tahrirlash",
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      content: SizedBox(
        width: 440,
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (_barcodeWarning != null) ...[
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: context.palette.warning.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: context.palette.warning),
                  ),
                  child: Row(children: [
                    Icon(Icons.warning_amber_rounded,
                        color: context.palette.warning, size: 18),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(_barcodeWarning!,
                          style: TextStyle(
                              fontSize: 11, color: context.palette.warning)),
                    ),
                  ]),
                ),
                const SizedBox(height: 12),
              ],
              _field(barcodeCtrl, 'Shtrix kod *',
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Majburiy' : null),
              const SizedBox(height: 12),
              _field(nameCtrl, 'Nomi *',
                  validator: (v) =>
                      v == null || v.isEmpty ? 'Majburiy' : null),
              if (widget.orderQuantity != null) ...[
                const SizedBox(height: 12),
                _field(orderQtyCtrl, 'Buyurtma miqdori (dona)', readOnly: true),
              ],
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: mainId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Asosiy toifa',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: widget.categories
                    .map((c) => DropdownMenuItem(
                          value: c.id,
                          child: Text(c.name, overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (v) => setState(() {
                  mainId = v;
                  seriesId = null;
                }),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: seriesId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Seriya',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: seriesList
                    .map((s) => DropdownMenuItem(
                          value: s.id,
                          child: Text(s.name, overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged:
                    mainId == null ? null : (v) => setState(() => seriesId = v),
              ),
              const SizedBox(height: 12),
              _field(tnvedCtrl, 'TNVED kodi'),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                    child: _field(pcsCtrl, 'Qutidagi dona',
                        keyboardType: TextInputType.number)),
                const SizedBox(width: 12),
                Expanded(
                    child: _field(priceCtrl, 'Narxi (USD)',
                        keyboardType: TextInputType.number)),
              ]),
              const SizedBox(height: 12),
              _field(nettoCtrl, 'Netto (1 dona, kg)',
                  keyboardType: TextInputType.number),
              const SizedBox(height: 16),
              Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Karobka (quti) o\'lchamlari — ixtiyoriy',
                      style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: context.palette.secondaryText))),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                    child: _field(lengthCtrl, 'Uzunligi (sm)',
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(_syncVolume))),
                const SizedBox(width: 8),
                Expanded(
                    child: _field(widthCtrl, 'Kengligi (sm)',
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(_syncVolume))),
                const SizedBox(width: 8),
                Expanded(
                    child: _field(heightCtrl, 'Balandligi (sm)',
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(_syncVolume))),
              ]),
              const SizedBox(height: 12),
              _field(volumeCtrl, 'Hajm (m3)', readOnly: true),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                    child: _field(boxNettoCtrl, 'Netto (kg)',
                        keyboardType: TextInputType.number)),
                const SizedBox(width: 12),
                Expanded(
                    child: _field(boxBruttoCtrl, 'Brutto (kg)',
                        keyboardType: TextInputType.number)),
              ]),
              const SizedBox(height: 12),
              TextFormField(
                controller: compositionCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: "Tarkib tavsifi (schyot-faktura uchun)",
                  hintText:
                      "1 штука включает: крем-краска – 2 пакет по 25 мл, ...",
                  border: OutlineInputBorder(),
                  isDense: true,
                  alignLabelWithHint: true,
                ),
              ),
            ]),
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Bekor')),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
              backgroundColor: context.palette.accent, foregroundColor: context.palette.onAccent),
          onPressed: saving ? null : _save,
          child: saving
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: context.palette.onAccent))
              : Text(widget.product == null ? "Qo'shish" : 'Saqlash'),
        ),
      ],
    );
  }
}
