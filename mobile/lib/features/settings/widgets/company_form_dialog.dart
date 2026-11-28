import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/company.dart';
import '../../../state/workspace_provider.dart';

class CompanyFormDialog extends ConsumerStatefulWidget {
  const CompanyFormDialog({super.key, this.company});

  final Company? company;

  static Future<Company?> show(BuildContext context, {Company? company}) =>
      showDialog<Company>(
        context: context,
        builder: (_) => CompanyFormDialog(company: company),
      );

  @override
  ConsumerState<CompanyFormDialog> createState() => _CompanyFormDialogState();
}

class _CompanyFormDialogState extends ConsumerState<CompanyFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _websiteController;

  bool _busy = false;
  String? _error;

  bool get _isEditing => widget.company != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.company?.name ?? '');
    _websiteController = TextEditingController(
      text: widget.company?.websiteUrl ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _websiteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      final controller = ref.read(workspaceProvider.notifier);
      final saved = _isEditing
          ? await controller.updateCompany(
              companyId: widget.company!.id,
              name: _nameController.text,
              websiteUrl: _websiteController.text,
            )
          : await controller.createCompany(
              name: _nameController.text,
              websiteUrl: _websiteController.text,
            );
      if (mounted) Navigator.of(context).pop(saved);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        _isEditing ? 'Edit company' : 'New company workspace',
        style: AppTextStyles.sectionHeading,
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _isEditing
                  ? 'Update the company name and public website.'
                  : 'Create a workspace to manage market research and GTM workflows.',
              style: AppTextStyles.small,
            ),
            const SizedBox(height: AppSpacing.lg),
            TextFormField(
              controller: _nameController,
              textInputAction: TextInputAction.next,
              textCapitalization: TextCapitalization.words,
              autofocus: !_isEditing,
              decoration: const InputDecoration(
                labelText: 'Company name',
                hintText: 'Acme Labs',
                prefixIcon: Icon(
                  Icons.business_outlined,
                  color: AppColors.muted,
                ),
              ),
              validator: (v) => (v == null || v.trim().length < 2)
                  ? 'Enter a company name'
                  : null,
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _websiteController,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _busy ? null : _submit(),
              decoration: const InputDecoration(
                labelText: 'Company website',
                hintText: 'yourcompany.com',
                prefixIcon: Icon(
                  Icons.language_rounded,
                  color: AppColors.muted,
                ),
              ),
              validator: (v) {
                final normalized = Formatters.normalizeWebsiteUrl(v ?? '');
                final uri = Uri.tryParse(normalized);
                if (normalized.isEmpty ||
                    uri == null ||
                    !uri.host.contains('.')) {
                  return 'Enter a valid website (e.g. acme.com)';
                }
                return null;
              },
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.errorSurface,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(color: AppColors.errorBorder),
                ),
                child: Text(_error!, style: AppTextStyles.errorInline),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(_isEditing ? 'Save changes' : 'Create'),
        ),
      ],
    );
  }
}
