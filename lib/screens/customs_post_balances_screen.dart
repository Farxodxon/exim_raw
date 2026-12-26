// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../core/api_error_message.dart';
import '../core/number_format.dart';
import '../i18n/app_lang.dart';
import '../i18n/translate.dart';
import '../models/customs_post_balances.dart';
import '../services/api_service.dart';
import '../theme/app_palette.dart';
import '../utils/date_format.dart';
import '../widgets/app_card.dart';
import '../widgets/app_motion.dart';
import '../widgets/app_skeleton.dart';

String _fill(String text, List<String> args) {
  var out = text;
  for (var i = 0; i < args.length; i++) {
    out = out.replaceAll('{$i}', args[i]);
  }
  return out;
}

class CustomsPostBalancesScreen extends StatefulWidget {
  final String code;
  final String name;

  const CustomsPostBalancesScreen({
    super.key,
    required this.code,
    required this.name,
  });

  @override
  State<CustomsPostBalancesScreen> createState() =>
      _CustomsPostBalancesScreenState();
}

class _CustomsPostBalancesScreenState extends State<CustomsPostBalancesScreen> {
  final ApiService _api = ApiService();
  CustomsPostBalances? _balances;
  bool _isLoading = true;
  String? _error;
  final Set<String> _expandedMaterials = {};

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
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    LangController.instance.removeListener(_onLangChanged);
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final data = await _api.getCustomsPostBalances(widget.code);
      if (!mounted) return;
      setState(() {
        _balances = CustomsPostBalances.fromJson(data);
        _isLoading = false;
      });
    } catch (e) {
      final message = ApiErrorMessage.exceptionFromError(e).message;
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = message;
      });
    }
  }

  void _toggleMaterial(CustomsPostBalanceMaterial material) {
    setState(() {
      if (!_expandedMaterials.remove(material.code)) {
        _expandedMaterials.add(material.code);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.palette.background,
      appBar: AppBar(
        backgroundColor: context.palette.surface,
        foregroundColor: context.palette.primaryText,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: context.palette.surfaceVariant,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                widget.code,
                style: TextStyle(
                  color: context.palette.accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              widget.name,
              style: TextStyle(
                color: context.palette.primaryText,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: context.t('header.refresh'),
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _isLoading
          ? const SkeletonList()
          : _error != null
              ? _errorState()
              : _balances == null || _balances!.materials.isEmpty
                  ? _emptyState()
                  : _content(),
    );
  }

  Widget _errorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 56, color: context.palette.danger),
            const SizedBox(height: 12),
            Text(
              _fill(context.t('customs_balances.load_error'), [_error!]),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.palette.secondaryText,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: Text(context.t('customs_balances.retry')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.warehouse_outlined, size: 60, color: context.palette.muted),
          const SizedBox(height: 12),
          Text(
            context.t('customs_balances.empty'),
            style: TextStyle(color: context.palette.muted, fontSize: 15),
          ),
        ],
      ),
    );
  }

  Widget _content() {
    final balances = _balances!;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        itemCount: balances.materials.length,
        itemBuilder: (context, index) => FadeSlideIn(
          index: index,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _materialCard(balances.materials[index]),
          ),
        ),
      ),
    );
  }

  Widget _materialCard(CustomsPostBalanceMaterial material) {
    final expanded = _expandedMaterials.contains(material.code);
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: context.palette.surfaceVariant,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  material.code,
                  style: TextStyle(
                    color: context.palette.accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  material.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.palette.primaryText,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _qtyItem(context.t('customs_balances.kirim'), material.nettoKg),
                _qtyItem(context.t('customs_balances.sarf'), material.spentKg),
                _qtyItem(
                  context.t('customs_balances.qoldiq'),
                  material.remainingKg,
                ),
              ],
            ),
          ),
          if (material.incomes.isNotEmpty) ...[
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: () => _toggleMaterial(material),
              icon: Icon(
                expanded ? Icons.expand_less : Icons.expand_more,
                size: 18,
              ),
              label: Text(
                expanded
                    ? context.t('customs_balances.hide')
                    : context.t('customs_balances.show'),
              ),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
          if (expanded)
            for (final income in material.incomes) ...[
              Padding(
                padding: const EdgeInsets.only(top: 4, right: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _fill(
                        context.t('customs_balances.doc'),
                        [income.docNumber],
                      ),
                      style: TextStyle(
                        color: context.palette.primaryText,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _fill(context.t('customs_balances.date'), [
                        fmtDate(income.incomeDate),
                      ]),
                      style: TextStyle(
                        color: context.palette.secondaryText,
                        fontSize: 12,
                      ),
                    ),
                    if (income.permitNumber != null &&
                        income.permitNumber!.isNotEmpty)
                      ...[
                        const SizedBox(height: 2),
                        Text(
                          _fill(context.t('customs_balances.permit'), [
                            income.permitNumber!,
                          ]),
                          style: TextStyle(
                            color: context.palette.secondaryText,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    _qtyItem(context.t('customs_balances.kirim'), income.nettoKg),
                    _qtyItem(context.t('customs_balances.sarf'), income.spentKg),
                    _qtyItem(
                      context.t('customs_balances.qoldiq'),
                      income.remainingKg,
                    ),
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }

  Widget _qtyItem(String labelKey, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text(
        _fill(context.t(labelKey), [formatQtyDisplay(value)]),
        style: TextStyle(
          color: context.palette.secondaryText,
          fontSize: 12,
        ),
      ),
    );
  }
}
