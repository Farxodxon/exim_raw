// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/api_error_message.dart';
import '../core/app_shell_controller.dart';
import '../core/customs_post_form.dart';
import '../i18n/app_lang.dart';
import '../i18n/translate.dart';
import '../services/api_service.dart';
import '../theme/app_palette.dart';
import '../widgets/app_card.dart';
import '../widgets/app_motion.dart';
import '../widgets/app_skeleton.dart';
import './customs_post_balances_screen.dart';

String _fill(String text, List<String> args) {
  var out = text;
  for (var i = 0; i < args.length; i++) {
    out = out.replaceAll('{$i}', args[i]);
  }
  return out;
}

class CustomsPostsScreen extends StatefulWidget {
  const CustomsPostsScreen({super.key});

  @override
  State<CustomsPostsScreen> createState() => _CustomsPostsScreenState();
}

class _CustomsPostsScreenState extends State<CustomsPostsScreen> {
  final ApiService _api = ApiService();
  final Set<String> _expandedCodes = {};

  List<Map<String, dynamic>> _posts = [];
  bool _isLoading = true;
  String? _error;
  AppShellController? _shellController;

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = AppShellControllerScope.maybeOf(context);
    if (!identical(controller, _shellController)) {
      _shellController?.unregister('customs_posts');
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
    _shellController?.unregister('customs_posts');
    super.dispose();
  }

  void _updatePageChrome() {
    _shellController?.update(
      'customs_posts',
      PageChrome(
        title: context.t('nav.customs_posts'),
        count: _isLoading || _error != null ? null : _posts.length,
        primaryLabel: context.t('customs.action.add_post'),
        onPrimary: _showCreateDialog,
        onRefresh: _loadPosts,
      ),
    );
  }

  Future<void> _loadPosts() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    _updatePageChrome();

    try {
      final posts = await _api.getCustomsPosts();
      if (!mounted) return;
      setState(() {
        _posts = posts;
        _isLoading = false;
      });
    } catch (e) {
      final apiError = ApiErrorMessage.exceptionFromError(e);
      if (!mounted) return;
      final hasPosts = _posts.isNotEmpty;
      setState(() {
        _isLoading = false;
        if (!hasPosts) {
          _error = apiError.message;
        }
      });
      if (hasPosts) {
        _showSnack(
          _fill(context.t('customs.msg.error'), [apiError.message]),
          isError: true,
        );
      }
    }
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

  void _toggleDetails(String code) {
    setState(() {
      if (!_expandedCodes.remove(code)) {
        _expandedCodes.add(code);
      }
    });
  }

