import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/company.dart';
import '../data/models/research_run.dart';
import '../data/models/workflow.dart';
import 'core_providers.dart';
import 'session_provider.dart';

class WorkspaceState {
  const WorkspaceState({
    required this.companies,
    required this.selectedCompany,
    required this.research,
    required this.workflows,
  });

  const WorkspaceState.empty()
    : companies = const [],
      selectedCompany = null,
      research = const [],
      workflows = const [];

  final List<Company> companies;
  final Company? selectedCompany;
  final List<ResearchRun> research;
  final List<Workflow> workflows;

  int get readyWorkflowsCount => workflows.where((w) => w.enabled).length;
}

class NavigationTabController extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) => state = index;
}

final navigationTabProvider = NotifierProvider<NavigationTabController, int>(
  NavigationTabController.new,
);

class SelectedCompanyIdController extends Notifier<int?> {
  @override
  int? build() => null;

  void select(int? id) => state = id;
}

final selectedCompanyIdProvider =
    NotifierProvider<SelectedCompanyIdController, int?>(
      SelectedCompanyIdController.new,
    );

class WorkspaceController extends AsyncNotifier<WorkspaceState> {
  @override
  Future<WorkspaceState> build() async {
    final account = ref.watch(sessionProvider).value;
    if (account == null) return const WorkspaceState.empty();

    final selectedId = ref.watch(selectedCompanyIdProvider);
    final repo = ref.read(workspaceRepositoryProvider);
    final companies = await repo.fetchCompanies();
    if (companies.isEmpty) return const WorkspaceState.empty();

    final company = selectedId == null
        ? companies.first
        : companies.firstWhere(
            (c) => c.id == selectedId,
            orElse: () => companies.first,
          );

    final results = await Future.wait([
      repo.fetchResearch(company.id),
      repo.fetchWorkflows(company.id),
    ]);

    return WorkspaceState(
      companies: companies,
      selectedCompany: company,
      research: results[0] as List<ResearchRun>,
      workflows: results[1] as List<Workflow>,
    );
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
    await future;
  }

  void selectCompany(int companyId) {
    ref.read(selectedCompanyIdProvider.notifier).select(companyId);
  }

  Future<Company> createCompany({
    required String name,
    required String websiteUrl,
  }) async {
    final created = await ref
        .read(workspaceRepositoryProvider)
        .createCompany(name: name, websiteUrl: websiteUrl);
    ref.read(selectedCompanyIdProvider.notifier).select(created.id);
    await refresh();
    return created;
  }

  Future<Company> updateCompany({
    required int companyId,
    required String name,
    required String websiteUrl,
  }) async {
    final updated = await ref
        .read(workspaceRepositoryProvider)
        .updateCompany(
          companyId: companyId,
          name: name,
          websiteUrl: websiteUrl,
        );
    await refresh();
    return updated;
  }

  Future<void> deleteCompany(int companyId) async {
    await ref.read(workspaceRepositoryProvider).deleteCompany(companyId);
    if (ref.read(selectedCompanyIdProvider) == companyId) {
      ref.read(selectedCompanyIdProvider.notifier).select(null);
    }
    await refresh();
  }

  Future<ResearchRun?> startResearch() async {
    final company = state.value?.selectedCompany;
    if (company == null) return null;
    final created = await ref
        .read(workspaceRepositoryProvider)
        .startWebsiteResearch(company.id, company.websiteUrl);
    await refresh();
    return created;
  }

  Future<WorkflowRun> runWorkflow(Workflow workflow) async {
    final run = await ref
        .read(workspaceRepositoryProvider)
        .runWorkflow(workflow.id);
    ref.invalidateSelf();
    return run;
  }
}

final workspaceProvider =
    AsyncNotifierProvider<WorkspaceController, WorkspaceState>(
      WorkspaceController.new,
    );
