import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/app.dart';
import 'package:mobile/data/models/account.dart';
import 'package:mobile/data/models/api_key_info.dart';
import 'package:mobile/data/models/company.dart';
import 'package:mobile/data/models/research_run.dart';
import 'package:mobile/data/models/workflow.dart';
import 'package:mobile/state/session_provider.dart';
import 'package:mobile/state/settings_provider.dart';
import 'package:mobile/state/workspace_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSessionController extends SessionController {
  _FakeSessionController(this._initial);
  final Account? _initial;

  @override
  Future<Account?> build() async => _initial;
}

class _FakeWorkspaceController extends WorkspaceController {
  _FakeWorkspaceController(this._initial);
  final WorkspaceState _initial;

  @override
  Future<WorkspaceState> build() async => _initial;
}

class _FakeApiKeysController extends ApiKeysController {
  _FakeApiKeysController(this._initial);
  final List<ApiKeyInfo> _initial;

  @override
  Future<List<ApiKeyInfo>> build() async => _initial;
}

Widget _signedInApp(WorkspaceState workspace) {
  const account = Account(
    token: 'test-token',
    user: UserProfile(id: 1, email: 'founder@acme.com', fullName: 'Priya Nair'),
    organization: OrganizationInfo(id: 1, name: 'Acme Labs'),
    role: 'owner',
    subscription: SubscriptionInfo(planCode: 'free', status: 'active'),
  );

  return ProviderScope(
    overrides: [
      sessionProvider.overrideWith(() => _FakeSessionController(account)),
      workspaceProvider.overrideWith(() => _FakeWorkspaceController(workspace)),
      apiKeysProvider.overrideWith(
        () => _FakeApiKeysController(const [
          ApiKeyInfo(
            id: 1,
            provider: 'openai',
            label: 'OpenAI',
            hint: '1234',
          ),
        ]),
      ),
    ],
    child: const ClopsGtmApp(),
  );
}

void main() {
  testWidgets('shows Clops GTM sign in when unauthenticated', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ProviderScope(child: ClopsGtmApp()));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back.'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);

    await tester.tap(find.text('New to Clops GTM? Create a free account'));
    await tester.pumpAndSettle();

    expect(find.text('Build your GTM plan.'), findsOneWidget);
    expect(find.text('Create free workspace'), findsOneWidget);
  });

  testWidgets('renders workspace tabs, report viewer, and company switcher', (
    tester,
  ) async {
    const companyA = Company(
      id: 1,
      name: 'Acme Labs',
      websiteUrl: 'https://acme.com',
    );
    const companyB = Company(
      id: 2,
      name: 'Beta Corp',
      websiteUrl: 'https://beta.io',
    );

    final workspace = WorkspaceState(
      companies: const [companyA, companyB],
      selectedCompany: companyA,
      research: const [
        ResearchRun(
          id: 10,
          companyId: 1,
          status: 'completed',
          sourceUrl: 'https://acme.com',
          findings: {
            'title': 'Acme Market Analysis',
            'summary': 'Strong demand in mid-market.',
          },
        ),
      ],
      workflows: const [
        Workflow(
          id: 20,
          companyId: 1,
          name: 'Message house builder',
          description: 'Build core positioning.',
          trigger: 'manual',
          enabled: true,
        ),
      ],
    );

    await tester.pumpWidget(_signedInApp(workspace));
    await tester.pumpAndSettle();

    // Today tab shows hero card + Switch badge + animated metric counts
    expect(find.text('Today'), findsWidgets);
    expect(find.text('Acme Labs'), findsOneWidget);
    expect(find.text('Switch'), findsOneWidget);

    // Open company switcher sheet
    await tester.tap(find.text('Switch'));
    await tester.pumpAndSettle();
    expect(find.text('Switch workspace'), findsOneWidget);
    expect(find.text('Beta Corp'), findsOneWidget);
    await tester.tap(find.text('Beta Corp'));
    await tester.pumpAndSettle();

    // Scroll to recent research and open Market Report screen
    await tester.scrollUntilVisible(
      find.text('Acme Market Analysis'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Acme Market Analysis'), findsOneWidget);
    await tester.tap(find.text('Acme Market Analysis'));
    await tester.pumpAndSettle();

    expect(find.text('Market report'), findsOneWidget);
    expect(find.text('Completed'), findsOneWidget);
    expect(find.text('Strong demand in mid-market.'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Switch to Research tab
    await tester.tap(find.byIcon(Icons.insights_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Market research'), findsOneWidget);
    expect(find.text('Analyze my website'), findsOneWidget);

    // Switch to Workflows tab
    await tester.tap(find.byIcon(Icons.account_tree_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Message house builder'), findsOneWidget);
    expect(find.text('Manual'), findsOneWidget);

    // Switch to Settings tab
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Connected · key is encrypted'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Sign out'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Sign out'), findsOneWidget);
  });
}
