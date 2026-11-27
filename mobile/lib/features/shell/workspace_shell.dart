import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/navigation/app_page_route.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/workflow.dart';
import '../../state/session_provider.dart';
import '../../state/workspace_provider.dart';
import '../research/research_tab.dart';
import '../settings/settings_tab.dart';
import '../shared/widgets/app_snackbar.dart';
import '../shared/widgets/brand_mark.dart';
import '../shared/widgets/empty_state_view.dart';
import '../shared/widgets/error_card.dart';
import '../shared/widgets/fade_through_switcher.dart';
import '../shared/widgets/loading_view.dart';
import '../shared/widgets/user_avatar.dart';
import '../today/today_tab.dart';
import '../workflows/workflow_report_screen.dart';
import '../workflows/workflows_tab.dart';

class WorkspaceShell extends ConsumerStatefulWidget {
  const WorkspaceShell({super.key});

  @override
  ConsumerState<WorkspaceShell> createState() => _WorkspaceShellState();
}

class _WorkspaceShellState extends ConsumerState<WorkspaceShell> {
  static const List<String> _titles = ['Today', 'Market research', 'Workflows'];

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

  @override
  Widget build(BuildContext context) {
    final tab = ref.watch(navigationTabProvider);

    return Scaffold(
      body: FadeThroughSwitcher(
        alignment: Alignment.topCenter,
        child: ColoredBox(
          key: ValueKey('tab-$tab'),
          color: AppColors.canvas,
          child: tab == 3 ? const SettingsTab() : _buildWorkspaceBody(tab),
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: tab,
          onDestinationSelected: (index) =>
              ref.read(navigationTabProvider.notifier).select(index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.grid_view_rounded),
              label: 'Today',
            ),
            NavigationDestination(
              icon: Icon(Icons.insights_rounded),
              label: 'Research',
            ),
            NavigationDestination(
              icon: Icon(Icons.account_tree_rounded),
              label: 'Workflows',
            ),
            NavigationDestination(
              icon: Icon(Icons.tune_rounded),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWorkspaceBody(int tab) {
    final account = ref.watch(sessionProvider).value;
    final workspaceAsync = ref.watch(workspaceProvider);
    Future<void> refresh() => ref.read(workspaceProvider.notifier).refresh();

    return SafeArea(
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
                  return const [
                    SliverFillRemaining(
                      child: EmptyStateView(
                        icon: Icons.language,
                        title: 'Start with your website',
                        subtitle:
                            'Add a company workspace from the web app to get your first GTM insights.',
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
            const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxxl)),
          ],
        ),
      ),
    );
  }
}