  Future<void> _confirmDelete(Map<String, dynamic> post) async {
    final code = _text(post['code']);
    if (code.isEmpty) return;
    final name = _text(post['name']);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => ListenableBuilder(
        listenable: LangController.instance,
        builder: (ctx, _) => AlertDialog(
          title: Text(ctx.t('customs.delete.title')),
          content: Text(
            _fill(ctx.t('customs.delete.message'), [code, name]),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ctx.t('action.cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: FilledButton.styleFrom(
                backgroundColor: context.palette.danger,
              ),
              child: Text(ctx.t('action.delete')),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _api.deleteCustomsPost(code);
      if (!mounted) return;
      _showSnack(context.t('customs.msg.deleted'));
      await _loadPosts();
    } catch (e) {
      final apiError = ApiErrorMessage.exceptionFromError(e);
      if (!mounted) return;
      _showSnack(
        _fill(context.t('customs.msg.error'), [apiError.message]),
        isError: true,
      );
      if (apiError.code == 'CUSTOMS_POST_NOT_FOUND') {
        await _loadPosts();
      }
    }
  }

  Future<void> _showCreateDialog() => _showPostDialog();

  void _openBalances(Map<String, dynamic> post) {
    final code = _text(post['code']);
    if (code.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CustomsPostBalancesScreen(
          code: code,
          name: _text(post['name']),
        ),
      ),
    );
  }

  Future<void> _showEditDialog(Map<String, dynamic> post) =>
      _showPostDialog(post: post);

  Future<void> _showPostDialog({Map<String, dynamic>? post}) async {
    final isEditing = post != null;
    final existingCode = _text(post?['code']);
    final codeCtrl = TextEditingController(text: _text(post?['code']));
    final nameCtrl = TextEditingController(text: _text(post?['name']));
    final departmentCtrl = TextEditingController(
      text: _text(post?['department']),
    );
    final transportCtrl = TextEditingController(
      text: _text(post?['transport']),
    );
    final specializationCtrl = TextEditingController(
      text: _text(post?['specialization']),
    );
    final addressCtrl = TextEditingController(text: _text(post?['address']));
    final noteCtrl = TextEditingController(text: _text(post?['note']));
    final formKey = GlobalKey<FormState>();
    String? serverError;
    bool saving = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => ListenableBuilder(
        listenable: LangController.instance,
        builder: (ctx, _) => StatefulBuilder(
          builder: (ctx, setS) {
          Future<void> save() async {
            if (saving) return;
            if (!(formKey.currentState?.validate() ?? false)) return;

            final payload = buildCustomsPostPayload(
              code: codeCtrl.text,
              name: nameCtrl.text,
              department: departmentCtrl.text,
              transport: transportCtrl.text,
              specialization: specializationCtrl.text,
              address: addressCtrl.text,
              note: noteCtrl.text,
            );

            setS(() {
              saving = true;
              serverError = null;
            });
            try {
              if (isEditing) {
                await _api.updateCustomsPost(existingCode, payload);
              } else {
                await _api.createCustomsPost(payload);
              }
              if (!ctx.mounted) return;
              final message = ctx.t(
                isEditing ? 'customs.msg.updated' : 'customs.msg.added',
              );
              Navigator.pop(ctx);
              _showSnack(message);
              await _loadPosts();
            } catch (e) {
              final apiError = ApiErrorMessage.exceptionFromError(e);
              if (!ctx.mounted) return;
              setS(() {
                saving = false;
                serverError = apiError.message;
              });
            }
          }

          return AlertDialog(
            title: Text(
              isEditing
                  ? ctx.t('customs.dialog.edit_title')
                  : ctx.t('customs.dialog.add_title'),
            ),
            content: SizedBox(
              width: 480,
              child: Form(
                key: formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: codeCtrl,
                        readOnly: isEditing,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(5),
                        ],
                        decoration: InputDecoration(
                          labelText: ctx.t('customs.dialog.code'),
                          helperText: isEditing
                              ? ctx.t('customs.dialog.code_locked')
                              : ctx.t('customs.dialog.code_hint'),
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                        validator: (value) {
                          if (validateCustomsPostCode(value) == null) {
                            return null;
                          }
                          final text = value?.trim() ?? '';
                          return ctx.t(text.isEmpty
                              ? 'customs.validation.code_required'
                              : 'customs.validation.code_format');
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: nameCtrl,
                        decoration: InputDecoration(
                          labelText: ctx.t('customs.dialog.name'),
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                        validator: (value) {
                          if (validateCustomsPostName(value) == null) {
                            return null;
                          }
                          return ctx.t('customs.validation.name_required');
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: departmentCtrl,
                        decoration: InputDecoration(
                          labelText: ctx.t('customs.dialog.department'),
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: transportCtrl,
                        decoration: InputDecoration(
                          labelText: ctx.t('customs.dialog.transport'),
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: specializationCtrl,
                        decoration: InputDecoration(
                          labelText: ctx.t('customs.dialog.specialization'),
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: addressCtrl,
                        minLines: 1,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: ctx.t('customs.dialog.address'),
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: noteCtrl,
                        minLines: 2,
                        maxLines: 4,
                        decoration: InputDecoration(
                          labelText: ctx.t('customs.dialog.note'),
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                      if (serverError != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: context.palette.danger.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _fill(ctx.t('customs.msg.error'), [serverError!]),
                            style: TextStyle(
                              color: context.palette.danger,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: saving ? null : () => Navigator.pop(ctx),
                child: Text(ctx.t('action.cancel')),
              ),
              FilledButton(
                onPressed: saving ? null : save,
                child: saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        isEditing ? ctx.t('action.save') : ctx.t('action.add'),
                      ),
              ),
            ],
          );
          },
        ),
      ),
    );

    codeCtrl.dispose();
    nameCtrl.dispose();
    departmentCtrl.dispose();
    transportCtrl.dispose();
    specializationCtrl.dispose();
    addressCtrl.dispose();
    noteCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const SkeletonList();
    if (_error != null) return _errorState();
    if (_posts.isEmpty) return _emptyState();
    return RefreshIndicator(
      onRefresh: _loadPosts,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        itemCount: _posts.length,
        itemBuilder: (context, index) => FadeSlideIn(
          index: index,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _postCard(_posts[index]),
          ),
        ),
      ),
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
              _fill(context.t('customs.load_error'), [_error!]),
              textAlign: TextAlign.center,
              style: TextStyle(color: context.palette.secondaryText, fontSize: 15),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _loadPosts,
              icon: const Icon(Icons.refresh),
              label: Text(context.t('customs.retry')),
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
            context.t('customs.empty'),
            style: TextStyle(color: context.palette.muted, fontSize: 15),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _showCreateDialog,
            icon: const Icon(Icons.add, size: 18),
            label: Text(context.t('action.add')),
          ),
        ],
      ),
    );
  }

  Widget _postCard(Map<String, dynamic> post) {
    final code = _text(post['code']);
    final name = _text(post['name']);
    final department = _text(post['department']);
    final transport = _text(post['transport']);
    final specialization = _text(post['specialization']);
    final address = _text(post['address']);
    final note = _text(post['note']);
    final createdAt = _dateText(post['created_at']);
    final details = <String>[
      if (transport.isNotEmpty)
        _fill(context.t('customs.details.transport'), [transport]),
      if (specialization.isNotEmpty)
        _fill(context.t('customs.details.specialization'), [specialization]),
      if (address.isNotEmpty)
        _fill(context.t('customs.details.address'), [address]),
      if (note.isNotEmpty)
        _fill(context.t('customs.details.note'), [note]),
      if (createdAt.isNotEmpty)
        _fill(context.t('customs.details.created'), [createdAt]),
    ];
    final expanded = _expandedCodes.contains(code);

    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      onTap: () => _openBalances(post),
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
                  code,
                  style: TextStyle(
                    color: context.palette.accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.palette.primaryText,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (department.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        department,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
                tooltip: context.t('customs.tooltip.edit'),
                onPressed: () => _showEditDialog(post),
                icon: const Icon(Icons.edit_outlined, size: 20),
              ),
              IconButton(
                tooltip: context.t('customs.tooltip.delete'),
                onPressed: () => _confirmDelete(post),
                icon: const Icon(Icons.delete_outline, size: 20),
                color: context.palette.danger,
              ),
            ],
          ),
          if (details.isNotEmpty) ...[
            const SizedBox(height: 2),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => _toggleDetails(code),
                  icon: Icon(
                    expanded ? Icons.expand_less : Icons.expand_more,
                    size: 18,
                  ),
                  label: Text(expanded
                      ? context.t('customs.details.hide')
                      : context.t('customs.details.show')),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 32),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ),
            ),
            if (expanded)
              Padding(
                padding: const EdgeInsets.only(right: 8, bottom: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final detail in details)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          detail,
                          style: TextStyle(
                            color: context.palette.secondaryText,
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

String _text(dynamic value) => value == null ? '' : value.toString();

String _dateText(dynamic value) {
  final text = _text(value);
  if (text.isEmpty) return '';
  return text.split('T').first;
}
