import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/utils/formatters.dart';
import 'package:mobile/data/models/account.dart';
import 'package:mobile/data/models/chat_message.dart';
import 'package:mobile/data/models/research_run.dart';
import 'package:mobile/data/models/workflow.dart';
import 'package:mobile/data/repositories/auth_repository.dart';
import 'package:mobile/data/repositories/chat_repository.dart';
import 'package:mobile/data/repositories/workspace_repository.dart';

void main() {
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
      expect(calls, [
        'POST /api/auth/change-password',
        'POST /api/companies',
        'PATCH /api/companies/9',
        'DELETE /api/companies/9',
      ]);
    });
  });
}
