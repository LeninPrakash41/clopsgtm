import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/core/config/app_config.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/storage/session_storage.dart';
import 'package:mobile/core/utils/formatters.dart';
import 'package:mobile/data/models/account.dart';
import 'package:mobile/data/models/analytics_records.dart';
import 'package:mobile/data/models/chat_message.dart';
import 'package:mobile/data/models/company.dart';
import 'package:mobile/data/models/research_run.dart';
import 'package:mobile/data/models/workflow.dart';
import 'package:mobile/data/repositories/auth_repository.dart';
import 'package:mobile/data/repositories/chat_repository.dart';
import 'package:mobile/data/repositories/workspace_repository.dart';
import 'package:mobile/features/chat/models/chat_response_sections.dart';
import 'package:mobile/features/overview/models/workspace_analytics.dart';
import 'package:mobile/features/research/models/report_sections.dart';
import 'package:mobile/state/core_providers.dart';
import 'package:mobile/state/session_provider.dart';
import 'package:mobile/state/workspace_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AppConfig', () {
    test('uses local emulator or localhost defaults in non-release mode', () {
      expect(
        AppConfig.resolveApiBaseUrl(
          configuredUrl: '',
          isReleaseMode: false,
          isWeb: false,
          platform: TargetPlatform.android,
        ),
        'http://10.0.2.2:8001',
      );
      expect(
        AppConfig.resolveApiBaseUrl(
          configuredUrl: '',
          isReleaseMode: false,
          isWeb: false,
          platform: TargetPlatform.iOS,
        ),
        'http://localhost:8001',
      );
      expect(
        AppConfig.resolveApiBaseUrl(
          configuredUrl: 'http://192.168.1.50:8001/',
          isReleaseMode: false,
          isWeb: false,
          platform: TargetPlatform.android,
        ),
        'http://192.168.1.50:8001',
      );
    });

    test('requires HTTPS API_BASE_URL in release mode', () {
      expect(
        () => AppConfig.resolveApiBaseUrl(
          configuredUrl: '',
          isReleaseMode: true,
          isWeb: false,
          platform: TargetPlatform.android,
        ),
        throwsStateError,
      );
      expect(
        () => AppConfig.resolveApiBaseUrl(
          configuredUrl: 'http://api.clopsai.com',
          isReleaseMode: true,
          isWeb: false,
          platform: TargetPlatform.android,
        ),
        throwsStateError,
      );
      expect(
        AppConfig.resolveApiBaseUrl(
          configuredUrl: 'https://api.clopsai.com/',
          isReleaseMode: true,
          isWeb: false,
          platform: TargetPlatform.android,
        ),
        'https://api.clopsai.com',
      );
    });
  });

  group('Formatters', () {
    test('initials returns up to two uppercase characters', () {
      expect(Formatters.initials('Priya Nair'), 'PN');
      expect(Formatters.initials('alex'), 'A');
      expect(Formatters.initials('   '), 'F');
    });

    test('extractHost strips scheme and www', () {
      expect(Formatters.extractHost('https://www.clopsai.com/path'), 'clopsai.com');
      expect(Formatters.extractHost('acme.com'), 'acme.com');
      expect(Formatters.extractHost(''), '');
    });

    test('titleCase and humanizeKey format snake_case and camelCase', () {
      expect(Formatters.titleCase('market_research'), 'Market Research');
      expect(Formatters.humanizeKey('idealCustomerProfile'), 'Ideal Customer Profile');
    });

    test('fullDateUppercase formats weekday, day, month, and year', () {
      expect(
        Formatters.fullDateUppercase(DateTime(2026, 11, 28, 12, 30)),
        'SATURDAY, 28 NOVEMBER 2026',
      );
    });

    test('displayName capitalizes first letter of each name word', () {
      expect(Formatters.displayName('karthi'), 'Karthi');
      expect(Formatters.displayName('priya nair'), 'Priya Nair');
      expect(Formatters.displayName('   '), 'Founder');
    });
  });

  group('Typed models', () {
    test('Account.fromJson parses nested user, org, and subscription', () {
      final account = Account.fromJson({
        'token': 'tok-123',
        'user': {
          'id': 7,
          'email': 'founder@acme.com',
          'full_name': 'Alex Morgan',
          'superadmin': false,
        },
        'organization': {'id': 2, 'name': 'Acme Labs'},
        'role': 'owner',
        'subscription': {'plan_code': 'free', 'status': 'active'},
      });

      expect(account.token, 'tok-123');
      expect(account.user.fullName, 'Alex Morgan');
      expect(account.organization?.name, 'Acme Labs');
      expect(account.subscription?.planCode, 'free');
    });

    test('ResearchRun filters meta keys out of sectionEntries', () {
      final run = ResearchRun.fromJson({
        'id': 5,
        'company_id': 1,
        'status': 'completed',
        'source_url': 'https://acme.com',
        'findings': {
          'title': 'Acme Market Brief',
          'focus': 'B2B SaaS',
          'summary': 'Strong demand in mid-market.',
          'sources': [
            {'title': 'Report', 'url': 'https://example.com'},
          ],
        },
      });

      expect(run.displayTitle, 'Acme Market Brief');
      expect(run.sectionEntries.map((e) => e.key), ['summary']);
      expect(run.sources, isA<List>());
    });

    test('WorkflowRun extracts typed steps and note', () {
      final run = WorkflowRun.fromJson({
        'id': 9,
        'workflow_id': 3,
        'status': 'completed',
        'output_data': {
          'note': 'Generated from playbook.',
          'steps': [
            {'title': 'Message house', 'result': 'Sharp positioning'},
          ],
        },
      });

      expect(run.note, 'Generated from playbook.');
      expect(run.steps.length, 1);
      expect(run.steps.first.title, 'Message house');
      expect(run.steps.first.value, 'Sharp positioning');
    });
  });

  group('ApiClient', () {
    test('attaches bearer token and decodes JSON payload', () async {
      late http.BaseRequest captured;
      final client = ApiClient(
        baseUrl: 'http://localhost:8001',
        readToken: () => 'secret-token',
        httpClient: MockClient((request) async {
          captured = request;
          return http.Response(jsonEncode({'ok': true}), 200);
        }),
      );

      final result = await client.get('/api/companies') as Map<String, dynamic>;
      expect(result['ok'], true);
      expect(captured.headers['Authorization'], 'Bearer secret-token');
    });

    test('throws ApiException and invokes onUnauthorized on 401', () async {
      var unauthorizedCalled = false;
      final client = ApiClient(
        baseUrl: 'http://localhost:8001',
        readToken: () => 'expired',
        onUnauthorized: () => unauthorizedCalled = true,
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode({'detail': 'Session expired.'}),
            401,
          ),
        ),
      );

      await expectLater(
        () => client.get('/api/auth/me'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.message, 'message', 'Session expired.')
              .having((e) => e.isUnauthorized, 'isUnauthorized', true),
        ),
      );
      expect(unauthorizedCalled, true);
    });
  });

  group('Copilot Chat', () {
    test('ChatMessage extracts tool action badges and refresh flag', () {
      final toolMsg = ChatMessage.fromJson({
        'id': 2,
        'company_id': 1,
        'role': 'assistant',
        'content': 'Saved your draft plan.',
        'action': {
          'provider': 'openai',
          'actions': [
            {
              'name': 'create_gtm_plan',
              'result': {'action': 'plan_created', 'plan_id': 9},
            },
          ],
        },
        'created_at': '2026-11-28T05:10:00Z',
      });

      expect(toolMsg.isUser, false);
      expect(toolMsg.actionBadges, ['Plan draft saved']);
      expect(toolMsg.triggeredWorkspaceRefresh, true);

      final helpMsg = ChatMessage.fromJson({
        'id': 3,
        'company_id': 1,
        'role': 'assistant',
        'content': 'Connect OpenAI key.',
        'action': {'action': 'openai_key_required'},
      });

      expect(helpMsg.actionBadges, ['OpenAI key needed']);
      expect(helpMsg.triggeredWorkspaceRefresh, false);
    });

    test('ChatRepository calls fetch, send, status, and clear endpoints', () async {
      final calls = <String>[];
      final client = ApiClient(
        baseUrl: 'http://localhost:8001',
        readToken: () => 'tok',
        httpClient: MockClient((request) async {
          calls.add('${request.method} ${request.url.path}');
          if (request.method == 'GET' && request.url.path == '/api/ai/status') {
            return http.Response(
              jsonEncode({'configured': true, 'model': 'gpt-6.2-astra'}),
              200,
            );
          }
          if (request.method == 'GET' &&
              request.url.path == '/api/companies/7/chat') {
            return http.Response(jsonEncode([]), 200);
          }
          if (request.method == 'POST' &&
              request.url.path == '/api/companies/7/chat') {
            return http.Response(
              jsonEncode({
                'user': {
                  'id': 10,
                  'company_id': 7,
                  'role': 'user',
                  'content': 'Draft a plan',
                },
                'assistant': {
                  'id': 11,
                  'company_id': 7,
                  'role': 'assistant',
                  'content': 'Done.',
                  'action': {'action': 'plan_created'},
                },
                'provider_configured': true,
              }),
              200,
            );
          }
          if (request.method == 'DELETE' &&
              request.url.path == '/api/companies/7/chat') {
            return http.Response('', 204);
          }
          return http.Response('Not found', 404);
        }),
      );

      final repo = ChatRepository(client);
      final status = await repo.fetchAiStatus();
      final messages = await repo.fetchMessages(7);
      final sent = await repo.sendMessage(7, 'Draft a plan');
      await repo.clearHistory(7);

      expect(status.configured, true);
      expect(messages, isEmpty);
      expect(sent.assistant.actionBadges, ['Plan draft saved']);
      expect(calls, [
        'GET /api/ai/status',
        'GET /api/companies/7/chat',
        'POST /api/companies/7/chat',
        'DELETE /api/companies/7/chat',
      ]);
    });
  });

  group('Settings & Company CRUD', () {
    test('Formatters normalizeWebsiteUrl prepends https when omitted', () {
      expect(Formatters.normalizeWebsiteUrl('acme.com'), 'https://acme.com');
      expect(
        Formatters.normalizeWebsiteUrl('http://localhost:3001'),
        'http://localhost:3001',
      );
      expect(Formatters.normalizeWebsiteUrl('   '), '');
    });

    test('AuthRepository changePassword and WorkspaceRepository company CRUD', () async {
      final calls = <String>[];
      Map<String, dynamic>? lastBody;
      final client = ApiClient(
        baseUrl: 'http://localhost:8001',
        readToken: () => 'tok',
        httpClient: MockClient((request) async {
          calls.add('${request.method} ${request.url.path}');
          if (request.body.isNotEmpty) {
            lastBody = jsonDecode(request.body) as Map<String, dynamic>;
          }
          if (request.method == 'POST' &&
              request.url.path == '/api/auth/change-password') {
            return http.Response(jsonEncode({'status': 'updated'}), 200);
          }
          if (request.method == 'POST' &&
              request.url.path == '/api/auth/delete-account') {
            return http.Response(jsonEncode({'status': 'deleted'}), 200);
          }
          if (request.method == 'POST' && request.url.path == '/api/companies') {
            return http.Response(
              jsonEncode({
                'id': 9,
                'name': 'Delta Co',
                'website_url': 'https://delta.io',
              }),
              201,
            );
          }
          if (request.method == 'PATCH' &&
              request.url.path == '/api/companies/9') {
            return http.Response(
              jsonEncode({
                'id': 9,
                'name': 'Delta Labs',
                'website_url': 'https://deltalabs.io',
              }),
              200,
            );
          }
          if (request.method == 'DELETE' &&
              request.url.path == '/api/companies/9') {
            return http.Response('', 204);
          }
          return http.Response('Not found', 404);
        }),
      );

      final authRepo = AuthRepository(client);
      await authRepo.changePassword(
        currentPassword: 'old-password-1',
        newPassword: 'new-password-123',
      );
      expect(lastBody, {
        'current_password': 'old-password-1',
        'new_password': 'new-password-123',
      });

      final wsRepo = WorkspaceRepository(client);
      final created = await wsRepo.createCompany(
        name: 'Delta Co',
        websiteUrl: 'delta.io',
      );
      expect(created.id, 9);
      expect(lastBody?['website_url'], 'https://delta.io');

      final updated = await wsRepo.updateCompany(
        companyId: 9,
        name: 'Delta Labs',
        websiteUrl: 'https://deltalabs.io',
      );
      expect(updated.name, 'Delta Labs');

      await wsRepo.deleteCompany(9);
      await authRepo.deleteAccount(password: 'new-password-123');
      expect(lastBody, {'password': 'new-password-123'});
      expect(calls, [
        'POST /api/auth/change-password',
        'POST /api/companies',
        'PATCH /api/companies/9',
        'DELETE /api/companies/9',
        'POST /api/auth/delete-account',
      ]);
    });
  });

  group('WorkspaceAnalytics', () {
    test('matches web readiness, 4-series trend, 5 foundations, and sales stats', () {
      const company = Company(
        id: 1,
        name: 'Acme Labs',
        websiteUrl: 'https://acme.com',
      );
      final now = DateTime.utc(2026, 11, 28, 12, 0);
      final state = WorkspaceState(
        companies: const [company],
        selectedCompany: company,
        research: [
          ResearchRun(
            id: 1,
            companyId: 1,
            status: 'completed',
            sourceUrl: 'https://acme.com',
            createdAt: now.subtract(const Duration(days: 2)).toIso8601String(),
          ),
          ResearchRun(
            id: 2,
            companyId: 1,
            status: 'failed',
            sourceUrl: 'https://acme.com',
            createdAt: now.subtract(const Duration(days: 20)).toIso8601String(),
          ),
        ],
        workflows: const [
          Workflow(
            id: 5,
            companyId: 1,
            name: 'Launch plan',
            description: 'Draft launch',
            trigger: 'manual',
            enabled: true,
          ),
        ],
        workflowRuns: [
          WorkflowRun(
            id: 11,
            workflowId: 5,
            status: 'completed',
            createdAt: now.subtract(const Duration(days: 1)).toIso8601String(),
          ),
          WorkflowRun(
            id: 12,
            workflowId: 5,
            status: 'failed',
            createdAt: now.subtract(const Duration(days: 3)).toIso8601String(),
          ),
        ],
        plans: const [GtmPlanSummary(id: 1, status: 'active')],
        competitors: const [CompetitorSummary(id: 1, name: 'Rival')],
        signals: [
          MarketSignalSummary(
            id: 1,
            observedAt: now.subtract(const Duration(days: 1)).toIso8601String(),
          ),
        ],
        artifacts: const [GtmArtifactSummary(id: 1, status: 'planned')],
        leads: [
          AnalyticsLead(
            id: 1,
            name: 'Alex Morgan',
            emailStatus: 'verified',
            suppressed: false,
            source: 'apollo',
            createdAt: now.subtract(const Duration(days: 1)).toIso8601String(),
          ),
          AnalyticsLead(
            id: 2,
            name: 'Jamie Lee',
            emailStatus: 'unknown',
            suppressed: true,
            source: 'manual',
            createdAt: now.subtract(const Duration(days: 12)).toIso8601String(),
          ),
        ],
        approvals: [
          ExecutionApprovalSummary(
            id: 1,
            companyId: 1,
            action: 'email_send',
            status: 'pending',
            createdAt: now.subtract(const Duration(days: 1)).toIso8601String(),
          ),
          ExecutionApprovalSummary(
            id: 2,
            companyId: 1,
            action: 'email_send',
            status: 'sent',
            createdAt: now.subtract(const Duration(days: 2)).toIso8601String(),
          ),
        ],
      );

      final week = WorkspaceAnalytics.compute(
        workspace: state,
        periodDays: 7,
        now: now,
      );
      // Web formula: 1 plan*12 + 1 competitor*8 + 1 completed research*12 = 32
      expect(week.readinessPercent, 32);
      expect(week.completedResearchCount, 1);
      expect(week.totalResearchCount, 2);
      expect(week.recentResearchCount, 1);
      expect(week.competitorsCount, 1);
      expect(week.recentSignalsCount, 1);
      expect(week.recentRunsCount, 2);
      expect(week.automationSuccessPercent, 50);
      expect(week.trendBuckets.length, 8);
      // 1 lead + 1 research + 1 signal + 2 runs in 7d = 5 events
      expect(week.totalEventsInPeriod, 5);
      expect(week.foundations.map((f) => f.label).toList(), [
        'Market evidence',
        'GTM strategy',
        'Competitive coverage',
        'Sales-ready contacts',
        'Execution system',
      ]);
      expect(week.totalLeadsCount, 2);
      expect(week.verifiedLeadsCount, 1);
      expect(week.eligibleLeadsCount, 1);
      expect(week.pendingApprovals.length, 1);
      expect(week.sentInRangeCount, 1);
      expect(
        week.focusItems.any((f) => f.title == '1 outreach approval waiting'),
        isTrue,
      );

      final month = WorkspaceAnalytics.compute(
        workspace: state,
        periodDays: 30,
        now: now,
      );
      expect(month.recentResearchCount, 2);
      expect(month.recentLeadsCount, 2);
      expect(month.totalEventsInPeriod, 7);
    });
  });

  group('ReportSectionParser', () {
    test('splits markdown headings and maps web category titles & tones', () {
      const sample = '''
## 1. Company and offer
* **Product:** Clops GTM

**Ideal customer profile:**
- Founders at seed SaaS startups

### Risks and assumptions
> Early pipeline assumes inbound traffic.
''';
      final sections = ReportSectionParser.parse(sample);
      expect(sections.length, 3);
      expect(sections[0].category.title, 'Company & offer');
      expect(sections[0].category.tone, ReportCategoryTone.mint);
      expect(sections[1].category.title, 'Ideal customer profile');
      expect(sections[1].category.tone, ReportCategoryTone.blue);
      expect(sections[2].category.title, 'Risks & assumptions');
      expect(sections[2].category.tone, ReportCategoryTone.amber);
    });
  });

  group('ChatResponseParser & ChatActionDetail', () {
    test('splits multi-section markdown responses with optional lead', () {
      const sample = '''
Here is a quick positioning brief for **Acme Labs**.

### Target audience
- VP Marketing at Series A B2B SaaS
- Growth leads looking for faster GTM loops

### Next steps
1. Run competitor scan
2. Draft Q2 launch plan
''';
      final parsed = ChatResponseParser.parse(sample);
      expect(parsed.hasStructuredSections, isTrue);
      expect(parsed.leadMarkdown, 'Here is a quick positioning brief for **Acme Labs**.');
      expect(parsed.sections.length, 2);
      expect(parsed.sections[0].title, 'Target audience');
      expect(parsed.sections[1].title, 'Next steps');
    });

    test('reformats legacy single-line fallback answers into structured sections', () {
      const legacy =
          "I’m connected to the Acme Labs workspace (https://acme.com). "
          "Enabled agents: Market Scout. "
          "Saved context: ICP: Seed SaaS teams. "
          "Workflows: Launch Brief. "
          "Add an OpenAI API key to enable open-ended AI answers; I can create a starter GTM draft when you ask directly.";
      final parsed = ChatResponseParser.parse(legacy);
      expect(parsed.hasStructuredSections, isTrue);
      expect(parsed.sections.map((s) => s.title), [
        'Workspace snapshot',
        'Next step',
      ]);
    });

    test('extracts structured action details with artifact titles and errors', () {
      const msg = ChatMessage(
        id: 42,
        companyId: 1,
        role: 'assistant',
        content: 'Created plan draft.',
        action: {
          'actions': [
            {
              'name': 'create_gtm_plan',
              'result': {
                'action': 'plan_created',
                'plan_id': 7,
                'title': 'Acme Q2 Launch Plan',
                'status': 'draft',
              },
            },
            {
              'name': 'run_market_research',
              'result': {
                'action': 'research_failed',
                'error': 'Website timed out.',
              },
            },
          ],
        },
      );
      expect(msg.actionDetails.length, 2);
      expect(msg.actionDetails[0].badgeLabel, 'Plan draft saved');
      expect(msg.actionDetails[0].detailText, 'Acme Q2 Launch Plan');
      expect(msg.actionDetails[0].isWarning, isFalse);
      expect(msg.actionDetails[1].badgeLabel, 'Research needs attention');
      expect(msg.actionDetails[1].detailText, 'Website timed out.');
      expect(msg.actionDetails[1].isWarning, isTrue);
    });
  });

  group('SessionStorage', () {
    test('stores token in secure storage and migrates legacy SharedPreferences token', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      FlutterSecureStorage.setMockInitialValues({});
      SharedPreferences.setMockInitialValues({'session_token': 'legacy-tok'});

      const storage = SessionStorage();
      expect(await storage.readToken(), 'legacy-tok');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('session_token'), isNull);

      await storage.saveToken('fresh-tok');
      expect(await storage.readToken(), 'fresh-tok');

      await storage.clearToken();
      expect(await storage.readToken(), isNull);
    });
  });

  group('SessionController deleteAccount', () {
    test('clears stored token and resets navigation and company selection', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      FlutterSecureStorage.setMockInitialValues({'session_token': 'tok-abc'});
      SharedPreferences.setMockInitialValues({
        'onboarding_seen': true,
      });

      final calls = <String>[];
      final container = ProviderContainer(
        overrides: [
          httpClientProvider.overrideWithValue(
            MockClient((request) async {
              calls.add('${request.method} ${request.url.path}');
              if (request.method == 'GET' && request.url.path == '/api/auth/me') {
                return http.Response(
                  jsonEncode({
                    'token': 'tok-abc',
                    'user': {
                      'id': 7,
                      'email': 'founder@acme.com',
                      'full_name': 'Priya Nair',
                      'superadmin': false,
                    },
                    'organization': {'id': 2, 'name': 'Acme Labs'},
                    'role': 'owner',
                    'subscription': {'plan_code': 'free', 'status': 'active'},
                  }),
                  200,
                );
              }
              if (request.method == 'POST' &&
                  request.url.path == '/api/auth/delete-account') {
                expect(request.headers['Authorization'], 'Bearer tok-abc');
                expect(jsonDecode(request.body), {'password': 'my-password-1'});
                return http.Response(jsonEncode({'status': 'deleted'}), 200);
              }
              return http.Response('Not found', 404);
            }),
          ),
        ],
      );
      addTearDown(container.dispose);

      final restored = await container.read(sessionProvider.future);
      expect(restored?.user.id, 7);

      container.read(navigationTabProvider.notifier).select(3);
      container.read(selectedCompanyIdProvider.notifier).select(42);
      expect(container.read(navigationTabProvider), 3);
      expect(container.read(selectedCompanyIdProvider), 42);

      await container
          .read(sessionProvider.notifier)
          .deleteAccount(password: 'my-password-1');

      expect(calls, ['GET /api/auth/me', 'POST /api/auth/delete-account']);
      expect(container.read(sessionProvider).value, isNull);
      expect(container.read(authTokenProvider), isNull);
      expect(await container.read(sessionStorageProvider).readToken(), isNull);
      expect(container.read(navigationTabProvider), 0);
      expect(container.read(selectedCompanyIdProvider), isNull);
    });
  });
}
