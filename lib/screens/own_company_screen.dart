// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../core/api_error_message.dart';
import '../core/app_shell_controller.dart';
import '../core/own_company_form.dart';
import '../services/api_service.dart';
import '../theme/app_palette.dart';
import '../widgets/app_card.dart';
import '../widgets/app_skeleton.dart';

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
    _updatePageChrome();
  }

  @override
  void dispose() {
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
        title: 'Kompaniya',
        primaryLabel: _canCreate ? '+ Kompaniya' : null,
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
      _showSnack('Kompaniya ID topilmadi', isError: true);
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
        existingId == null ? "Kompaniya qo'shildi" : 'Kompaniya yangilandi',
      );
      await _loadCompany();
    } catch (e) {
      final apiError = ApiErrorMessage.exceptionFromError(e);
      if (!mounted) return;
      setState(() => _isSaving = false);
      _showSnack(apiError.message, isError: true);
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
      builder: (ctx) => AlertDialog(
        title: const Text("O'chirish"),
        content: const Text(
          "Bu rekvizitlar Hujjatlar (Excel) da ishlatiladi; o'chirilsa hujjatlarda sotuvchi rekvizitlari ko'rsatilmagan holida chiqadi.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Bekor'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text("O'chirish", style: TextStyle(color: context.palette.danger)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      await _api.deleteOwnCompany(id);
      if (!mounted) return;
      setState(() => _isDeleting = false);
      _showSnack("Kompaniya o'chirildi");
      await _loadCompany();
    } catch (e) {
      final apiError = ApiErrorMessage.exceptionFromError(e);
      if (!mounted) return;
      setState(() => _isDeleting = false);
      _showSnack(apiError.message, isError: true);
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
              _error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.palette.secondaryText, fontSize: 15),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _loadCompany,
              icon: const Icon(Icons.refresh),
              label: const Text('Qayta urinish'),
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
            "Kompaniya ma'lumotlari kiritilmagan",
            style: TextStyle(color: context.palette.muted, fontSize: 15),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _startCreate,
            child: const Text('+ Kompaniya'),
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
                                ? 'Yangi kompaniya'
                                : 'Kompaniya rekvizitlari',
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
                            label: const Text("O'chirish"),
                            style: TextButton.styleFrom(
                              foregroundColor: context.palette.danger,
                            ),
                          ),
                      ],
                    ),
                    _sectionTitle('Asosiy'),
                    _fieldGrid([
                      _field('nomi', 'Nomi *', required: true),
                      _field('yuridik_manzil', 'Yuridik manzil'),
                      _field('direktor_ismi', 'Direktor ismi'),
                    ]),
                    _sectionTitle('Rekvizitlar'),
                    _fieldGrid([
                      _field('inn', 'INN'),
                      _field('okpo', 'OKPO'),
                      _field('okonx', 'OKONX'),
                    ]),
                    _sectionTitle('Bank'),
                    _fieldGrid([
                      _field('bank_nomi', 'Bank nomi'),
                      _field('bank_manzili', 'Bank manzili'),
                      _field('hisob_raqami', 'Hisob raqami'),
                      _field('swift_bik', 'SWIFT/BIK'),
                    ]),
                    _sectionTitle('Korrespondent'),
                    _fieldGrid([
                      _field('korrespondent_bank', 'Korrespondent bank'),
                      _field('korrespondent_swift', 'Korrespondent SWIFT'),
                      _field('korrespondent_ass', 'Korrespondent ass.'),
                    ]),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (_company == null)
                          TextButton(
                            onPressed: _isSaving ? null : _cancelCreate,
                            child: const Text('Bekor qilish'),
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
                          label: Text(_isSaving ? 'Saqlanmoqda...' : 'Saqlash'),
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
      validator: required ? validateOwnCompanyName : null,
    );
  }
}
