import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_page_route.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/company.dart';
import '../../data/models/workflow.dart';
import '../../state/session_provider.dart';
import '../../state/workspace_provider.dart';
import '../chat/copilot_chat_screen.dart';
import '../research/research_tab.dart';
import '../settings/settings_tab.dart';
import '../settings/widgets/company_form_dialog.dart';
import '../shared/widgets/app_snackbar.dart';
import '../shared/widgets/brand_mark.dart';
import '../shared/widgets/empty_state_view.dart';
import '../shared/widgets/error_card.dart';
import '../shared/widgets/fade_through_switcher.dart';
import '../shared/widgets/loading_view.dart';
import '../shared/widgets/pressable_scale.dart';
import '../shared/widgets/user_avatar.dart';
import '../today/today_tab.dart';
import '../workflows/workflow_report_screen.dart';
import '../workflows/workflows_tab.dart';
import 'widgets/workspace_nav_bar.dart';

class WorkspaceShell extends ConsumerStatefulWidget {
  const WorkspaceShell({super.key});

  @override
  ConsumerState<WorkspaceShell> createState() => _WorkspaceShellState();
}

class _WorkspaceShellState extends ConsumerState<WorkspaceShell> {
  static const List<String> _titles = ['Today', 'Market research', 'Workflows'];
  static const List<WorkspaceNavDestination> _destinations = [
    WorkspaceNavDestination(icon: Icons.grid_view_rounded, label: 'Today'),
    WorkspaceNavDestination(icon: Icons.insights_rounded, label: 'Research'),
    WorkspaceNavDestination(
      icon: Icons.account_tree_rounded,
      label: 'Workflows',
    ),
    WorkspaceNavDestination(icon: Icons.tune_rounded, label: 'Settings'),
  ];

  bool _researchBusy = false;
  int? _runningWorkflowId;

