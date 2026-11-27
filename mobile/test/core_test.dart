import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/core/network/api_exception.dart';
import 'package:mobile/core/utils/formatters.dart';
import 'package:mobile/data/models/account.dart';
import 'package:mobile/data/models/research_run.dart';
import 'package:mobile/data/models/workflow.dart';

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
}
