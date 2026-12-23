import 'package:flutter/material.dart';
import '../models/partner.dart';
import '../core/app_shell_controller.dart';
import '../core/api_error_message.dart';
import '../services/api_service.dart';
import '../theme/app_palette.dart';
import '../widgets/app_motion.dart';
import '../widgets/app_skeleton.dart';
import '../i18n/app_lang.dart';
import '../i18n/translate.dart';

String _fill(String text, List<String> args) {
  var out = text;
  for (var i = 0; i < args.length; i++) {
    out = out.replaceAll('{$i}', args[i]);
  }
  return out;
}

class PartnersScreen extends StatefulWidget {
  const PartnersScreen({super.key});

  @override
  State<PartnersScreen> createState() => _PartnersScreenState();
}

class _PartnersScreenState extends State<PartnersScreen> {
  final ApiService _api = ApiService();
  List<PartnerModel> _partners = [];
  Map<int, int> _orderCounts = {};
  bool _ordersLoaded = false;
  bool _isLoading = true;
  String? _error;
  bool _partnersLoaded = false;
  AppShellController? _shellController;

  @override
  void initState() {
    super.initState();
    _loadPartners();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = AppShellControllerScope.maybeOf(context);
    if (!identical(controller, _shellController)) {
      _shellController?.unregister('partners');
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
      'partners',
      PageChrome(
        title: context.t('nav.partners'),
        count: _partnersLoaded ? _partners.length : null,
        primaryLabel: context.t('partners.action.add_partner'),
        onPrimary: () => _showPartnerDialog(),
        onRefresh: _loadPartners,
      ),
    );
  }

  @override
  void dispose() {
    LangController.instance.removeListener(_onLangChanged);
    _shellController?.unregister('partners');
    super.dispose();
  }

