import 'package:flutter/material.dart';
import '../models/product.dart';
import '../core/app_shell_controller.dart';
import '../models/product_category.dart';
import '../services/api_service.dart';
import '../widgets/app_motion.dart';
import '../core/product_search.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/confirm_delete_dialog.dart';
import '../widgets/product_form_dialog.dart';

class ProductsScreen extends StatefulWidget {
  const ProductsScreen({super.key});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final ApiService _api = ApiService();
  List<Product> _products = [];
  List<Product> _allProducts = [];
  List<ProductCategory> _categoryTree = [];
  bool _isLoading = false;
  int? _selectedMainCategoryId;
  int? _selectedSeriesId;
  final _searchCtrl = TextEditingController();
  AppShellController? _shellController;
  bool _productsLoaded = false;

  static const Color _primary = Color(0xFF1565C0);

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _loadProducts();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = AppShellControllerScope.maybeOf(context);
    if (!identical(controller, _shellController)) {
      _shellController?.unregister('products');
      _shellController = controller;
    }
    _updatePageChrome();
  }

  void _updatePageChrome() {
    _shellController?.update(
      'products',
      PageChrome(
        title: 'Mahsulotlar',
        count: _productsLoaded ? _products.length : null,
        primaryLabel: "+ Qo'shish",
        onPrimary: () => _openForm(),
        onRefresh: _loadProducts,
      ),
    );
  }

  @override
  void dispose() {
    _shellController?.unregister('products');
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final tree = await _api.getCategoryTree();
      if (mounted) setState(() => _categoryTree = tree);
    } catch (_) {}
  }

  Future<void> _loadProducts() async {
    setState(() => _isLoading = true);
    try {
      final list = await _api.getProducts();
      if (mounted) {
        setState(() {
          _allProducts = list;
          _products = _filterProducts(list);
          _isLoading = false;
          _productsLoaded = true;
        });
        _updatePageChrome();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        _showMsg('Xato: $e', isError: true);
      }
    }
  }

  List<Product> _filterProducts(List<Product> list) {
    final query = _searchCtrl.text.trim();
    return list.where((p) {
      if (_selectedSeriesId != null && p.categoryId != _selectedSeriesId) {
        return false;
      }
      if (_selectedSeriesId == null &&
          _selectedMainCategoryId != null &&
          p.mainCategoryId != _selectedMainCategoryId) {
        return false;
      }
      return matchesProductQuery(p.name, p.barcode, p.tnved, query);
    }).toList();
  }

  void _applyFiltersAndSearch() {
    if (!mounted) return;
    setState(() {
      _products = _filterProducts(_allProducts);
    });
  }

  void _clearFilters() {
    if (!mounted) return;
    setState(() {
      _selectedMainCategoryId = null;
      _selectedSeriesId = null;
    });
    _applyFiltersAndSearch();
  }

  void _showMsg(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? Colors.red : Colors.green,
    ));
  }

  Future<void> _openForm({Product? product}) async {
    final saved = await showProductFormDialog(
      context,
      api: _api,
      categories: _categoryTree,
      product: product,
    );
    if (saved == true) {
      _showMsg(product == null ? "Mahsulot qo'shildi" : 'Mahsulot yangilandi');
      _loadProducts();
      _loadCategories();
    }
  }

  Future<void> _confirmDelete(Product p) async {
    final confirmed = await showConfirmDeleteDialog(
      context: context,
      title: "O'chirish",
      children: [Text("«${p.name}» mahsulotini o'chirmoqchimisiz?")],
      warningText: "Bu amalni qaytarib bo'lmaydi.",
      confirmText: "O'chirish",
      cancelText: "Yo'q",
    );
    if (confirmed != true || !mounted) return;

    try {
      await _api.deleteProduct(p.id);
      if (!mounted) return;
      _showMsg("O'chirildi");
      _loadProducts();
    } catch (e) {
      _showMsg('Xato: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedMain = _categoryTree.where((c) => c.id == _selectedMainCategoryId);
    final seriesForSelectedMain = selectedMain.isNotEmpty ? selectedMain.first.series : <CategorySeries>[];

    return Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          child: TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: 'Nomi, barkod yoki TN VED...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () { _searchCtrl.clear(); _applyFiltersAndSearch(); })
                  : null,
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none),
              contentPadding: const EdgeInsets.symmetric(vertical: 0),
            ),
            onChanged: (_) => _applyFiltersAndSearch(),
          ),
        ),
        if (_categoryTree.isNotEmpty)
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _mainChip('Hammasi', null),
                ..._categoryTree.map((c) => _mainChip(c.name, c.id)),
              ],
            ),
          ),
        if (_selectedMainCategoryId != null && seriesForSelectedMain.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  _seriesChip('Barcha seriyalar', null),
                  ...seriesForSelectedMain.map((s) => _seriesChip(s.name, s.id)),
                ],
              ),
            ),
          ),
        Expanded(
          child: _isLoading
              ? const SkeletonList()
              : _products.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.inventory_2_outlined,
                            size: 60,
                            color: Colors.grey[400],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _searchCtrl.text.isNotEmpty &&
                                    (_selectedMainCategoryId != null ||
                                        _selectedSeriesId != null)
                                ? 'Filtrlar yoqilgan'
                                : 'Mahsulot topilmadi',
                            style: TextStyle(color: Colors.grey[500]),
                          ),
                          if (_searchCtrl.text.isNotEmpty &&
                              (_selectedMainCategoryId != null ||
                                  _selectedSeriesId != null))
                            const SizedBox(height: 12),
                          if (_searchCtrl.text.isNotEmpty &&
                              (_selectedMainCategoryId != null ||
                                  _selectedSeriesId != null))
                            FilledButton.tonal(
                              onPressed: _clearFilters,
                              child: const Text('Filtrlarni tozalash'),
                            ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadProducts,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 80),
                        itemCount: _products.length,
                        itemBuilder: (ctx, i) =>
                            FadeSlideIn(index: i, child: _productCard(_products[i])),
                      )),
        ),
      ]);
  }

  Widget _mainChip(String label, int? value) {
    final selected = _selectedMainCategoryId == value;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label,
            style: TextStyle(fontSize: 12, color: selected ? Colors.white : Colors.black87)),
        selected: selected,
        selectedColor: _primary,
        backgroundColor: Colors.white,
        onSelected: (_) {
          setState(() { _selectedMainCategoryId = value; _selectedSeriesId = null; });
          _applyFiltersAndSearch();
        },
      ),
    );
  }

  Widget _seriesChip(String label, int? value) {
    final selected = _selectedSeriesId == value;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label,
            style: TextStyle(fontSize: 11, color: selected ? Colors.white : Colors.black87)),
        selected: selected,
        selectedColor: Colors.orange,
        backgroundColor: Colors.white,
        onSelected: (_) {
          setState(() => _selectedSeriesId = value);
          _applyFiltersAndSearch();
        },
      ),
    );
  }

  Widget _productCard(Product p) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: _primary.withValues(alpha: 0.1),
          child: Text(p.name.isNotEmpty ? p.name[0].toUpperCase() : '?',
              style: const TextStyle(color: _primary, fontWeight: FontWeight.bold)),
        ),
        title: Text(p.name,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Barcode: ${p.barcode}',
                style: const TextStyle(fontSize: 12, color: Colors.grey)),
            if (p.categoryLabel.isNotEmpty)
              Text(p.categoryLabel,
                  style: const TextStyle(fontSize: 12, color: Colors.blueGrey)),
            const SizedBox(height: 2),
            Wrap(spacing: 6, runSpacing: 4, children: [
              if (p.pcsInBox != null) _badge('${p.pcsInBox} dona/quti', Colors.blue),
              if (p.priceUsd != null) _badge('\$${p.priceUsd!.toStringAsFixed(2)}', Colors.green),
              if (p.tnved != null) _badge('TN: ${p.tnved}', Colors.orange),
              if (p.boxVolumeM3 != null) _badge('${p.boxVolumeM3!.toStringAsFixed(4)} m³/quti', Colors.purple),
              if (p.boxLengthCm == null && p.boxWidthCm == null && p.boxHeightCm == null)
                _missingDimBadge(),
            ]),
          ],
        ),
        isThreeLine: true,
        trailing: PopupMenuButton<String>(
          onSelected: (v) {
            if (v == 'edit') _openForm(product: p);
            if (v == 'delete') _confirmDelete(p);
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'edit', child: Row(children: [
              Icon(Icons.edit, size: 18, color: Colors.blue),
              SizedBox(width: 8), Text('Tahrirlash'),
            ])),
            const PopupMenuItem(value: 'delete', child: Row(children: [
              Icon(Icons.delete, size: 18, color: Colors.red),
              SizedBox(width: 8), Text("O'chirish"),
            ])),
          ],
        ),
      ),
    );
  }

  Widget _missingDimBadge() {
    return Container(
      margin: const EdgeInsets.only(right: 4),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black45),
        borderRadius: BorderRadius.circular(4),
      ),
      child: const Text("O'lchami yo'q",
          style: TextStyle(fontSize: 10, color: Colors.black87, fontWeight: FontWeight.w600)),
    );
  }

  Widget _badge(String text, Color color) {
    return Container(
      margin: const EdgeInsets.only(right: 4),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(text,
          style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600)),
    );
  }
}
