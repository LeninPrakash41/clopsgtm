import '../../core/network/api_client.dart';
import '../../core/utils/formatters.dart';
import '../models/company.dart';
import '../models/research_run.dart';
import '../models/workflow.dart';

class WorkspaceRepository {
  const WorkspaceRepository(this._api);

  final ApiClient _api;

  Future<List<Company>> fetchCompanies() async {
    final data = await _api.get('/api/companies') as List;
    return data
        .map((e) => Company.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(growable: false);
  }

  Future<Company> createCompany({
    required String name,
    required String websiteUrl,
  }) async {
    final data = await _api.post(
      '/api/companies',
      body: {
        'name': name.trim(),
        'website_url': Formatters.normalizeWebsiteUrl(websiteUrl),
      },
    );
    return Company.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<Company> updateCompany({
    required int companyId,
    required String name,
    required String websiteUrl,
  }) async {
    final data = await _api.patch(
      '/api/companies/$companyId',
      body: {
        'name': name.trim(),
        'website_url': Formatters.normalizeWebsiteUrl(websiteUrl),
      },
    );
    return Company.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<void> deleteCompany(int companyId) async {
    await _api.delete('/api/companies/$companyId');
  }

  Future<List<ResearchRun>> fetchResearch(int companyId) async {
    final data = await _api.get('/api/companies/$companyId/research') as List;
    return data
        .map((e) => ResearchRun.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(growable: false);
  }

  Future<ResearchRun> startWebsiteResearch(
    int companyId,
    String websiteUrl,
  ) async {
    final data = await _api.post(
      '/api/companies/$companyId/research',
      body: {'website_url': websiteUrl},
    );
    return ResearchRun.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<List<Workflow>> fetchWorkflows(int companyId) async {
    final data = await _api.get('/api/companies/$companyId/workflows') as List;
    return data
        .map((e) => Workflow.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(growable: false);
  }

  Future<WorkflowRun> runWorkflow(int workflowId) async {
    final data = await _api.post(
      '/api/workflows/$workflowId/runs',
      body: {'input_data': <String, dynamic>{}},
    );
    return WorkflowRun.fromJson(Map<String, dynamic>.from(data as Map));
  }
}
