import 'package:flutter/material.dart';
import 'package:repairlink/components/common/app_buttons.dart';
import 'package:repairlink/components/common/empty_state.dart';
import 'package:repairlink/models/business_profile.dart';
import 'package:repairlink/service/business_service.dart';
import 'package:repairlink/theme/app_colors.dart';
import 'package:repairlink/utils/snackbars.dart';
import 'package:repairlink/views/provider/post_business_page.dart';

/// Page frame for editing a posted business: loads it, shows [fields] in a
/// form and saves with [onSave].
class PostedBusinessEditor extends StatefulWidget {
  final String title;
  final String saveLabel;
  final Widget Function(BusinessProfile profile) fields;
  final Future<void> Function(BusinessProfile profile) onSave;
  final String? Function(BusinessProfile profile)? validate;
  final Widget? footer; // extra button above Save

  const PostedBusinessEditor({
    super.key,
    required this.title,
    required this.saveLabel,
    required this.fields,
    required this.onSave,
    this.validate,
    this.footer,
  });

  @override
  State<PostedBusinessEditor> createState() => _PostedBusinessEditorState();
}

class _PostedBusinessEditorState extends State<PostedBusinessEditor> {
  final _formKey = GlobalKey<FormState>();

  BusinessProfile? _profile;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _failed = false;
    });

    try {
      final profile = await BusinessService().fetchMyBusiness();
      if (!mounted) return;
      setState(() => _profile = profile);
    } catch (e) {
      debugPrint('Load business error: $e');
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _save() async {
    final profile = _profile!;
    if (!_formKey.currentState!.validate()) return;

    final error = widget.validate?.call(profile);
    if (error != null) {
      showAppSnack(context, error);
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _isSaving = true);

    try {
      await widget.onSave(profile);
      if (mounted) showAppSnack(context, 'Changes saved.');
    } catch (e) {
      debugPrint('Save business error: $e');
      if (mounted) showAppSnack(context, 'Could not save. Try again.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _openPostPage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const PostBusinessPage()),
    );
    if (mounted) _load();
  }

  Widget _body() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.teal),
      );
    }

    if (_failed) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const EmptyState(
            icon: Icons.error_outline,
            title: 'Could not load your business',
          ),
          TextButton(onPressed: _load, child: const Text('Try again')),
        ],
      );
    }

    final profile = _profile;
    if (profile == null) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const EmptyState(
              icon: Icons.storefront_outlined,
              title: 'Nothing posted yet',
              subtitle: 'Post your business first, then edit it here.',
            ),
            AppPrimaryButton(
              label: 'Post your business',
              onPressed: _openPostPage,
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: AbsorbPointer(
            absorbing: _isSaving,
            child: Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: widget.fields(profile),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(
            children: [
              if (widget.footer != null) ...[
                widget.footer!,
                const SizedBox(height: 10),
              ],
              AppPrimaryButton(
                label: widget.saveLabel,
                onPressed: _save,
                isLoading: _isSaving,
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        foregroundColor: Colors.white,
        title: Text(widget.title),
      ),
      body: SafeArea(child: _body()),
    );
  }
}