import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api_service.dart';
import '../models/product.dart';
import '../widgets/app_motion.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/linked_product_card.dart';
import '../utils/material_income.dart';
import '../core/api_error_message.dart';
import '../core/bulk_attach_payload.dart';
import '../widgets/product_category_picker.dart';
import '../core/app_shell_controller.dart';
import '../core/declaration_number.dart';
import '../core/income_delete.dart';
import '../i18n/app_lang.dart';
import '../i18n/translate.dart';

import '../theme/app_palette.dart';
import '../core/raw_material_search.dart';
import '../widgets/raw_material_search_dialog.dart';
import '../widgets/confirm_delete_dialog.dart';

String _fmtDate(dynamic value) {
  final s = value?.toString().trim() ?? '';
  if (s.isEmpty) return '-';
  return s.length >= 10 ? s.substring(0, 10) : s;
}

String _fill(String text, List<String> args) {
  var out = text;
  for (var i = 0; i < args.length; i++) {
    out = out.replaceAll('{$i}', args[i]);
  }
  return out;
}

/// Kirim/katalog/bog'lanish o'chirish dialogida label: qiymat qator.
Widget _deleteInfoRow(BuildContext context, String label, String value) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: TextStyle(color: context.palette.secondaryText, fontSize: 13),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

String _isoDate(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

class _DeclarationNumberInputFormatter extends TextInputFormatter {
  const _DeclarationNumberInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final masked = maskDeclarationDigits(newValue.text);
    return TextEditingValue(
      text: masked,
      selection: TextSelection.collapsed(offset: masked.length),
    );
  }
}

class _AmountInputFormatter extends TextInputFormatter {
  const _AmountInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final raw = newValue.text.replaceAll(',', '.');
    final buffer = StringBuffer();
    var hasDot = false;
    var decimals = 0;
    for (final unit in raw.codeUnits) {
      if (unit >= 48 && unit <= 57) {
        if (hasDot) {
          if (decimals >= 3) {
            continue;
          }
          decimals++;
        }
        buffer.writeCharCode(unit);
      } else if (unit == 46 && !hasDot) {
        hasDot = true;
        buffer.writeCharCode(unit);
      }
    }
    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

class MaterialsScreen extends StatefulWidget {
  const MaterialsScreen({super.key});
  @override
  State<MaterialsScreen> createState() => _MaterialsScreenState();
}

class _MaterialsScreenState extends State<MaterialsScreen>
    with SingleTickerProviderStateMixin {
  final ApiService _api = ApiService();
  late TabController _tabs;
  List<Map<String, dynamic>> _materials = [];
  List<Map<String, dynamic>> _incomes = [];
  bool _loading = true;
  String? _error;
  bool _materialsLoaded = false;
  bool _stockOnly = false;
  AppShellController? _shellController;
  int? _chromeTabIndex;
  int? _deletingId;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _tabs.addListener(_handleTabChanged);
    _loadAll();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = AppShellControllerScope.maybeOf(context);
    if (!identical(controller, _shellController)) {
      _shellController?.unregister('materials');
      _shellController = controller;
    }
    final lang = LangController.instance;
    lang.removeListener(_onLangChanged);
    lang.addListener(_onLangChanged);
    _updatePageChrome();
  }

  void _handleTabChanged() {
    if (_chromeTabIndex == _tabs.index) return;
    _chromeTabIndex = _tabs.index;
    _updatePageChrome();
  }

  void _updatePageChrome() {
    final catalogTab = _tabs.index == 0;
    _shellController?.update(
      'materials',
      PageChrome(
        title: context.t('nav.materials'),
        count: _materialsLoaded
            ? (catalogTab ? _materials.length : _incomes.length)
            : null,
        primaryLabel: catalogTab
            ? context.t('materials.action.add_material')
            : context.t('materials.action.add_income'),
        onPrimary: catalogTab ? _addMaterialDialog : _addIncomeDialog,
        onRefresh: _loadAll,
      ),
    );
  }

  void _onLangChanged() {
    if (!mounted) return;
    setState(() {});
    _updatePageChrome();
  }

