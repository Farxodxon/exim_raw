// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../core/api_error_message.dart';
import '../core/app_shell_controller.dart';
import '../core/own_company_form.dart';
import '../i18n/app_lang.dart';
import '../i18n/translate.dart';
import '../services/api_service.dart';
import '../theme/app_palette.dart';
import '../widgets/app_card.dart';
import '../widgets/app_skeleton.dart';

String _fill(String text, List<String> args) {
  var out = text;
  for (var i = 0; i < args.length; i++) {
    out = out.replaceAll('{$i}', args[i]);
  }
  return out;
}

class OwnCompanyScreen extends StatefulWidget {
  const OwnCompanyScreen({super.key});

  @override
  State<OwnCompanyScreen> createState() => _OwnCompanyScreenState();
}

class _OwnCompanyScreenState extends State<OwnCompanyScreen> {
  final ApiService _api = ApiService();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {
    for (final key in ownCompanyPayloadKeys) key: TextEditingController(),
  };

  Map<String, dynamic>? _company;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isDeleting = false;
  bool _isEditingNew = false;
  String? _error;
  AppShellController? _shellController;

  @override
  void initState() {
    super.initState();
    _loadCompany();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = AppShellControllerScope.maybeOf(context);
    if (!identical(controller, _shellController)) {
      _shellController?.unregister('company');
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

  @override
  void dispose() {
    LangController.instance.removeListener(_onLangChanged);
    _shellController?.unregister('company');
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  bool get _canCreate =>
      !_isLoading && _error == null && _company == null && !_isEditingNew;

  int? get _companyId {
    final value = _company?['id'];
    if (value == null) return null;
    return int.tryParse(value.toString());
  }

  void _updatePageChrome() {
    _shellController?.update(
      'company',
      PageChrome(
        title: context.t('nav.company'),
        primaryLabel: _canCreate ? context.t('company.action.add') : null,
        onPrimary: _canCreate ? _startCreate : null,
        onRefresh: _loadCompany,
      ),
    );
  }

  Future<void> _loadCompany() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
      _isEditingNew = false;
    });
    _updatePageChrome();

    try {
      final data = await _api.getOwnCompany();
      if (!mounted) return;
      setState(() {
        _company = data;
        _fillControllers(data);
        _isLoading = false;
      });
    } catch (e) {
      final apiError = ApiErrorMessage.exceptionFromError(e);
      if (!mounted) return;
      if (apiError.statusCode == 404) {
        setState(() {
          _company = null;
          _clearControllers();
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = apiError.message;
          _isLoading = false;
        });
      }
    }
    _updatePageChrome();
  }

  void _fillControllers(Map<String, dynamic> data) {
    for (final key in ownCompanyPayloadKeys) {
      _controllers[key]!.text = _text(data[key]);
    }
  }

  void _clearControllers() {
    for (final controller in _controllers.values) {
      controller.clear();
    }
  }

  String _text(dynamic value) => value == null ? '' : value.toString();

  String _textOf(String key) => _controllers[key]?.text ?? '';

  void _startCreate() {
    setState(() {
      _isEditingNew = true;
      _clearControllers();
    });
    _updatePageChrome();
  }

  void _cancelCreate() {
    setState(() => _isEditingNew = false);
    _updatePageChrome();
  }