  Future<void> _startResearch() async {
    if (_researchBusy) return;
    setState(() => _researchBusy = true);
    try {
      await ref.read(workspaceProvider.notifier).startResearch();
      if (mounted) {
        showAppSnackBar(
          context,
          'Research started. Your report will appear here.',
        );
      }
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, e.message);
    } catch (e) {
      if (mounted) showAppSnackBar(context, e.toString());
    } finally {
      if (mounted) setState(() => _researchBusy = false);
    }
  }

  Future<void> _runWorkflow(Workflow workflow) async {
    if (_runningWorkflowId != null) return;
    setState(() => _runningWorkflowId = workflow.id);
    try {
      final run = await ref
          .read(workspaceProvider.notifier)
          .runWorkflow(workflow);
      if (mounted) {
        await Navigator.push(
          context,
          AppPageRoute(
            builder: (_) => WorkflowReportScreen(workflow: workflow, run: run),
          ),
        );
      }
    } on ApiException catch (e) {
      if (mounted) showAppSnackBar(context, e.message);
    } catch (e) {
      if (mounted) showAppSnackBar(context, e.toString());
    } finally {
      if (mounted) setState(() => _runningWorkflowId = null);
    }
  }

  void _openChat(Company company) {
    Navigator.push(
      context,
      AppPageRoute(builder: (_) => CopilotChatScreen(company: company)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tab = ref.watch(navigationTabProvider);
    final selectedCompany = ref.watch(workspaceProvider).value?.selectedCompany;
    final showChatFab = tab == 0 && selectedCompany != null;
    final reduce = AppMotion.reduceMotion(context);

    return Scaffold(
      extendBody: true,
      body: FadeThroughSwitcher(
        alignment: Alignment.topCenter,
        child: ColoredBox(
          key: ValueKey('tab-$tab'),
          color: AppColors.canvas,
          child: tab == 3 ? const SettingsTab() : _buildWorkspaceBody(tab),
        ),
      ),
      floatingActionButton: AnimatedSwitcher(
        duration: reduce ? Duration.zero : AppMotion.fast,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.9, end: 1.0).animate(animation),
            child: child,
          ),
        ),
        child: showChatFab
            ? _CopilotFab(
                key: const ValueKey('copilot-fab'),
                onTap: () => _openChat(selectedCompany),
              )
            : const SizedBox.shrink(key: ValueKey('no-copilot-fab')),
      ),
      bottomNavigationBar: WorkspaceNavBar(
        selectedIndex: tab,
        destinations: _destinations,
        onSelected: (index) =>
            ref.read(navigationTabProvider.notifier).select(index),
      ),
    );
  }

  Widget _buildWorkspaceBody(int tab) {
    final account = ref.watch(sessionProvider).value;
    final workspaceAsync = ref.watch(workspaceProvider);
    Future<void> refresh() => ref.read(workspaceProvider.notifier).refresh();

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        color: AppColors.green,
        onRefresh: refresh,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  22,
                  18,
                  22,
                  AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    const BrandMark(compact: true),
                    const Spacer(),
                    Semantics(
                      button: true,
                      label: 'Open settings',
                      child: InkWell(
                        onTap: () =>
                            ref.read(navigationTabProvider.notifier).select(3),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        child: UserAvatar(
                          name: account?.user.fullName ?? 'Founder',
                          radius: 19,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            Formatters.greeting(),
                            style: AppTextStyles.bodyMuted,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            _titles[tab],
                            style: AppTextStyles.pageTitle,
                          ),
                        ],
                      ),
                    ),
                    if (tab == 1)
                      IconButton.filledTonal(
                        tooltip: 'Analyze website',
                        style: IconButton.styleFrom(
                          backgroundColor: AppColors.mintTint,
                          foregroundColor: AppColors.green,
                        ),
                        onPressed: workspaceAsync.isLoading || _researchBusy
                            ? null
                            : _startResearch,
                        icon: _researchBusy
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.green,
                                ),
                              )
                            : const Icon(
                                Icons.add_rounded,
                                color: AppColors.green,
                              ),
                      ),
                  ],
                ),
              ),
            ),
            ...workspaceAsync.when(
              loading: () => [const WorkspaceSkeleton()],
              error: (error, _) => [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    child: ErrorCard(
                      message: error.toString(),
                      onRetry: refresh,
                    ),
                  ),
                ),
              ],
              data: (workspace) {
                if (workspace.selectedCompany == null) {
                  return [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xl,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const EmptyStateView(
                              icon: Icons.language,
                              title: 'Start with your website',
                              subtitle:
                                  'Add a company workspace to get your first GTM insights.',
                            ),
                            const SizedBox(height: AppSpacing.lg),
                            PressableScale(
                              scaleOnly: true,
                              haptic: true,
                              child: SizedBox(
                                width: double.infinity,
                                height: 50,
                                child: FilledButton.icon(
                                  onPressed: () async {
                                    final created =
                                        await CompanyFormDialog.show(context);
                                    if (created != null && mounted) {
                                      showAppSnackBar(
                                        context,
                                        'Company workspace created.',
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.add_rounded),
                                  label: const Text('Add company'),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ];
                }
                return [
                  if (tab == 0)
                    TodayTab(
                      workspace: workspace,
                      onRefresh: refresh,
                      onStartResearch: _startResearch,
                      onRunWorkflow: _runWorkflow,
                      isResearchRunning: _researchBusy,
                      runningWorkflowId: _runningWorkflowId,
                    )
                  else if (tab == 1)
                    ResearchTab(
                      company: workspace.selectedCompany,
                      research: workspace.research,
                      onStartResearch: _startResearch,
                      isRunning: _researchBusy,
                    )
                  else
                    WorkflowsTab(
                      company: workspace.selectedCompany,
                      workflows: workspace.workflows,
                      onRunWorkflow: _runWorkflow,
                      runningWorkflowId: _runningWorkflowId,
                    ),
                ];
              },
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: (tab == 0 ? 156 : 108) + MediaQuery.paddingOf(context).bottom,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CopilotFab extends StatelessWidget {
  const _CopilotFab({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.pill);

    return PressableScale(
      scaleOnly: true,
      haptic: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: const [
            BoxShadow(
              color: AppColors.heroShadow,
              blurRadius: 18,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          child: Ink(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.heroStart, AppColors.heroEnd],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: radius,
              border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
            ),
            child: InkWell(
              onTap: onTap,
              borderRadius: radius,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 18,
                      color: AppColors.heroMint,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'AI Chat',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
