import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/company.dart';
import '../../state/workspace_provider.dart';
import '../shared/widgets/app_snackbar.dart';
import '../shared/widgets/app_surface_card.dart';
import '../shared/widgets/empty_state_view.dart';
import '../shared/widgets/error_card.dart';
import '../shared/widgets/fade_slide_in.dart';
import '../shared/widgets/loading_view.dart';
import '../shared/widgets/pressable_scale.dart';
import '../shared/widgets/status_badge.dart';
import 'widgets/company_form_dialog.dart';

class CompanyWorkspacesScreen extends ConsumerStatefulWidget {
  const CompanyWorkspacesScreen({super.key});

  @override
  ConsumerState<CompanyWorkspacesScreen> createState() =>
      _CompanyWorkspacesScreenState();
}

class _CompanyWorkspacesScreenState
    extends ConsumerState<CompanyWorkspacesScreen> {
  int? _deletingId;

  Future<void> _openForm({Company? company}) async {
    final saved = await CompanyFormDialog.show(context, company: company);
    if (saved == null || !mounted) return;
    showAppSnackBar(
      context,
      company == null ? 'Company workspace created.' : 'Company updated.',
    );
  }

  Future<void> _confirmDelete(Company company) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${company.name}?'),
        content: Text(
          'Delete ${company.name} and all its research, plans, competitors, and agents? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.errorText,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _deletingId = company.id);
    try {
      await ref.read(workspaceProvider.notifier).deleteCompany(company.id);
      if (mounted) showAppSnackBar(context, 'Company workspace deleted.');
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, e.message);
    } catch (e) {
      if (mounted) showAppSnackBar(context, e.toString());
    } finally {
      if (mounted) setState(() => _deletingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final workspaceAsync = ref.watch(workspaceProvider);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        title: const Text('Company workspaces'),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: AppColors.border),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => _openForm(),
            style: TextButton.styleFrom(foregroundColor: AppColors.green),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add'),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: SafeArea(
        child: workspaceAsync.when(
          loading: () => const LoadingView(),
          error: (error, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: ErrorCard(
                message: error.toString(),
                onRetry: () => ref.read(workspaceProvider.notifier).refresh(),
              ),
            ),
          ),
          data: (workspace) {
            final companies = workspace.companies;
            final selectedId = workspace.selectedCompany?.id;

            return ListView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              children: [
                if (companies.isEmpty) ...[
                  const FadeSlideIn(
                    child: EmptyStateView(
                      icon: Icons.business_outlined,
                      title: 'No company workspaces yet',
                      subtitle:
                          'Add a company name and website to unlock market research, workflows, and GTM Copilot.',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ] else ...[
                  const FadeSlideIn(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: AppSpacing.md),
                      child: Text(
                        'Tap a workspace to make it active, or edit and remove company records.',
                        style: AppTextStyles.bodyMedium,
                      ),
                    ),
                  ),
                  ...companies.asMap().entries.map((entry) {
                    final company = entry.value;
                    final isActive = company.id == selectedId;
                    final isDeleting = _deletingId == company.id;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: FadeSlideIn(
                        delay: AppMotion.staggerFor(entry.key),
                        child: AppSurfaceCard(
                          onTap: isDeleting
                              ? null
                              : () {
                                  ref
                                      .read(workspaceProvider.notifier)
                                      .selectCompany(company.id);
                                  showAppSnackBar(
                                    context,
                                    'Switched to ${company.name}.',
                                  );
                                },
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          borderRadius: AppRadius.largeCard,
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: isActive
                                      ? AppColors.mintTint
                                      : AppColors.neutralSurface,
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: Icon(
                                  Icons.business_rounded,
                                  color: isActive
                                      ? AppColors.green
                                      : AppColors.muted,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            company.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTextStyles.tileTitle
                                                .copyWith(fontSize: 15),
                                          ),
                                        ),
                                        if (isActive) ...[
                                          const SizedBox(width: AppSpacing.sm),
                                          const StatusBadge(
                                            label: 'Active',
                                            tone: StatusTone.success,
                                            showDot: true,
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      Formatters.extractHost(
                                        company.websiteUrl,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.small,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Edit company',
                                onPressed: isDeleting
                                    ? null
                                    : () => _openForm(company: company),
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  size: 19,
                                  color: AppColors.muted,
                                ),
                              ),
                              if (isDeleting)
                                const Padding(
                                  padding: EdgeInsets.all(10),
                                  child: SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.errorText,
                                    ),
                                  ),
                                )
                              else
                                IconButton(
                                  tooltip: 'Delete company',
                                  onPressed: () => _confirmDelete(company),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 19,
                                    color: AppColors.errorText,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: AppSpacing.xs),
                ],
                PressableScale(
                  scaleOnly: true,
                  haptic: true,
                  child: SizedBox(
                    height: 50,
                    child: FilledButton.icon(
                      onPressed: () => _openForm(),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add company'),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
