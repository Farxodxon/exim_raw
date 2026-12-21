// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../core/api_error_message.dart';
import '../core/app_shell_controller.dart';
import '../core/permit_status.dart';
import '../services/api_service.dart';
import '../theme/app_palette.dart';
import '../utils/date_format.dart';
import '../widgets/app_card.dart';
import '../widgets/app_motion.dart';
import '../widgets/app_skeleton.dart';
import 'permit_detail_screen.dart';

class CustomsPermitsScreen extends StatefulWidget {
  const CustomsPermitsScreen({super.key});

  @override
  State<CustomsPermitsScreen> createState() => _CustomsPermitsScreenState();
}

class _CustomsPermitsScreenState extends State<CustomsPermitsScreen> {
  final ApiService _api = ApiService();
  final TextEditingController _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _permits = [];
  bool _isLoading = true;
  String _query = '';
  AppShellController? _shellController;

  @override
  void initState() {
    super.initState();
    _loadPermits();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = AppShellControllerScope.maybeOf(context);
    if (!identical(controller, _shellController)) {
      _shellController?.unregister('permits');
      _shellController = controller;
    }
    _updatePageChrome();
  }

  @override
  void dispose() {
    _shellController?.unregister('permits');
    _searchCtrl.dispose();
    super.dispose();
  }

  void _updatePageChrome() {
    _shellController?.update(
      'permits',
      PageChrome(
        title: 'Ruxsatnomalar',
        count: _isLoading ? null : _permits.length,
        primaryLabel: '+ Ruxsatnoma',
        onPrimary: _showCreateDialog,
        onRefresh: _loadPermits,
      ),
    );
  }