  @override
  void dispose() {
    LangController.instance.removeListener(_onLangChanged);
    _shellController?.unregister('materials');
    _tabs.removeListener(_handleTabChanged);
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _loadAll() async {
    setState(() { _loading = true; _error = null; });
    try {
      final m = await _api.getRawMaterialsCatalog();
      final i = await _api.getMaterialIncomes();
      if (mounted) {
        setState(() {
          _materials = m;
          _incomes = i;
          _loading = false;
          _materialsLoaded = true;
        });
        _updatePageChrome();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = ApiErrorMessage.exceptionFromError(e).message;
        });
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

  void _showWarnings(dynamic result) {
    final seen = <String>{};
    for (final warning in ApiErrorMessage.warnings(result)) {
      if (seen.add(warning)) {
        _msg(warning);
      }
    }
  }



  Future<void> _deleteIncome(Map<String, dynamic> inc) async {
    final id = inc['id'] as int;
    if (_deletingId == id) {
      return;
    }
    final info = incomeDeleteInfo(
      inc,
      materialLabel: context.t('materials.delete.material'),
      docLabel: context.t('materials.delete.doc'),
      nettoLabel: context.t('materials.delete.netto'),
      dateLabel: context.t('materials.delete.date'),
      sourceLabel: context.t('materials.delete.source'),
      noDocText: context.t('materials.delete.no_doc'),
      localText: context.t('materials.delete.source_local'),
      importText: context.t('materials.delete.source_import'),
    );
    bool? confirmed = await showConfirmDeleteDialog(
      context: context,
      title: context.t('materials.delete_income.title'),
      warningText: context.t('materials.delete.warning'),
      confirmText: context.t('action.delete'),
      cancelText: context.t('action.cancel'),
      children: info
          .map((row) => _deleteInfoRow(context, row['label']!, row['value']!))
          .toList(),
    );
    if (confirmed != true) {
      return;
    }
    if (!mounted) {
      return;
    }
    setState(() => _deletingId = id);
    try {
      await _api.deleteMaterialIncome(id);
      if (mounted) {
        _loadAll();
      }
    } on ApiException catch (e) {
      if (mounted) {
        _msg(e.message, err: true);
      }
    } catch (e) {
      if (mounted) {
        _msgKey('materials.msg.error',
            args: [ApiErrorMessage.exceptionFromError(e).message], err: true);
      }
    } finally {
      if (mounted) {
        setState(() => _deletingId = null);
      }
    }
  }


  void _addMaterialDialog() {
    final nameCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    String unit = 'kg';
    final formKey = GlobalKey<FormState>();
    showDialog(context: context, builder: (ctx) => ListenableBuilder(
      listenable: LangController.instance,
      builder: (ctx, _) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(ctx.t('materials.material_dialog.title'),
              style: const TextStyle(fontWeight: FontWeight.bold)),
          content: Form(key: formKey, child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(controller: nameCtrl, decoration: InputDecoration(
              labelText: ctx.t('materials.material_dialog.name'),
              border: const OutlineInputBorder(), isDense: true),
              validator: (v) => v == null || v.isEmpty
                  ? ctx.t('materials.validation.required')
                  : null),
            const SizedBox(height: 12),
            TextFormField(controller: codeCtrl, decoration: InputDecoration(
              labelText: ctx.t('materials.material_dialog.code'),
              border: const OutlineInputBorder(), isDense: true)),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: unit,
              isExpanded: true,
              decoration: InputDecoration(
                  labelText: ctx.t('materials.material_dialog.unit'),
                  border: const OutlineInputBorder(), isDense: true),
              items: ['kg', 'g', 'l'].map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
              onChanged: (v) => setS(() => unit = v ?? 'kg'),
            ),
          ])),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.t('action.cancel'))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: context.palette.accent, foregroundColor: context.palette.onAccent),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                try {
                  await _api.createRawMaterial({'name': nameCtrl.text.trim(), 'code': codeCtrl.text.trim(), 'unit': unit});
                  if (ctx.mounted) Navigator.pop(ctx);
                  _loadAll();
                  _msgKey('materials.msg.material_added');
                } catch (e) {
                  _msgKey('materials.msg.error',
                      args: [ApiErrorMessage.exceptionFromError(e).message], err: true);
                }
              },
              child: Text(ctx.t('action.add'))),
          ],
        ),
      ),
    ));
  }

  void _addIncomeDialog([Map<String, dynamic>? income]) {
    if (_materials.isEmpty) {
      _msgKey('materials.msg.add_material_first', err: true);
      return;
    }
    final editing = income != null;
    final materialIds = _materials.map((m) => m['id'] as int).toSet();
    final incomeMatId = int.tryParse(income?['raw_material_id']?.toString() ?? '');
    int? selectedMat = editing && incomeMatId != null && materialIds.contains(incomeMatId)
        ? incomeMatId
        : null;
    String? selectedMatName;
    String? selectedMatCode;
    if (selectedMat != null) {
      final m = _materials.firstWhere((item) {
        final id = item['id'];
        if (id is int) return id == selectedMat;
        if (id is num) return id.toInt() == selectedMat;
        return int.tryParse(id?.toString() ?? '') == selectedMat;
      });
      selectedMatName = m['name']?.toString();
      selectedMatCode = m['code']?.toString();
    }
    final materialCtrl = TextEditingController(
      text: selectedMatName != null
          ? formatMaterialNameCode(selectedMatName, selectedMatCode)
          : '',
    );
    final nettoCtrl = TextEditingController(text: income?['netto_kg']?.toString() ?? '');
    final bruttoCtrl = TextEditingController(text: income?['brutto_kg']?.toString() ?? '');
    final docCtrl = TextEditingController(text: income?['doc_number']?.toString() ?? '');
    final permitCtrl = TextEditingController(text: income?['permit_number']?.toString() ?? '');
    final incomeDate = income?['income_date']?.toString() ?? '';
    final dateCtrl = TextEditingController(
        text: incomeDate.length >= 10
            ? incomeDate.substring(0, 10)
            : DateTime.now().toString().substring(0, 10));
    var dateManuallyEdited = false;
    final formKey = GlobalKey<FormState>();
    final nettoKey = GlobalKey<FormFieldState<String>>();
    final bruttoKey = GlobalKey<FormFieldState<String>>();
    final docKey = GlobalKey<FormFieldState<String>>();
    final permitKey = GlobalKey<FormFieldState<String>>();
    final nettoFocus = FocusNode();
    final bruttoFocus = FocusNode();
    final docFocus = FocusNode();
    final permitFocus = FocusNode();
    showDialog(
      context: context,
      builder: (ctx) => ListenableBuilder(
        listenable: LangController.instance,
        builder: (ctx, _) => StatefulBuilder(
        builder: (ctx, setS) => Dialog(
          backgroundColor: context.palette.surface,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 560,
              maxHeight: MediaQuery.of(context).size.height * 0.85,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          editing
                              ? ctx.t('materials.income_dialog.edit_title')
                              : ctx.t('materials.income_dialog.add_title'),
                          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 18),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(ctx.t('materials.income_dialog.material_section'),
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: materialCtrl,
                            readOnly: true,
                            decoration: InputDecoration(
                              labelText: ctx.t('materials.income_dialog.material'),
                              border: OutlineInputBorder(),
                              isDense: true,
                              suffixIcon: editing ? null : Icon(Icons.search),
                              filled: editing ? true : null,
                              fillColor: editing
                                  ? context.palette.surfaceVariant
                                  : null,
                            ),
                            onTap: editing
                                ? null
                                : () async {
                                    final picked = await showRawMaterialSearchDialog(
                                      context: ctx,
                                      catalog: _materials,
                                      currentId: selectedMat,
                                      title: ctx.t('materials.search.title'),
                                      searchHint: ctx.t('materials.search.hint'),
                                      foundTemplate: ctx.t('materials.search.found'),
                                      emptyText: ctx.t('materials.search.empty'),
                                      cancelText: ctx.t('action.cancel'),
                                    );
                                    if (picked != null && picked != selectedMat) {
                                      final m = _materials.firstWhere((item) {
                                        final id = item['id'];
                                        if (id is int) return id == picked;
                                        if (id is num) return id.toInt() == picked;
                                        return int.tryParse(id?.toString() ?? '') == picked;
                                      });
                                      setS(() {
                                        selectedMat = picked;
                                        selectedMatName = m['name']?.toString();
                                        selectedMatCode = m['code']?.toString();
                                        materialCtrl.text =
                                            formatMaterialNameCode(selectedMatName, selectedMatCode);
                                      });
                                    }
                                  },
                            validator: (v) => selectedMat == null
                                ? ctx.t('materials.validation.required')
                                : null,
                          ),
                          const SizedBox(height: 12),
                          Row(children: [
                            Expanded(child: TextFormField(
                              key: nettoKey,
                              controller: nettoCtrl,
                              focusNode: nettoFocus,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              inputFormatters: const [_AmountInputFormatter()],
                              autovalidateMode: AutovalidateMode.onUserInteraction,
                              decoration: InputDecoration(
                                labelText: ctx.t('materials.income_dialog.netto'),
                                suffixText: 'kg',
                                border: const OutlineInputBorder(),
                                isDense: true,
                              ),
                              validator: (v) => validateNettoKg(v,
                                  positiveMessage: ctx.t('materials.validation.positive_number')),
                              onChanged: (v) {
                                bruttoKey.currentState?.validate();
                              })),
                            const SizedBox(width: 10),
                            Expanded(child: TextFormField(
                              key: bruttoKey,
                              controller: bruttoCtrl,
                              focusNode: bruttoFocus,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              inputFormatters: const [_AmountInputFormatter()],
                              autovalidateMode: AutovalidateMode.onUserInteraction,
                              decoration: InputDecoration(
                                labelText: ctx.t('materials.income_dialog.brutto'),
                                suffixText: 'kg',
                                border: const OutlineInputBorder(),
                                isDense: true,
                              ),
                              validator: (v) => validateBruttoKg(v, nettoCtrl.text,
                                  positiveMessage: ctx.t('materials.validation.positive_number'),
                                  lessThanNettoMessage: ctx.t('materials.validation.brutto_min')))),
                          ]),
                          const SizedBox(height: 16),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(ctx.t('materials.income_dialog.document_section'),
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                          ),
                          const SizedBox(height: 6),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              TextFormField(
                                key: docKey,
                                controller: docCtrl,
                                focusNode: docFocus,
                                keyboardType: TextInputType.number,
                                inputFormatters: const [_DeclarationNumberInputFormatter()],
                                autovalidateMode: AutovalidateMode.onUserInteraction,
                                decoration: InputDecoration(
                                  labelText: ctx.t('materials.income_dialog.declaration'),
                                  hintText: '26003/22.06.2026/0051840',
                                  border: const OutlineInputBorder(),
                                  isDense: true,
                                ),
                                validator: (v) => declarationLiveError(
                                  v,
                                  requiredMessage: ctx.t('materials.validation.declaration_required'),
                                  incompleteMessage: ctx.t('materials.validation.declaration_incomplete'),
                                  invalidDateMessage: ctx.t('materials.validation.declaration_date'),
                                ),
                                onChanged: (v) {
                                  final parsed = parseDeclarationNumber(v);
                                  if (parsed != null && !dateManuallyEdited) {
                                    dateCtrl.text = _isoDate(parsed.date);
                                  }
                                },
                              ),
                              const SizedBox(height: 4),
                              Text(
                                ctx.t('materials.income_dialog.declaration_format'),
                                style: TextStyle(
                                  color: context.palette.secondaryText,
                                  fontSize: 11,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            key: permitKey,
                            controller: permitCtrl,
                            focusNode: permitFocus,
                            autovalidateMode: AutovalidateMode.onUserInteraction,
                            decoration: InputDecoration(
                              labelText: ctx.t('materials.income_dialog.permit'),
                              border: const OutlineInputBorder(),
                              isDense: true,
                            ),
                            validator: (v) => (v ?? '').trim().isEmpty
                                ? ctx.t('materials.validation.permit_required')
                                : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: dateCtrl,
                            decoration: InputDecoration(
                              labelText: ctx.t('materials.income_dialog.date'),
                              border: const OutlineInputBorder(),
                              isDense: true,
                            ),
                            onChanged: (v) => dateManuallyEdited = true,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(ctx.t('action.cancel')),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: context.palette.accent,
                          foregroundColor: context.palette.onAccent,
                        ),
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) {
                            if (nettoKey.currentState?.hasError ?? false) {
                              nettoFocus.requestFocus();
                            } else if (bruttoKey.currentState?.hasError ?? false) {
                              bruttoFocus.requestFocus();
                            } else if (docKey.currentState?.hasError ?? false) {
                              docFocus.requestFocus();
                            } else if (permitKey.currentState?.hasError ?? false) {
                              permitFocus.requestFocus();
                            }
                            return;
                          }
                          try {
                            final declaration = parseDeclarationNumber(docCtrl.text);
                            final docNumber =
                                declaration?.normalized ?? docCtrl.text.trim();
                            final Map<String, dynamic> payload = {
                              'raw_material_id': selectedMat,
                              'netto_kg': parseKgInput(nettoCtrl.text),
                              'brutto_kg': parseKgInput(bruttoCtrl.text),
                              'doc_number': docNumber,
                              'permit_number': permitCtrl.text.trim(),
                              'income_date': dateCtrl.text.trim(),
                              'source': 'import',
                            };
                            dynamic result;
                            if (editing) {
                              result = await _api.updateMaterialIncome(
                                  int.parse(income['id'].toString()), payload);
                            } else {
                              result = await _api.createMaterialIncome(payload);
                            }
                            if (ctx.mounted) Navigator.pop(ctx);
                            _loadAll();
                            _msgKey(editing
                                ? 'materials.msg.income_updated'
                                : 'materials.msg.income_added');
                            _showWarnings(result);
                          } catch (e) {
                            _msgKey('materials.msg.error',
                                args: [ApiErrorMessage.exceptionFromError(e).message], err: true);
                          }
                        },
                        child: Text(ctx.t('action.save')),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Material(
          color: context.palette.surface,
          child: TabBar(
            controller: _tabs,
            indicatorColor: context.palette.accent,
            labelColor: context.palette.accent,
            unselectedLabelColor: context.palette.secondaryText,
            tabs: [
              Tab(text: context.t('materials.tab.catalog')),
              Tab(text: context.t('materials.tab.incomes')),
            ],
          ),
        ),
        Expanded(
          child: _error != null
              ? _buildError()
              : _loading
                  ? const SkeletonList()
                  : TabBarView(controller: _tabs, children: [
                      _buildCatalog(),
                      _buildIncomes(),
                    ]),
        ),
      ],
    );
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
          onPressed: _loadAll,
          child: Text(context.t('common.retry')),
        ),
      ],
    ),
  );

  Widget _buildCatalog() {
    final visible = _stockOnly
        ? _materials.where((m) => _materialBalance(m) > 0).toList()
        : _materials;
    return Column(children: [
      _buildStockFilter(),
      Expanded(
        child: _materials.isEmpty
            ? _empty(context.t('materials.empty.no_materials'), Icons.science_outlined)
            : visible.isEmpty
                ? _empty(context.t('materials.empty.no_stock'), Icons.inventory_2_outlined)
                : RefreshIndicator(
                    onRefresh: _loadAll,
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 80),
                      itemCount: visible.length,
                      itemBuilder: (ctx, i) =>
                          FadeSlideIn(index: i, child: _materialCard(visible[i])),
                    ),
                  ),
      ),
    ]);
  }

  double _materialBalance(Map<String, dynamic> m) {
    final income = double.tryParse(m['total_income'].toString()) ?? 0;
    final expense = double.tryParse(m['total_expense'].toString()) ?? 0;
    return income - expense;
  }

  Widget _buildStockFilter() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      child: Row(children: [
        ChoiceChip(
          label: Text(context.t('materials.filter.all')),
          selected: !_stockOnly,
          showCheckmark: false,
          selectedColor: context.palette.accent.withValues(alpha: 0.15),
          side: BorderSide(color: !_stockOnly ? context.palette.accent : context.palette.border),
          labelStyle: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: context.palette.primaryText,
          ),
          onSelected: (_) => setState(() => _stockOnly = false),
        ),
        const SizedBox(width: 8),
        ChoiceChip(
          label: Text(context.t('materials.filter.in_stock')),
          selected: _stockOnly,
          showCheckmark: false,
          selectedColor: context.palette.accent.withValues(alpha: 0.15),
          side: BorderSide(color: _stockOnly ? context.palette.accent : context.palette.border),
          labelStyle: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: context.palette.primaryText,
          ),
          onSelected: (_) => setState(() => _stockOnly = true),
        ),
      ]),
    );
  }

  Widget _materialCard(Map<String, dynamic> m) {
    final income = double.tryParse(m['total_income'].toString()) ?? 0;
    final expense = double.tryParse(m['total_expense'].toString()) ?? 0;
    final balance = income - expense;
    final inStock = balance > 0;
    return Opacity(
      opacity: inStock || Theme.of(context).brightness == Brightness.dark ? 1 : 0.5,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: context.palette.surface,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(
              // keep: shaffof qora soya (karta sayosi)
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 6)],
        ),
        child: Stack(children: [
          Material(
            type: MaterialType.transparency,
            child: ListTile(
            onTap: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => MaterialDetailScreen(material: m))),
            leading: CircleAvatar(
              backgroundColor: context.palette.brand.withValues(alpha: 0.1),
              child: Icon(Icons.science, color: context.palette.brand)),
            title: Row(children: [
              Expanded(child: Text(m['name'], style: TextStyle(
                fontWeight: inStock ? FontWeight.bold : FontWeight.w500))),
              if (inStock)
                Container(
                  margin: const EdgeInsets.only(left: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: context.palette.success.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(context.t('materials.badge.available'), style: TextStyle(
                    fontSize: 9, color: context.palette.success, fontWeight: FontWeight.bold)),
                ),
            ]),
            subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if ((m['code'] ?? '').toString().isNotEmpty)
                Text(_fill(context.t('materials.badge.code'), ['${m['code']}']),
                    style: TextStyle(fontSize: 12, color: context.palette.muted)),
              Wrap(spacing: 4, runSpacing: 4, children: [
                _badge(
                    _fill(context.t('materials.badge.income'),
                        ['${income.toStringAsFixed(1)} ${m['unit']}']),
                    context.palette.success),
                _badge(
                    _fill(context.t('materials.badge.expense'),
                        ['${expense.toStringAsFixed(1)} ${m['unit']}']),
                    context.palette.warning),
                _badge(
                    _fill(context.t('materials.badge.balance'),
                        ['${balance.toStringAsFixed(1)} ${m['unit']}']),
                    balance < 0 ? context.palette.danger : context.palette.brand),
              ]),
            ]),
            isThreeLine: true,
            ),
          ),
          if (inStock)
            Positioned(
              left: 0,
              top: 10,
              bottom: 10,
              child: Container(
                width: 4,
                decoration: BoxDecoration(
                  color: context.palette.success,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
        ]),
      ),
    );
  }

  Widget _buildIncomes() {
    if (_incomes.isEmpty) {
      return _empty(context.t('materials.empty.no_incomes'), Icons.input_outlined);
    }
    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 80),
        itemCount: _incomes.length,
        itemBuilder: (ctx, i) {
          final inc = _incomes[i];
          return FadeSlideIn(index: i, child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(color: context.palette.surface, borderRadius: BorderRadius.circular(12),
              boxShadow: [BoxShadow(
                  // keep: shaffof qora soya
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 6)]),
            child: Material(
              type: MaterialType.transparency,
              child: ListTile(
              leading: CircleAvatar(
                backgroundColor: context.palette.success.withValues(alpha: 0.12),
                child: Icon(Icons.arrow_downward, color: context.palette.success)),
              title: Row(children: [
                Expanded(
                  child: Text(inc['material_name'] ?? '',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ]),
              subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                    _fill(context.t('materials.income.netto_brutto'), [
                      '${inc['netto_kg']}',
                      '${inc['brutto_kg'] ?? '-'}',
                    ]),
                    style: const TextStyle(fontSize: 12)),
                Text(
                    _fill(context.t('materials.income.declaration_permit'), [
                      '${inc['doc_number']}',
                      '${inc['permit_number'] ?? '-'}',
                    ]),
                    style: TextStyle(fontSize: 11, color: context.palette.muted)),
                Text(_fill(context.t('materials.income.date'), [_fmtDate(inc['income_date'])]),
                    style: TextStyle(fontSize: 11, color: context.palette.muted)),
              ]),
              isThreeLine: true,
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                  tooltip: context.t('materials.tooltip.edit'),
                  icon: Icon(Icons.edit_outlined, color: context.palette.chipBlue),
                  onPressed: () => _addIncomeDialog(inc),
                ),
                IconButton(
                  icon: Icon(Icons.delete_outlined, color: context.palette.danger),
                  onPressed: () async {
                    if (_deletingId == inc['id']) {
                      return;
                    }
                    await _deleteIncome(inc);
                  },
                ),
              ]),
            ),
          ),
          ));
        },
      ),
    );
  }

  Widget _empty(String text, IconData icon) => Center(child: Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [Icon(icon, size: 60, color: context.palette.muted),
      const SizedBox(height: 12),
      Text(text, style: TextStyle(color: context.palette.muted))]));

  Widget _badge(String text, Color color) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.only(right: 4, top: 3),
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.17 : 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(text,
          style: TextStyle(fontSize: 9, color: color, fontWeight: FontWeight.w600)));
  }
}