  Future<void> _loadPartners() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _ordersLoaded = false;
      _orderCounts = {};
    });

    List<PartnerModel> partners;
    try {
      partners = await _api.getPartners();
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = ApiErrorMessage.exceptionFromError(e).message;
          _isLoading = false;
        });
      }
      return;
    }

    if (!mounted) return;
    setState(() {
      _partners = partners;
      _isLoading = false;
      _partnersLoaded = true;
    });
    _updatePageChrome();

    try {
      final orders = await _api.getOrders();
      final counts = <int, int>{};
      for (final order in orders) {
        final partnerId = order.partnerId;
        if (partnerId != null) {
          counts[partnerId] = (counts[partnerId] ?? 0) + 1;
        }
      }
      if (mounted) {
        setState(() {
          _orderCounts = counts;
          _ordersLoaded = true;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _ordersLoaded = false);
      }
    }
  }

  void _showMsg(String msg, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? context.palette.danger : context.palette.success,
    ));
  }

  void _showPartnerDialog({PartnerModel? existing}) {
    final firmaNomiCtrl = TextEditingController(text: existing?.firmaNomi ?? '');
    final firmaTuriCtrl = TextEditingController(text: existing?.firmaTuri ?? '');
    final shartnomaRaqamiCtrl = TextEditingController(text: existing?.shartnomaRaqami ?? '');
    final davlatiCtrl = TextEditingController(text: existing?.davlati ?? '');
    final yuridikManzilCtrl = TextEditingController(text: existing?.yuridikManzil ?? '');
    final innKppCtrl = TextEditingController(text: existing?.innKpp ?? '');
    final bankNomiCtrl = TextEditingController(text: existing?.bankNomi ?? '');
    final bankManziliCtrl = TextEditingController(text: existing?.bankManzili ?? '');
    final hisobRaqamiCtrl = TextEditingController(text: existing?.hisobRaqami ?? '');
    final swiftBikCtrl = TextEditingController(text: existing?.swiftBik ?? '');
    final direktorIsmiCtrl = TextEditingController(text: existing?.direktorIsmi ?? '');
    final formKey = GlobalKey<FormState>();
    bool faolligi = existing?.faolligi ?? true;
    bool isSaving = false;
    String? selectedDate =
        (existing?.shartnomaSanasi != null && existing!.shartnomaSanasi!.length >= 10)
            ? existing.shartnomaSanasi!.substring(0, 10)
            : null;

    showDialog(
      context: context,
      builder: (ctx) => ListenableBuilder(
        listenable: LangController.instance,
        builder: (ctx, _) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(
              existing == null
                  ? ctx.t('partners.dialog.add_title')
                  : ctx.t('partners.dialog.edit_title'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          content: SizedBox(
            width: 400,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  TextFormField(
                    controller: firmaNomiCtrl,
                    decoration: InputDecoration(
                      labelText: ctx.t('partners.dialog.company_name'),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    validator: (v) => v == null || v.isEmpty
                        ? ctx.t('partners.validation.required')
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: firmaTuriCtrl,
                    decoration: InputDecoration(
                      labelText: ctx.t('partners.dialog.company_type'),
                      hintText: ctx.t('partners.dialog.company_type_hint'),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: shartnomaRaqamiCtrl,
                    decoration: InputDecoration(
                      labelText: ctx.t('partners.dialog.contract_number'),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: davlatiCtrl,
                    decoration: InputDecoration(
                      labelText: ctx.t('partners.dialog.country'),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Align(alignment: Alignment.centerLeft,
                      child: Text(ctx.t('partners.dialog.requisites'),
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: context.palette.secondaryText))),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: yuridikManzilCtrl,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: ctx.t('partners.dialog.legal_address'),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: innKppCtrl,
                    decoration: InputDecoration(
                      labelText: ctx.t('partners.dialog.inn_kpp'),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: bankNomiCtrl,
                    decoration: InputDecoration(
                      labelText: ctx.t('partners.dialog.bank_name'),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: bankManziliCtrl,
                    decoration: InputDecoration(
                      labelText: ctx.t('partners.dialog.bank_address'),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: TextFormField(
                      controller: hisobRaqamiCtrl,
                      decoration: InputDecoration(
                        labelText: ctx.t('partners.dialog.account_number'),
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    )),
                    const SizedBox(width: 10),
                    Expanded(child: TextFormField(
                      controller: swiftBikCtrl,
                      decoration: InputDecoration(
                        labelText: ctx.t('partners.dialog.swift_bik'),
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                    )),
                  ]),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: direktorIsmiCtrl,
                    decoration: InputDecoration(
                      labelText: ctx.t('partners.dialog.director_name'),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: DateTime.tryParse(selectedDate ?? '') ?? DateTime.now(),
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) {
                        setS(() => selectedDate = picked.toIso8601String().substring(0, 10));
                      }
                    },
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: ctx.t('partners.dialog.contract_date'),
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                      child: Text(selectedDate ??
                          ctx.t('partners.dialog.not_selected')),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(children: [
                    Switch(
                      value: faolligi,
                      onChanged: (v) => setS(() => faolligi = v),
                      activeColor: context.palette.accent,
                    ),
                    Text(faolligi
                        ? ctx.t('partners.status.active')
                        : ctx.t('partners.status.inactive')),
                  ]),
                ]),
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(ctx.t('action.cancel'))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: context.palette.accent, foregroundColor: context.palette.onAccent),
              onPressed: isSaving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setS(() => isSaving = true);
                      final data = {
                        'firma_nomi': firmaNomiCtrl.text.trim(),
                        'firma_turi': firmaTuriCtrl.text.trim().isEmpty ? null : firmaTuriCtrl.text.trim(),
                        'shartnoma_raqami':
                            shartnomaRaqamiCtrl.text.trim().isEmpty ? null : shartnomaRaqamiCtrl.text.trim(),
                        'davlati': davlatiCtrl.text.trim().isEmpty ? null : davlatiCtrl.text.trim(),
                        'faolligi': faolligi,
                        'shartnoma_sanasi': selectedDate,
                        'yuridik_manzil': yuridikManzilCtrl.text.trim().isEmpty ? null : yuridikManzilCtrl.text.trim(),
                        'inn_kpp': innKppCtrl.text.trim().isEmpty ? null : innKppCtrl.text.trim(),
                        'bank_nomi': bankNomiCtrl.text.trim().isEmpty ? null : bankNomiCtrl.text.trim(),
                        'bank_manzili': bankManziliCtrl.text.trim().isEmpty ? null : bankManziliCtrl.text.trim(),
                        'hisob_raqami': hisobRaqamiCtrl.text.trim().isEmpty ? null : hisobRaqamiCtrl.text.trim(),
                        'swift_bik': swiftBikCtrl.text.trim().isEmpty ? null : swiftBikCtrl.text.trim(),
                        'direktor_ismi': direktorIsmiCtrl.text.trim().isEmpty ? null : direktorIsmiCtrl.text.trim(),
                      };
                      final addedMsg = ctx.t('partners.msg.added');
                      final updatedMsg = ctx.t('partners.msg.updated');
                      final errorTemplate = ctx.t('partners.msg.error');
                      try {
                        if (existing == null) {
                          await _api.createPartner(data);
                        } else {
                          await _api.updatePartner(existing.id, data);
                        }
                        if (ctx.mounted) Navigator.pop(ctx);
                        _showMsg(existing == null ? addedMsg : updatedMsg);
                        _loadPartners();
                      } catch (e) {
                        setS(() => isSaving = false);
                        _showMsg(
                            _fill(errorTemplate, [ApiErrorMessage.exceptionFromError(e).message]),
                            isError: true);
                      }
                    },
              child: isSaving
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: context.palette.onAccent))
                  : Text(existing == null
                      ? ctx.t('action.add')
                      : ctx.t('action.save')),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Future<void> _confirmDelete(PartnerModel partner) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => ListenableBuilder(
        listenable: LangController.instance,
        builder: (ctx, _) => AlertDialog(
        title: Text(ctx.t('action.delete')),
        content: Text(_fill(ctx.t('partners.delete.message'), [partner.firmaNomi])),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ctx.t('action.cancel'))),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.t('action.delete'),
                style: TextStyle(color: context.palette.danger)),
          ),
        ],
        ),
      ),
    );
    if (confirm != true || !mounted) return;
    final deletedMsg = context.t('partners.msg.deleted');
    final errorTemplate = context.t('partners.msg.error');
    try {
      await _api.deletePartner(partner.id);
      _showMsg(deletedMsg);
      _loadPartners();
    } catch (e) {
      _showMsg(_fill(errorTemplate, [ApiErrorMessage.exceptionFromError(e).message]), isError: true);
    }
  }

  Widget _orderCountChip(PartnerModel p) {
    final text = _fill(
      context.t('partners.orders'),
      [_ordersLoaded ? '${_orderCounts[p.id] ?? 0}' : '-'],
    );
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: context.palette.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          color: context.palette.accent,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _isLoading
          ? const SkeletonList()
          : _error != null
              ? Center(child: Text(_fill(context.t('partners.load_error'), ['$_error'])))
              : _partners.isEmpty
                  ? Center(
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.handshake_outlined, size: 60, color: context.palette.muted),
                        const SizedBox(height: 12),
                        Text(context.t('partners.empty'),
                            style: TextStyle(color: context.palette.secondaryText, fontSize: 15)),
                      ]),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadPartners,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: _partners.length,
                        itemBuilder: (ctx, i) {
                          final p = _partners[i];
                          final subtitleParts = <String>[
                            if ((p.firmaTuri ?? '').isNotEmpty) p.firmaTuri!,
                            if ((p.davlati ?? '').isNotEmpty) p.davlati!,
                            if ((p.shartnomaRaqami ?? '').isNotEmpty)
                              _fill(context.t('partners.contract'),
                                  [p.shartnomaRaqami!]),
                          ];
                          return FadeSlideIn(index: i, child: Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: context.palette.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: context.palette.accent.withValues(alpha: 0.15)),
                            ),
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: p.faolligi ? context.palette.success.withValues(alpha: 0.12) : context.palette.surfaceVariant,
                                child: Icon(Icons.business, color: p.faolligi ? context.palette.success : context.palette.muted),
                              ),
                              title: Text(p.firmaNomi, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(subtitleParts.join(' • '), style: const TextStyle(fontSize: 12)),
                                  _orderCountChip(p),
                                ],
                              ),
                              isThreeLine: true,
                              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                                if (!p.faolligi)
                                  Container(
                                    margin: const EdgeInsets.only(right: 6),
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: context.palette.surfaceVariant,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(context.t('partners.status.inactive'),
                                        style: const TextStyle(fontSize: 10)),
                                  ),
                                IconButton(
                                  tooltip: context.t('partners.tooltip.edit'),
                                  icon: Icon(Icons.edit, size: 20, color: context.palette.accent),
                                  onPressed: () => _showPartnerDialog(existing: p),
                                ),
                                IconButton(
                                  tooltip: context.t('partners.tooltip.delete'),
                                  icon: Icon(Icons.delete_outline, size: 20, color: context.palette.danger),
                                  onPressed: () => _confirmDelete(p),
                                ),
                              ]),
                            ),
                          ));
                        },
                      ),
                    );
  }
}