  void _showSnack(String text, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: isError ? context.palette.danger : context.palette.success,
      ),
    );
  }

  Future<void> _save() async {
    if (_isSaving || _isDeleting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final existingId = _companyId;
    if (_company != null && existingId == null) {
      _showSnack(context.t('company.msg.id_missing'), isError: true);
      return;
    }

    final payload = buildOwnCompanyPayload(
      nomi: _textOf('nomi'),
      yuridikManzil: _textOf('yuridik_manzil'),
      direktorIsmi: _textOf('direktor_ismi'),
      inn: _textOf('inn'),
      okpo: _textOf('okpo'),
      okonx: _textOf('okonx'),
      bankNomi: _textOf('bank_nomi'),
      bankManzili: _textOf('bank_manzili'),
      hisobRaqami: _textOf('hisob_raqami'),
      swiftBik: _textOf('swift_bik'),
      korrespondentBank: _textOf('korrespondent_bank'),
      korrespondentSwift: _textOf('korrespondent_swift'),
      korrespondentAss: _textOf('korrespondent_ass'),
    );

    setState(() => _isSaving = true);
    try {
      if (existingId == null) {
        await _api.createOwnCompany(payload);
      } else {
        await _api.updateOwnCompany(existingId, payload);
      }
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showSnack(
        context.t(
          existingId == null ? 'company.msg.added' : 'company.msg.updated',
        ),
      );
      await _loadCompany();
    } catch (e) {
      final apiError = ApiErrorMessage.exceptionFromError(e);
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showSnack(
        _fill(context.t('company.msg.error'), [apiError.message]),
        isError: true,
      );
      if (apiError.code == 'COMPANY_EXISTS' ||
          apiError.code == 'COMPANY_NOT_FOUND') {
        await _loadCompany();
      }
    }
  }

  Future<void> _confirmDelete() async {
    final company = _company;
    final id = _companyId;
    if (company == null || id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => ListenableBuilder(
        listenable: LangController.instance,
        builder: (ctx, _) => AlertDialog(
          title: Text(ctx.t('company.delete.title')),
          content: Text(ctx.t('company.delete.message')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ctx.t('action.cancel')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                ctx.t('action.delete'),
                style: TextStyle(color: context.palette.danger),
              ),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      await _api.deleteOwnCompany(id);
      if (!mounted) return;
      setState(() => _isDeleting = false);
      _showSnack(context.t('company.msg.deleted'));
      await _loadCompany();
    } catch (e) {
      final apiError = ApiErrorMessage.exceptionFromError(e);
      if (!mounted) return;
      setState(() => _isDeleting = false);
      _showSnack(
        _fill(context.t('company.msg.error'), [apiError.message]),
        isError: true,
      );
      if (apiError.code == 'COMPANY_NOT_FOUND') {
        await _loadCompany();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return _loadingState();
    if (_error != null) return _errorState();
    if (_company == null && !_isEditingNew) return _emptyState();
    return _form();
  }

  Widget _loadingState() {
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 920),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SkeletonBox(width: 140, height: 16),
                  const SizedBox(height: 20),
                  for (var i = 0; i < 6; i++) ...[
                    const SkeletonBox(height: 44),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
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
              _fill(context.t('company.load_error'), [_error!]),
              textAlign: TextAlign.center,
              style: TextStyle(color: context.palette.secondaryText, fontSize: 15),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _loadCompany,
              icon: const Icon(Icons.refresh),
              label: Text(context.t('company.retry')),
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
          Icon(Icons.business_outlined, size: 60, color: context.palette.muted),
          const SizedBox(height: 12),
          Text(
            context.t('company.empty'),
            style: TextStyle(color: context.palette.muted, fontSize: 15),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _startCreate,
            child: Text(context.t('company.action.add')),
          ),
        ],
      ),
    );
  }

  Widget _form() {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: AppCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _company == null
                                ? context.t('company.form.new_title')
                                : context.t('company.form.title'),
                            style: TextStyle(
                              color: context.palette.primaryText,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (_company != null)
                          TextButton.icon(
                            onPressed: _isSaving || _isDeleting
                                ? null
                                : _confirmDelete,
                            icon: const Icon(Icons.delete_outline, size: 18),
                            label: Text(context.t('action.delete')),
                            style: TextButton.styleFrom(
                              foregroundColor: context.palette.danger,
                            ),
                          ),
                      ],
                    ),
                    _sectionTitle(context.t('company.section.main')),
                    _fieldGrid([
                      _field('nomi', context.t('company.field.name'),
                          required: true),
                      _field('yuridik_manzil',
                          context.t('company.field.legal_address')),
                      _field('direktor_ismi',
                          context.t('company.field.director')),
                    ]),
                    _sectionTitle(context.t('company.section.requisites')),
                    _fieldGrid([
                      _field('inn', context.t('company.field.inn')),
                      _field('okpo', context.t('company.field.okpo')),
                      _field('okonx', context.t('company.field.okonx')),
                    ]),
                    _sectionTitle(context.t('company.section.bank')),
                    _fieldGrid([
                      _field('bank_nomi', context.t('company.field.bank_name')),
                      _field('bank_manzili',
                          context.t('company.field.bank_address')),
                      _field('hisob_raqami',
                          context.t('company.field.account')),
                      _field('swift_bik', context.t('company.field.swift')),
                    ]),
                    _sectionTitle(
                        context.t('company.section.correspondent')),
                    _fieldGrid([
                      _field('korrespondent_bank',
                          context.t('company.field.corr_bank')),
                      _field('korrespondent_swift',
                          context.t('company.field.corr_swift')),
                      _field('korrespondent_ass',
                          context.t('company.field.corr_ass')),
                    ]),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (_company == null)
                          TextButton(
                            onPressed: _isSaving ? null : _cancelCreate,
                            child: Text(context.t('company.action.cancel_create')),
                          ),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          onPressed: _isSaving || _isDeleting ? null : _save,
                          icon: _isSaving
                              ? SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: context.palette.onAccent,
                                  ),
                                )
                              : const Icon(Icons.save_outlined, size: 18),
                          label: Text(_isSaving
                              ? context.t('company.action.saving')
                              : context.t('action.save')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Text(
        title,
        style: TextStyle(
          color: context.palette.secondaryText,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  Widget _fieldGrid(List<Widget> fields) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoColumns = constraints.maxWidth >= 620;
        final width = twoColumns
            ? (constraints.maxWidth - 12) / 2
            : constraints.maxWidth;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final field in fields) SizedBox(width: width, child: field),
          ],
        );
      },
    );
  }

  Widget _field(String key, String label, {bool required = false}) {
    return TextFormField(
      controller: _controllers[key],
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
      ),
      validator: required
          ? (value) {
              if (validateOwnCompanyName(value) == null) return null;
              return context.t('company.validation.name_required');
            }
          : null,
    );
  }
}