// ─── MATERIAL DETAIL SCREEN ──────────────────────────────────────────────────

class MaterialDetailScreen extends StatefulWidget {
  final Map<String, dynamic> material;
  const MaterialDetailScreen({super.key, required this.material});
  @override
  State<MaterialDetailScreen> createState() => _MaterialDetailScreenState();
}

class _MaterialDetailScreenState extends State<MaterialDetailScreen> {
  final ApiService _api = ApiService();
  List<Map<String, dynamic>> _expenses = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final lang = LangController.instance;
    lang.removeListener(_onLangChanged);
    lang.addListener(_onLangChanged);
  }

  void _onLangChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    LangController.instance.removeListener(_onLangChanged);
    super.dispose();
  }

  List<Map<String, dynamic>> _linkedProducts = [];
  int? _deletingLinkId;

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await _api.getMaterialExpenses(materialId: widget.material['id'] as int);
      final linked = await _api.getProductMaterialsByMaterial(widget.material['id'] as int);
      if (mounted) setState(() {
        _expenses = data;
        _linkedProducts = linked;
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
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

  List<Map<String, dynamic>> get _groupedExpenses {
    final Map<int, Map<String, dynamic>> grouped = {};
    for (final e in _expenses) {
      final orderId = e['order_id'] as int? ?? -1;
      final kg = double.tryParse(e['quantity_kg']?.toString() ?? '') ?? 0;
      if (!grouped.containsKey(orderId)) {
        grouped[orderId] = {
          'order_id': orderId,
          'order_number': e['order_number'],
          'expense_date': e['expense_date'] ?? e['created_at'],
          'total_kg': 0.0,
        };
      }
      grouped[orderId]!['total_kg'] = (grouped[orderId]!['total_kg'] as double) + kg;
    }
    final list = grouped.values.toList();
    list.sort((a, b) => (b['expense_date'] ?? '').toString().compareTo((a['expense_date'] ?? '').toString()));
    return list;
  }

  Future<void> _addProductLink() async {
    List<Product> allProducts = [];
    try {
      allProducts = await _api.getProducts();
    } catch (e) {
      if (mounted) {
        _msgKey('materials.attach.load_products_error',
            args: [ApiErrorMessage.exceptionFromError(e).message], err: true);
      }
      return;
    }
    if (!mounted) return;

    Product? selectedProduct;
    final gramsCtrl = TextEditingController();
    final dateCtrl = TextEditingController();
    final productSearchCtrl = TextEditingController();
    bool isActive = true;
    int mode = 0;
    CategoryOption? selectedCategory;
    List<Product> categoryProducts = const [];
    Set<String> selectedBarcodes = <String>{};
    List<CategoryOption> categoryOptions = const [];
    String? categoriesError;
    bool categoriesLoading = false;
    final attachedBarcodes = _linkedProducts
        .map((item) => item['product_barcode']?.toString().trim() ?? '')
        .where((barcode) => barcode.isNotEmpty)
        .toSet();
    final formKey = GlobalKey<FormState>();

    showDialog(context: context, builder: (ctx) {
      return ListenableBuilder(
        listenable: LangController.instance,
        builder: (ctx, _) => StatefulBuilder(
        builder: (ctx, setS) {
          final candidates = buildBulkAttachCandidates(
            categoryProducts,
            attachedBarcodes,
            selectedBarcodes: selectedBarcodes,
          );
          final selectable = candidates.where((item) => !item.attached).toList();
          final allSelected = selectable.isNotEmpty &&
              selectable.every((item) => selectedBarcodes.contains(item.barcode));
          final query = productSearchCtrl.text.trim().toLowerCase();
          final visible = query.isEmpty
              ? candidates
              : candidates
                  .where((item) =>
                      item.name.toLowerCase().contains(query) ||
                      item.barcode.toLowerCase().contains(query))
                  .toList();

          Future<void> ensureCategories() async {
            if (categoryOptions.isNotEmpty || categoriesLoading || categoriesError != null) return;
            final noCategoryText = ctx.t('materials.attach.no_category');
            final loadErrorTemplate = ctx.t('materials.attach.load_categories_error');
            categoriesLoading = true;
            if (ctx.mounted) setS(() {});
            try {
              categoryOptions = buildCategoryOptions(await _api.getCategoryTree());
              if (categoryOptions.isEmpty) categoriesError = noCategoryText;
            } catch (e) {
              categoriesError = _fill(loadErrorTemplate, [ApiErrorMessage.exceptionFromError(e).message]);
            }
            categoriesLoading = false;
            if (ctx.mounted) setS(() {});
          }

          Future<void> loadCategoryProducts(CategoryOption picked) async {
            try {
              final loaded = await _api.getProducts(categoryId: picked.id);
              if (!ctx.mounted) return;
              setS(() {
                categoryProducts = loaded;
                selectedBarcodes = buildBulkAttachCandidates(loaded, attachedBarcodes)
                    .where((item) => !item.attached)
                    .map((item) => item.barcode)
                    .toSet();
              });
            } catch (e) {
              if (mounted) {
                _msgKey('materials.attach.load_products_error',
                    args: [ApiErrorMessage.exceptionFromError(e).message], err: true);
              }
            }
          }

          return AlertDialog(
            title: Text(ctx.t('materials.attach.title'), style: const TextStyle(fontWeight: FontWeight.bold)),
            content: SizedBox(
              width: 400,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: SegmentedButton<int>(
                        segments: [
                          ButtonSegment<int>(value: 0, label: Text(ctx.t('materials.attach.mode_single'))),
                          ButtonSegment<int>(value: 1, label: Text(ctx.t('materials.attach.mode_category'))),
                        ],
                        selected: {mode},
                        onSelectionChanged: (values) {
                          final next = values.first;
                          setS(() => mode = next);
                          if (next == 1) ensureCategories();
                        },
                      ),
                    ),
                    if (mode == 0) ...[
                      Autocomplete<Product>(
                        displayStringForOption: (p) => p.name,
                        optionsBuilder: (textEditingValue) {
                          final q = textEditingValue.text.trim().toLowerCase();
                          if (q.isEmpty) return const Iterable<Product>.empty();
                          return allProducts.where((p) =>
                            p.name.toLowerCase().contains(q) || p.barcode.contains(q));
                        },
                        onSelected: (p) => setS(() => selectedProduct = p),
                        optionsViewBuilder: (context, onSelected, options) => Align(
                          alignment: Alignment.topLeft,
                          child: Material(
                            elevation: 4,
                            child: SizedBox(
                              width: 352,
                              height: 220,
                              child: ListView.builder(
                                padding: EdgeInsets.zero,
                                itemCount: options.length,
                                itemBuilder: (context, i) {
                                  final p = options.elementAt(i);
                                  return ListTile(
                                    dense: true,
                                    title: Text(p.name, style: const TextStyle(fontSize: 13)),
                                    subtitle: Text(p.barcode, style: TextStyle(fontSize: 11, color: context.palette.muted)),
                                    onTap: () => onSelected(p),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                        fieldViewBuilder: (context, controller, focusNode, onSubmit) => TextFormField(
                          controller: controller,
                          focusNode: focusNode,
                          decoration: InputDecoration(
                            labelText: ctx.t('materials.attach.product_name'),
                            hintText: ctx.t('materials.attach.search_hint'),
                            border: const OutlineInputBorder(), isDense: true,
                          ),
                          validator: (v) => selectedProduct == null
                              ? ctx.t('materials.attach.select_product')
                              : null,
                        ),
                      ),
                      if (selectedProduct != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(_fill(ctx.t('materials.attach.barcode'), [selectedProduct!.barcode]),
                              style: TextStyle(fontSize: 11, color: context.palette.muted)),
                        ),
                    ],
                    if (mode == 1) ...[
                      ListTile(
                        dense: true,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(color: context.palette.border),
                        ),
                        title: Text(
                          selectedCategory?.label ?? ctx.t('materials.attach.category'),
                          style: const TextStyle(fontSize: 13),
                        ),
                        subtitle: selectedCategory == null
                            ? Text(ctx.t('materials.attach.category_hint'), style: const TextStyle(fontSize: 11))
                            : null,
                        trailing: const Icon(Icons.search, size: 20),
                        onTap: () async {
                          await ensureCategories();
                          if (categoriesError != null) {
                            if (mounted) _msg(categoriesError!, err: true);
                            return;
                          }
                          if (categoryOptions.isEmpty || !ctx.mounted) return;
                          final picked = await showCategoryPicker(
                            ctx,
                            options: categoryOptions,
                            current: selectedCategory,
                          );
                          if (picked == null || !ctx.mounted) return;
                          setS(() {
                            selectedCategory = picked;
                            categoryProducts = const [];
                            selectedBarcodes = <String>{};
                            productSearchCtrl.clear();
                          });
                          await loadCategoryProducts(picked);
                        },
                      ),
                      if (categoriesError != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(categoriesError!,
                              style: TextStyle(fontSize: 11, color: context.palette.danger)),
                        ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: productSearchCtrl,
                        onChanged: (_) => setS(() {}),
                        decoration: InputDecoration(
                          hintText: ctx.t('materials.attach.filter_hint'),
                          prefixIcon: const Icon(Icons.search, size: 20),
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(children: [
                          Text(
                              _fill(ctx.t('materials.attach.selected'),
                                  ['${selectedBarcodes.length}', '${candidates.length}']),
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                          const Spacer(),
                          TextButton(
                            onPressed: selectable.isEmpty
                                ? null
                                : () => setS(() {
                                    if (allSelected) {
                                      selectedBarcodes.clear();
                                    } else {
                                      selectedBarcodes.addAll(
                                          selectable.map((item) => item.barcode));
                                    }
                                  }),
                            child: Text(allSelected
                                ? ctx.t('materials.attach.unselect_all')
                                : ctx.t('materials.attach.select_all')),
                          ),
                        ]),
                      ),
                      SizedBox(
                        height: 220,
                        child: visible.isEmpty
                            ? Center(
                                child: Text(
                                  selectedCategory == null
                                      ? ctx.t('materials.attach.choose_category_first')
                                      : ctx.t('materials.attach.no_products'),
                                  style: TextStyle(
                                    color: context.palette.muted,
                                    fontSize: 12,
                                  ),
                                ),
                              )
                            : ListView.builder(
                                itemCount: visible.length,
                                itemBuilder: (context, index) {
                                  final item = visible[index];
                                  final checked = selectedBarcodes.contains(item.barcode);
                                  return ListTile(
                                    dense: true,
                                    enabled: !item.attached,
                                    selected: !item.attached && checked,
                                    selectedTileColor: context.palette.surfaceVariant,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    title: Text(item.name,
                                        style: item.attached
                                            ? TextStyle(fontSize: 13, color: context.palette.muted)
                                            : const TextStyle(fontSize: 13)),
                                    subtitle: Text(item.barcode,
                                        style: TextStyle(fontSize: 11, color: context.palette.muted)),
                                    trailing: item.attached
                                        ? Text(ctx.t('materials.attach.attached'),
                                            style: TextStyle(fontSize: 10, color: context.palette.muted))
                                        : Icon(
                                            checked
                                                ? Icons.check_box
                                                : Icons.check_box_outline_blank,
                                            color: context.palette.accent,
                                            size: 20,
                                          ),
                                    onTap: item.attached
                                        ? null
                                        : () => setS(() {
                                            if (!selectedBarcodes.add(item.barcode)) {
                                              selectedBarcodes.remove(item.barcode);
                                            }
                                          }),
                                  );
                                },
                              ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: gramsCtrl,
                      decoration: InputDecoration(
                        labelText: ctx.t('materials.attach.grams'),
                        border: const OutlineInputBorder(),
                        isDense: true,
                        suffixText: 'g',
                      ),
                      keyboardType: TextInputType.number,
                      inputFormatters: mode == 1
                          ? const [_AmountInputFormatter()]
                          : const <TextInputFormatter>[],
                      validator: (v) => mode == 0
                          ? (v == null || v.isEmpty
                              ? ctx.t('materials.validation.required')
                              : null)
                          : (normalizeGramsText(v) == null
                              ? ctx.t('materials.attach.grams_invalid')
                              : null),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: dateCtrl,
                      decoration: InputDecoration(
                        labelText: ctx.t('materials.attach.active_from'),
                        border: const OutlineInputBorder(),
                        isDense: true,
                        hintText: ctx.t('materials.attach.active_from_hint'),
                      ),
                      validator: mode == 1
                          ? (v) => validateActiveFromText(
                                v,
                                formatMessage: ctx.t('materials.validation.date_format'),
                                invalidDateMessage: ctx.t('materials.validation.date_invalid'),
                              )
                          : null,
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      title: Text(ctx.t('materials.attach.active'),
                          style: const TextStyle(fontSize: 14)),
                      subtitle: Text(
                        isActive
                            ? ctx.t('materials.attach.active_on')
                            : ctx.t('materials.attach.active_off'),
                        style: const TextStyle(fontSize: 12),
                      ),
                      value: isActive,
                      onChanged: (v) => setS(() => isActive = v),
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                    ),
                  ]),
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.t('action.cancel'))),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.palette.accent,
                  foregroundColor: context.palette.onAccent,
                ),
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  if (mode == 1) {
                    if (selectedCategory == null) {
                      _msgKey('materials.attach.category_required', err: true);
                      return;
                    }
                    final payloadResult = buildBulkAttachPayload(
                      categoryId: selectedCategory!.id,
                      gramsText: gramsCtrl.text,
                      activeFromText: dateCtrl.text,
                      isActive: isActive,
                      candidates: candidates,
                      gramsErrorMessage: ctx.t('materials.validation.grams_invalid'),
                      emptySelectionMessage: ctx.t('materials.validation.select_at_least_one'),
                      formatMessage: ctx.t('materials.validation.date_format'),
                      invalidDateMessage: ctx.t('materials.validation.date_invalid'),
                    );
                    if (payloadResult.error != null) {
                      _msg(payloadResult.error!, err: true);
                      return;
                    }
                    try {
                      final response = await _api.bulkAttachProducts(
                        widget.material['id'] as int,
                        payloadResult.payload!,
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (!mounted) return;
                      await _load();
                      if (mounted) _msg(bulkAttachMessage(response, template: context.t('materials.msg.bulk_result')));
                    } catch (e) {
                      if (mounted) {
                        _msgKey('materials.msg.error',
                            args: [ApiErrorMessage.exceptionFromError(e).message], err: true);
                      }
                    }
                    return;
                  }
                  try {
                    await _api.createProductMaterial({
                      'product_barcode': selectedProduct!.barcode,
                      'raw_material_id': widget.material['id'],
                      'grams_per_unit': double.parse(gramsCtrl.text),
                      'is_active': isActive,
                      'active_from': dateCtrl.text.trim().isEmpty ? null : dateCtrl.text.trim(),
                    });
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (!mounted) return;
                    await _load();
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(context.t('materials.msg.attached')),
                          backgroundColor: context.palette.success));
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(_fill(
                              context.t('materials.msg.error'),
                              [ApiErrorMessage.exceptionFromError(e).message])),
                          backgroundColor: context.palette.danger));
                    }
                  }
                },
                child: Text(mode == 1
                    ? _fill(ctx.t('materials.attach.submit_bulk'), ['${selectedBarcodes.length}'])
                    : ctx.t('materials.attach.submit')),
              ),
            ],
          );
        },
      ),
      );
    });
  }

  Future<void> _editProductLink(Map<String, dynamic> link, double grams) async {
    try {
      await _api.updateProductMaterial(link['id'] as int, grams);
      _msgKey('materials.msg.grams_updated');
      await _load();
    } catch (e) {
      _msgKey('materials.msg.error',
          args: [ApiErrorMessage.exceptionFromError(e).message], err: true);
    }
  }

  Future<void> _deleteProductLink(Map<String, dynamic> link) async {
    final id = link['id'] as int;
    if (_deletingLinkId == id) {
      return;
    }
    bool? confirmed = await showConfirmDeleteDialog(
      context: context,
      title: context.t('materials.delete_link.title'),
      warningText: context.t('materials.delete.warning'),
      confirmText: context.t('action.delete'),
      cancelText: context.t('action.cancel'),
      children: [
        _deleteInfoRow(context, context.t('materials.delete_link.name'),
            link['product_name']?.toString() ?? context.t('materials.link.unknown')),
        _deleteInfoRow(context, context.t('materials.delete_link.link'),
            "${widget.material['name'] ?? ''} -> ${link['product_name'] ?? ''}"),
      ],
    );
    if (confirmed != true) {
      return;
    }
    if (!mounted) {
      return;
    }
    setState(() => _deletingLinkId = id);
    try {
      await _api.deleteProductMaterial(id);
      _msgKey('materials.msg.link_removed');
      await _load();
    } on ApiException catch (e) {
      if (mounted) {
        _msg(e.message, err: true);
      }
    } catch (e) {
      if (mounted) {
        _msgKey('materials.msg.error',
            args: [ApiErrorMessage.exceptionFromError(e).message], err: true);
      }
    } finally {
      if (mounted) {
        setState(() => _deletingLinkId = null);
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    final income = double.tryParse(widget.material['total_income'].toString()) ?? 0;
    final expense = double.tryParse(widget.material['total_expense'].toString()) ?? 0;
    final balance = income - expense;

    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        backgroundColor: context.palette.surface, foregroundColor: context.palette.primaryText,
        title: Text(widget.material['name']),
        actions: [
          IconButton(
              icon: const Icon(Icons.link),
              tooltip: context.t('materials.attach.title'),
              onPressed: _addProductLink),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      body: Column(children: [
        Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: context.palette.surface, borderRadius: BorderRadius.circular(12)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if ((widget.material['code'] ?? '').toString().isNotEmpty)
              Text(_fill(context.t('materials.badge.code'), ['${widget.material['code']}']),
                  style: TextStyle(color: context.palette.muted)),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
              _statItem(context.t('materials.detail.income'),
                  '${income.toStringAsFixed(2)} ${widget.material['unit']}', context.palette.success),
              _statItem(context.t('materials.detail.expense'),
                  '${expense.toStringAsFixed(2)} ${widget.material['unit']}', context.palette.warning),
              _statItem(context.t('materials.detail.balance'),
                  '${balance.toStringAsFixed(2)} ${widget.material['unit']}',
                  balance < 0 ? context.palette.danger : context.palette.brand),
            ]),
          ]),
        ),
        // Biriktirilgan mahsulotlar
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(children: [
            Text(context.t('materials.detail.linked_products'),
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const Spacer(),
            Text(_fill(context.t('materials.detail.count'), ['${_linkedProducts.length}']),
                style: TextStyle(color: context.palette.muted, fontSize: 12)),
          ]),
        ),
        if (_linkedProducts.isNotEmpty)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: _linkedProducts
                  .map((p) => LinkedProductCard(
                        product: p,
                        onEdit: (grams) => _editProductLink(p, grams),
                        onDelete: () => _deleteProductLink(p),
                      ))
                  .toList(),
            ),
          ),
        const Divider(height: 1),
        // Rasxod tarixi
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Row(children: [
            Text(context.t('materials.detail.expense_history'),
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const Spacer(),
            IconButton(icon: const Icon(Icons.refresh, size: 20), onPressed: _load),
          ]),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _expenses.isEmpty
                  ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.history, size: 50, color: context.palette.muted),
                      const SizedBox(height: 8),
                      Text(context.t('materials.detail.no_expenses'),
                          style: TextStyle(color: context.palette.muted)),
                    ]))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                      itemCount: _groupedExpenses.length,
                      itemBuilder: (ctx, i) {
                        final e = _groupedExpenses[i];
                        final dateStr = (e['expense_date'] ?? '').toString();
                        final dateShort = dateStr.length >= 10 ? dateStr.substring(0, 10) : dateStr;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          decoration: BoxDecoration(color: context.palette.surface, borderRadius: BorderRadius.circular(10)),
                          child: Material(
                            type: MaterialType.transparency,
                            child: ListTile(
                            dense: true,
                            leading: Icon(Icons.arrow_upward, color: context.palette.warning, size: 20),
                            title: Text(_fill(context.t('materials.detail.order'), ['${e['order_number'] ?? '-'}']),
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                            subtitle: Text(dateShort,
                                style: const TextStyle(fontSize: 11)),
                            trailing: Text("${(e['total_kg'] as double).toStringAsFixed(3)} kg",
                                style: TextStyle(fontWeight: FontWeight.bold, color: context.palette.warning)),
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ]),
    );
  }

  Widget _statItem(String label, String value, Color color) => Column(children: [
    Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: color)),
    const SizedBox(height: 2),
    Text(label, style: TextStyle(fontSize: 11, color: context.palette.secondaryText)),
  ]);
}