  Future<void> _loadPermits() async {
    setState(() => _isLoading = true);
    try {
      final permits = await _api.getPermits();
      if (!mounted) return;
      setState(() {
        _permits = permits;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError(e);
    }
    _updatePageChrome();
  }

  void _showSnack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), backgroundColor: context.palette.success),
    );
  }

  void _showError(Object error) {
    if (!mounted) return;
    final message = ApiErrorMessage.exceptionFromError(error).message;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: context.palette.danger),
    );
  }

  List<Map<String, dynamic>> get _filteredPermits {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return _permits;
    return _permits
        .where((permit) =>
            _text(permit['permit_number']).toLowerCase().contains(query))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final permits = _filteredPermits;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
          child: TextField(
            controller: _searchCtrl,
            onChanged: (value) => setState(() => _query = value),
            decoration: InputDecoration(
              hintText: "Raqam bo'yicha qidirish",
              prefixIcon: const Icon(Icons.search, size: 20),
              isDense: true,
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Tozalash',
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                    ),
            ),
          ),
        ),
        Expanded(
          child: _isLoading
              ? const SkeletonList()
              : permits.isEmpty
                  ? _emptyState()
                  : RefreshIndicator(
                      onRefresh: _loadPermits,
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(12),
                        itemCount: permits.length,
                        itemBuilder: (context, index) => FadeSlideIn(
                          index: index,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _permitCard(permits[index]),
                          ),
                        ),
                      ),
                    ),
        ),
      ],
    );
  }

  Widget _emptyState() {
    final hasQuery = _query.trim().isNotEmpty;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.description_outlined, size: 60, color: context.palette.muted),
          const SizedBox(height: 12),
          Text(
            hasQuery ? 'Ruxsatnomalar topilmadi' : "Ruxsatnomalar yo'q",
            style: TextStyle(color: context.palette.muted, fontSize: 15),
          ),
        ],
      ),
    );
  }

  Widget _permitCard(Map<String, dynamic> permit) {
    final status = permitStatus(_text(permit['valid_until']), DateTime.now());
    final linesCount = _asInt(permit['lines_count']);
    final materialsCount = _asInt(permit['materials_count']);
    final productsCount = _asInt(permit['products_count']);
    final counts = <String>[
      if (linesCount != null) '$linesCount qator',
      if (materialsCount != null) '$materialsCount xom ashyo',
      if (productsCount != null) '$productsCount mahsulot',
    ];
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      onTap: () => _openDetail(permit),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Ruxsatnoma ${_text(permit['permit_number'])}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.palette.primaryText,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _statusBadge(status),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 16,
                  runSpacing: 4,
                  children: [
                    Text(
                      'Sana: ${_dateText(permit['permit_date'])}',
                      style: TextStyle(
                        color: context.palette.secondaryText,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      'Amal qiladi: ${_dateText(permit['valid_until'])}',
                      style: TextStyle(
                        color: context.palette.secondaryText,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                if (counts.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    counts.join(' / '),
                    style: TextStyle(
                      color: context.palette.secondaryText,
                      fontSize: 12,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: "O'chirish",
            onPressed: () => _confirmDelete(permit),
            icon: const Icon(Icons.delete_outline, size: 20),
            color: context.palette.danger,
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(PermitStatus status) {
    final color = _statusColor(status, context.palette);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.17 : 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            _statusLabel(status),
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  void _openDetail(Map<String, dynamic> permit) {
    final id = _asInt(permit['id']);
    if (id == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PermitDetailScreen(permitId: id),
      ),
    );
  }

  Future<void> _confirmDelete(Map<String, dynamic> permit) async {
    final id = _asInt(permit['id']);
    if (id == null) return;
    final number = _text(permit['permit_number']);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Ruxsatnomani o'chirish"),
        content: Text(
          "Ruxsatnoma $number va uning barcha qatorlari, xom ashyolari, mahsulotlari o'chiriladi. Bu amalni qaytarib bo'lmaydi.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Bekor qilish'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("O'chirish"),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _api.deletePermit(id);
      _showSnack("Ruxsatnoma o'chirildi");
      await _loadPermits();
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> _showCreateDialog() async {
    final numberCtrl = TextEditingController();
    final contractsCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    DateTime? permitDate;
    DateTime? validUntil;
    String? dateError;
    bool saving = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          Future<void> pickDate({required bool isPermitDate}) async {
            final initial =
                (isPermitDate ? permitDate : validUntil) ?? DateTime.now();
            final picked = await showDatePicker(
              context: ctx,
              initialDate: initial,
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
            );
            if (picked == null || !ctx.mounted) return;
            setS(() {
              if (isPermitDate) {
                permitDate = picked;
              } else {
                validUntil = picked;
              }
              dateError = null;
            });
          }

          return AlertDialog(
            title: const Text('Yangi ruxsatnoma'),
            content: SizedBox(
              width: 440,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: numberCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Ruxsatnoma raqami *',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                                ? 'Majburiy'
                                : null,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _dateField(
                              label: 'Sana',
                              value: permitDate,
                              onTap: () => pickDate(isPermitDate: true),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _dateField(
                              label: 'Amal qilish muddati',
                              value: validUntil,
                              onTap: () => pickDate(isPermitDate: false),
                            ),
                          ),
                        ],
                      ),
                      if (dateError != null) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            dateError!,
                            style: TextStyle(
                              color: context.palette.danger,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: contractsCtrl,
                        minLines: 2,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'Shartnoma raqamlari',
                          hintText: 'Har qatorda bitta raqam',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: notesCtrl,
                        minLines: 2,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'Izoh',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(ctx),
                child: const Text('Bekor qilish'),
              ),
              FilledButton(
                onPressed: saving
                    ? null
                    : () async {
                        if (!formKey.currentState!.validate()) return;
                        if (permitDate != null &&
                            validUntil != null &&
                            validUntil!.isBefore(permitDate!)) {
                          setS(() {
                            dateError =
                                "Amal qilish muddati sanadan oldin bo'lishi mumkin emas";
                          });
                          return;
                        }
                        setS(() {
                          saving = true;
                          dateError = null;
                        });
                        try {
                          await _api.createPermit({
                            'permit_number': numberCtrl.text.trim(),
                            if (permitDate != null)
                              'permit_date': _isoDate(permitDate!),
                            if (validUntil != null)
                              'valid_until': _isoDate(validUntil!),
                            'contract_ids': contractsCtrl.text
                                .split('\n')
                                .map((line) => line.trim())
                                .where((line) => line.isNotEmpty)
                                .toList(),
                            'notes': notesCtrl.text.trim(),
                          });
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          _showSnack('Ruxsatnoma yaratildi');
                          await _loadPermits();
                        } catch (e) {
                          if (!ctx.mounted) return;
                          setS(() => saving = false);
                          _showError(e);
                        }
                      },
                child: saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Yaratish'),
              ),
            ],
          );
        },
      ),
    );

    numberCtrl.dispose();
    contractsCtrl.dispose();
    notesCtrl.dispose();
  }

  Widget _dateField({
    required String label,
    required DateTime? value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
        ),
        child: Text(
          value == null ? 'Tanlanmagan' : fmtDate(value),
          style: TextStyle(fontSize: 13, color: context.palette.primaryText),
        ),
      ),
    );
  }
}

String _text(dynamic value) => value == null ? '' : value.toString();

int? _asInt(dynamic value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '');
}

String _dateText(dynamic value) {
  final text = fmtDate(value);
  return text.isEmpty ? '-' : text;
}

String _isoDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

String _statusLabel(PermitStatus status) {
  switch (status) {
    case PermitStatus.expired:
      return 'Muddati tugagan';
    case PermitStatus.soon:
      return 'Tez tugaydi';
    case PermitStatus.active:
      return 'Faol';
    case PermitStatus.unknown:
      return "Sana yo'q";
  }
}

Color _statusColor(PermitStatus status, AppPalette palette) {
  switch (status) {
    case PermitStatus.expired:
      return palette.danger;
    case PermitStatus.soon:
      return palette.warning;
    case PermitStatus.active:
      return palette.success;
    case PermitStatus.unknown:
      return palette.muted;
  }
}
