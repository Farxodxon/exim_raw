import 'package:flutter/material.dart';
import '../theme/app_palette.dart';
import '../models/product.dart';
import '../core/app_shell_controller.dart';
import '../core/api_error_message.dart';
import '../models/product_category.dart';
import '../services/api_service.dart';
import '../widgets/app_motion.dart';
import '../core/product_search.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/confirm_delete_dialog.dart';
import '../widgets/product_form_dialog.dart';
import '../i18n/app_lang.dart';
import '../i18n/translate.dart';

String _fill(String text, List<String> args) {
  var out = text;
  for (var i = 0; i < args.length; i++) {
    out = out.replaceAll('{$i}', args[i]);
  }
  return out;
}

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
  String? _error;
  int? _selectedMainCategoryId;
  int? _selectedSeriesId;
  final _searchCtrl = TextEditingController();
  AppShellController? _shellController;
  bool _productsLoaded = false;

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
    final lang = LangController.instance;
    lang.removeListener(_onLangChanged);
    lang.addListener(_onLangChanged);
    _updatePageChrome();
  }

  void _onLangChanged() {
    if (!mounted) return;
    setState(() {});
    _updatePageChrome();
  }

  void _updatePageChrome() {
    _shellController?.update(
      'products',
      PageChrome(
        title: context.t('nav.products'),
        count: _productsLoaded ? _products.length : null,
        primaryLabel: '+ ${context.t('action.add')}',
        onPrimary: () => _openForm(),
        onRefresh: _loadProducts,
      ),
    );
  }

  @override
  void dispose() {
    LangController.instance.removeListener(_onLangChanged);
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
    setState(() { _isLoading = true; _error = null; });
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
        setState(() {
          _isLoading = false;
          _error = ApiErrorMessage.exceptionFromError(e).message;
        });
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
      backgroundColor: isError ? context.palette.danger : context.palette.success,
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
      if (!mounted) return;
      _showMsg(product == null
          ? context.t('order.msg.product_added')
          : context.t('order.msg.product_updated'));
      _loadProducts();
      _loadCategories();
    }
  }

  Future<void> _confirmDelete(Product p) async {
    final confirmed = await showConfirmDeleteDialog(
      context: context,
      title: context.t('action.delete'),
      children: [
        Text(_fill(context.t('products.delete.message'), [p.name])),
      ],
      warningText: context.t('materials.delete.warning'),
      confirmText: context.t('action.delete'),
      cancelText: context.t('history.delete.cancel'),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _api.deleteProduct(p.id);
      if (!mounted) return;
      _showMsg(context.t('products.msg.deleted'));
      _loadProducts();
    } catch (e) {
      _showMsg(
          _fill(context.t('materials.msg.error'), [ApiErrorMessage.exceptionFromError(e).message]),
          isError: true);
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
              hintText: context.t('products.search.hint'),
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () { _searchCtrl.clear(); _applyFiltersAndSearch(); })
                  : null,
              filled: true,
              fillColor: context.palette.surface,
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
                _mainChip(context.t('materials.filter.all'), null),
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
                  _seriesChip(context.t('products.filter.all_series'), null),
                  ...seriesForSelectedMain.map((s) => _seriesChip(s.name, s.id)),
                ],
              ),
            ),
          ),
        Expanded(
          child: _error != null
              ? _buildError()
              : _isLoading
                  ? const SkeletonList()
                  : _products.isEmpty
                      ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.inventory_2_outlined,
                            size: 60,
                            color: context.palette.muted,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _searchCtrl.text.isNotEmpty &&
                                    (_selectedMainCategoryId != null ||
                                        _selectedSeriesId != null)
                                ? context.t('products.empty.filters_on')
                                : context.t('order.search.not_found'),
                            style: TextStyle(color: context.palette.muted),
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
                              child: Text(context.t('products.filter.clear')),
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

  Widget _buildError() => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.error_outline, size: 60, color: context.palette.danger),
        const SizedBox(height: 12),
        Text(_error ?? '',
            style: TextStyle(color: context.palette.danger, fontSize: 16)),
        const SizedBox(height: 16),
        FilledButton.tonal(
          onPressed: _loadProducts,
          child: Text(context.t('common.retry')),
        ),
      ],
    ),
  );

  Widget _mainChip(String label, int? value) {
    final selected = _selectedMainCategoryId == value;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label,
            style: TextStyle(fontSize: 12, color: selected ? context.palette.onAccent : context.palette.primaryText)),
        selected: selected,
        selectedColor: context.palette.brand,
        backgroundColor: context.palette.surface,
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
            style: TextStyle(fontSize: 11, color: selected ? context.palette.onAccent : context.palette.primaryText)),
        selected: selected,
        selectedColor: context.palette.chipOrange,
        backgroundColor: context.palette.surface,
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
        color: context.palette.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(
            // keep: transparent black overlay (card shadow)
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: CircleAvatar(
          backgroundColor: context.palette.brand.withValues(alpha: 0.1),
          child: Text(p.name.isNotEmpty ? p.name[0].toUpperCase() : '?',
              style: TextStyle(color: context.palette.brand, fontWeight: FontWeight.bold)),
        ),
        title: Text(p.name,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_fill(context.t('products.card.barcode'), [p.barcode]),
                style: TextStyle(fontSize: 12, color: context.palette.muted)),
            if (p.categoryLabel.isNotEmpty)
              Text(p.categoryLabel,
                  style: TextStyle(fontSize: 12, color: context.palette.muted)),
            const SizedBox(height: 2),
            Wrap(spacing: 6, runSpacing: 4, children: [
              if (p.pcsInBox != null)
                _badge(
                    _fill(context.t('products.badge.pcs_per_box'),
                        ['${p.pcsInBox}']),
                    context.palette.chipBlue),
              if (p.priceUsd != null) _badge('\$${p.priceUsd!.toStringAsFixed(2)}', context.palette.chipGreen),
              if (p.tnved != null)
                _badge(
                    _fill(context.t('products.badge.tnved'),
                        ['${p.tnved}']),
                    context.palette.chipOrange),
              if (p.boxVolumeM3 != null)
                _badge(
                    _fill(context.t('products.badge.volume_per_box'),
                        [p.boxVolumeM3!.toStringAsFixed(4)]),
                    context.palette.chipPurple),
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
            PopupMenuItem(value: 'edit', child: Row(children: [
              Icon(Icons.edit, size: 18, color: context.palette.chipBlue),
              SizedBox(width: 8), Text(context.t('action.edit')),
            ])),
            PopupMenuItem(value: 'delete', child: Row(children: [
              Icon(Icons.delete, size: 18, color: context.palette.danger),
              SizedBox(width: 8), Text(context.t('action.delete')),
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
        border: Border.all(color: context.palette.secondaryText.withValues(alpha: 0.5)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(context.t('products.badge.no_dimensions'),
          style: TextStyle(fontSize: 10, color: context.palette.primaryText, fontWeight: FontWeight.w600)),
    );
  }

  Widget _badge(String text, Color color) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(right: 4),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.17 : 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(text,
          style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w600)),
    );
  }
}
