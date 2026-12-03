import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:mobile/app.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/core/theme/app_text_styles.dart';
import 'package:mobile/core/utils/external_links.dart';
import 'package:mobile/data/models/account.dart';
import 'package:mobile/data/models/analytics_records.dart';
import 'package:mobile/data/models/api_key_info.dart';
import 'package:mobile/data/models/chat_message.dart';
import 'package:mobile/data/models/company.dart';
import 'package:mobile/data/models/research_run.dart';
import 'package:mobile/data/models/workflow.dart';
import 'package:mobile/data/repositories/auth_repository.dart';
import 'package:mobile/data/repositories/chat_repository.dart';
import 'package:mobile/data/repositories/workspace_repository.dart';
import 'package:mobile/core/utils/formatters.dart';
import 'package:mobile/features/shared/widgets/brand_mark.dart';
import 'package:mobile/features/shell/widgets/workspace_app_bar.dart';
import 'package:mobile/features/shell/widgets/workspace_nav_bar.dart';
import 'package:mobile/features/chat/widgets/chat_message_bubble.dart';
import 'package:mobile/features/overview/widgets/company_hero_card.dart';
import 'package:mobile/features/research/research_report_screen.dart';
import 'package:mobile/state/core_providers.dart';
import 'package:mobile/state/session_provider.dart';
import 'package:mobile/state/settings_provider.dart';
import 'package:mobile/state/workspace_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestAssetBundle extends AssetBundle {
  static final Uint8List _oneByOnePng = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
  );

  @override
  Future<ByteData> load(String key) async {
    if (key == 'assets/images/logo.png') {
      return ByteData.view(_oneByOnePng.buffer);
    }
    throw FlutterError('Asset not found: $key');
  }

  @override
  Future<T> loadStructuredBinaryData<T>(
    String key,
    FutureOr<T> Function(ByteData data) parser,
  ) async {
    if (key == 'AssetManifest.bin') {
      final manifest = const StandardMessageCodec().encodeMessage({
        'assets/images/logo.png': [
          {'asset': 'assets/images/logo.png'},
        ],
      })!;
      return parser(manifest);
    }
    return parser(await load(key));
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async => '{}';
}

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

class _FakeChatRepository extends ChatRepository {
  _FakeChatRepository()
    : super(
        ApiClient(
          httpClient: _NeverHttpClient(),
          readToken: () => null,
        ),
      );

  final List<ChatMessage> stored = [];

  @override
  Future<List<ChatMessage>> fetchMessages(int companyId) async =>
      List<ChatMessage>.from(stored);

  @override
  Future<AiStatus> fetchAiStatus() async =>
      const AiStatus(configured: true, model: 'gpt-6.2-astra');

  @override
  Future<ChatSendResult> sendMessage(int companyId, String message) async {
    final user = ChatMessage(
      id: 1,
      companyId: companyId,
      role: 'user',
      content: message,
    );
    final assistant = ChatMessage(
      id: 2,
      companyId: companyId,
      role: 'assistant',
      content: 'I created an editable GTM plan draft for Acme Labs.',
      action: const {'action': 'plan_created'},
    );
    stored
      ..add(user)
      ..add(assistant);
    return ChatSendResult(
      user: user,
      assistant: assistant,
      providerConfigured: true,
    );
  }

  @override
  Future<void> clearHistory(int companyId) async {
    stored.clear();
  }
}

class _NeverHttpClient extends Fake implements http.Client {}

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository()
    : super(
        ApiClient(
          httpClient: _NeverHttpClient(),
          readToken: () => null,
        ),
      );

  String? lastNewPassword;
  String? lastDeletedPassword;

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    lastNewPassword = newPassword;
  }

  @override
  Future<void> deleteAccount({required String password}) async {
    lastDeletedPassword = password;
  }
}

class _FakeWorkspaceRepository extends WorkspaceRepository {
  _FakeWorkspaceRepository(List<Company> initial)
    : companies = List<Company>.from(initial),
      super(
        ApiClient(
          httpClient: _NeverHttpClient(),
          readToken: () => null,
        ),
      );

  final List<Company> companies;
  int _nextId = 100;

  @override
  Future<List<Company>> fetchCompanies() async => List<Company>.from(companies);

  @override
  Future<List<ResearchRun>> fetchResearch(int companyId) async => const [];

  @override
  Future<List<Workflow>> fetchWorkflows(int companyId) async => const [];

  @override
  Future<List<WorkflowRun>> fetchWorkflowRuns(int workflowId) async => const [];

  @override
  Future<List<GtmPlanSummary>> fetchPlans(int companyId) async => const [];

  @override
  Future<List<CompetitorSummary>> fetchCompetitors(int companyId) async =>
      const [];

  @override
  Future<List<MarketSignalSummary>> fetchSignals(int companyId) async =>
      const [];

  @override
  Future<List<GtmArtifactSummary>> fetchArtifacts(int companyId) async =>
      const [];

  @override
  Future<List<AnalyticsLead>> fetchLeads(int companyId) async => const [];

  @override
  Future<List<ExecutionApprovalSummary>> fetchApprovals(int companyId) async =>
      const [];

  @override
  Future<Company> createCompany({
    required String name,
    required String websiteUrl,
  }) async {
    final created = Company(
      id: _nextId++,
      name: name.trim(),
      websiteUrl: websiteUrl,
    );
    companies.insert(0, created);
    return created;
  }

  @override
  Future<Company> updateCompany({
    required int companyId,
    required String name,
    required String websiteUrl,
  }) async {
    final idx = companies.indexWhere((c) => c.id == companyId);
    final updated = Company(
      id: companyId,
      name: name.trim(),
      websiteUrl: websiteUrl,
    );
    if (idx != -1) companies[idx] = updated;
    return updated;
  }

  @override
  Future<void> deleteCompany(int companyId) async {
    companies.removeWhere((c) => c.id == companyId);
  }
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
      splashDurationProvider.overrideWithValue(Duration.zero),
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
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'Clops GTM',
      packageName: 'com.clopsgtm.app',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });

  testWidgets('shows Clops GTM sign in when onboarding already seen', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboarding_seen': true});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [splashDurationProvider.overrideWithValue(Duration.zero)],
        child: const ClopsGtmApp(),
      ),
    );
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

    // Overview tab shows WorkspaceAppBar (avatar, uppercase date, greeting + name),
    // no BrandMark, hero card + Switch badge + floating WorkspaceNavBar
    final appBarGreeting = '${Formatters.greeting()}, Priya Nair';
    expect(find.byType(WorkspaceAppBar), findsOneWidget);
    expect(find.byType(BrandMark), findsNothing);
    expect(find.text(Formatters.fullDateUppercase()), findsOneWidget);
    expect(find.text(appBarGreeting), findsOneWidget);
    expect(find.text('PN'), findsOneWidget);
    expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);
    expect(find.byType(WorkspaceNavBar), findsOneWidget);
    expect(find.text('Overview'), findsOneWidget);
    expect(
      find.text('Workspace pulse · Readiness & next moves'),
      findsOneWidget,
    );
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
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Acme Market Analysis'));
    await tester.pumpAndSettle();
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
    expect(find.byType(WorkspaceAppBar), findsOneWidget);
    expect(find.byType(BrandMark), findsNothing);
    expect(find.text(appBarGreeting), findsOneWidget);
    expect(find.text('Market intelligence & website scans'), findsOneWidget);
    expect(find.text('Analyze my website'), findsOneWidget);
    expect(find.text('Market reports'), findsOneWidget);

    // Switch to Workflows tab
    await tester.tap(find.byIcon(Icons.account_tree_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(WorkspaceAppBar), findsOneWidget);
    expect(find.byType(BrandMark), findsNothing);
    expect(find.text(appBarGreeting), findsOneWidget);
    expect(
      find.text('Automated playbooks & reviewable outputs'),
      findsOneWidget,
    );
    expect(find.text('Your playbooks'), findsOneWidget);
    expect(find.text('Message house builder'), findsOneWidget);
    expect(find.text('Manual'), findsOneWidget);
    expect(find.text('Ready'), findsOneWidget);

    // Tapping profile in WorkspaceAppBar opens Settings tab (no BrandMark)
    await tester.tap(find.text(appBarGreeting));
    await tester.pumpAndSettle();
    expect(find.byType(WorkspaceAppBar), findsOneWidget);
    expect(find.byType(BrandMark), findsNothing);
    expect(find.text(appBarGreeting), findsOneWidget);
    expect(find.text('Account & workspace'), findsOneWidget);
    expect(find.text('Acme Labs'), findsOneWidget);
    expect(find.text('Beta Corp'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Active'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('•••• 1234'), findsOneWidget);
    expect(find.text('Connected · key is encrypted'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Sign out'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Sign out'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Clops GTM Mobile · v1.0.0 (1)'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Clops GTM Mobile · v1.0.0 (1)'), findsOneWidget);
  });

  testWidgets('BrandMark falls back to default container when logo missing', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: BrandMark(assetPath: 'assets/images/missing_logo.png'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.north_east_rounded), findsOneWidget);
    expect(find.text('clops'), findsOneWidget);
    expect(find.text('GTM'), findsOneWidget);
  });

  testWidgets('BrandMark renders custom asset image when present', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: DefaultAssetBundle(
          bundle: _TestAssetBundle(),
          child: const Scaffold(body: BrandMark()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Image), findsOneWidget);
    expect(find.byIcon(Icons.north_east_rounded), findsNothing);
  });

  testWidgets('ClopsSplashScreen displays branding and navigates to OnboardingScreen', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ProviderScope(child: ClopsGtmApp()));

    // Mid-splash frame
    await tester.pump(const Duration(milliseconds: 1800));
    expect(find.text('clops'), findsOneWidget);
    expect(find.text('GTM'), findsOneWidget);
    expect(find.text('Your next move starts here.'), findsOneWidget);
    expect(find.text('RESEARCH  •  PLAN  •  GROW'), findsOneWidget);

    // Complete 2600ms animation + 450ms fade transition to SessionGate -> OnboardingScreen
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();
    expect(
      find.text('Turn your website into a growth strategy.'),
      findsOneWidget,
    );
  });

  testWidgets('OnboardingScreen walks through 4 slides and opens Register', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [splashDurationProvider.overrideWithValue(Duration.zero)],
        child: const ClopsGtmApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Slide 1
    expect(
      find.text('Turn your website into a growth strategy.'),
      findsOneWidget,
    );
    expect(find.text('Growth map'), findsOneWidget);
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Slide 2
    expect(
      find.text('Understand your market & launch with a plan.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Slide 3
    expect(
      find.text('Watch competitors & run repeatable workflows.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    // Slide 4 -> Create free workspace opens AuthScreen in Register mode
    expect(find.text('Less guesswork. More deliberate growth.'), findsOneWidget);
    await tester.tap(find.text('Create free workspace'));
    await tester.pumpAndSettle();
    expect(find.text('Build your GTM plan.'), findsOneWidget);
  });

  testWidgets('OnboardingScreen Skip opens AuthScreen in Sign-in mode', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [splashDurationProvider.overrideWithValue(Duration.zero)],
        child: const ClopsGtmApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back.'), findsOneWidget);
  });

  testWidgets('AppTheme applies Inter fontFamily globally across screens', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboarding_seen': true});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [splashDurationProvider.overrideWithValue(Duration.zero)],
        child: const ClopsGtmApp(),
      ),
    );
    await tester.pumpAndSettle();

    final BuildContext context = tester.element(find.text('Welcome back.'));
    final theme = Theme.of(context);
    expect(theme.textTheme.bodyMedium?.fontFamily, AppTextStyles.fontFamily);
    expect(
      theme.appBarTheme.titleTextStyle?.fontFamily,
      AppTextStyles.fontFamily,
    );
    expect(
      theme.inputDecorationTheme.hintStyle?.fontFamily,
      AppTextStyles.fontFamily,
    );
    expect(AppTextStyles.displayTitle.fontFamily, 'Inter');
  });

  testWidgets('AuthScreen validation, mode switch, and password toggle work', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboarding_seen': true});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [splashDurationProvider.overrideWithValue(Duration.zero)],
        child: const ClopsGtmApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Encrypted'), findsNothing);
    expect(find.text('Log in'), findsNothing);
    expect(find.text('Register'), findsNothing);
    expect(find.text('Confirm password'), findsNothing);

    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);

    await tester.ensureVisible(
      find.text('New to Clops GTM? Create a free account'),
    );
    await tester.tap(find.text('New to Clops GTM? Create a free account'));
    await tester.pumpAndSettle();
    expect(find.text('Build your GTM plan.'), findsOneWidget);
    expect(
      find.text('Use at least 10 characters for workspace security'),
      findsOneWidget,
    );
    expect(find.text('Confirm password'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'secret12345',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirm password'),
      'different12',
    );
    await tester.ensureVisible(find.text('Create free workspace'));
    await tester.tap(find.text('Create free workspace'));
    await tester.pumpAndSettle();
    expect(find.text('Passwords do not match'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirm password'),
      'secret12345',
    );
    await tester.pumpAndSettle();
    expect(find.text('Passwords do not match'), findsNothing);

    await tester.ensureVisible(find.byTooltip('Show password'));
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(find.byTooltip('Hide password'), findsOneWidget);

    await tester.ensureVisible(find.byTooltip('Show confirm password'));
    await tester.tap(find.byTooltip('Show confirm password'));
    await tester.pump();
    expect(find.byTooltip('Hide confirm password'), findsOneWidget);

    await tester.ensureVisible(find.text('Already have an account? Sign in'));
    await tester.tap(find.text('Already have an account? Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome back.'), findsOneWidget);
    expect(find.text('Confirm password'), findsNothing);
  });

  testWidgets(
    'Overview screen shows AI Chat floating button and opens CopilotChatScreen',
    (tester) async {
      const company = Company(
        id: 1,
        name: 'Acme Labs',
        websiteUrl: 'https://acme.com',
      );
      final workspace = const WorkspaceState(
        companies: [company],
        selectedCompany: company,
        research: [],
        workflows: [],
      );
      final chatRepo = _FakeChatRepository();
      const account = Account(
        token: 'test-token',
        user: UserProfile(
          id: 1,
          email: 'founder@acme.com',
          fullName: 'Priya Nair',
        ),
        organization: OrganizationInfo(id: 1, name: 'Acme Labs'),
        role: 'owner',
        subscription: SubscriptionInfo(planCode: 'free', status: 'active'),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            splashDurationProvider.overrideWithValue(Duration.zero),
            sessionProvider.overrideWith(() => _FakeSessionController(account)),
            workspaceProvider.overrideWith(
              () => _FakeWorkspaceController(workspace),
            ),
            apiKeysProvider.overrideWith(() => _FakeApiKeysController(const [])),
            chatRepositoryProvider.overrideWithValue(chatRepo),
          ],
          child: const ClopsGtmApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Floating AI Chat button is visible on Overview tab only
      expect(find.text('AI Chat'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.insights_rounded));
      await tester.pumpAndSettle();
      expect(find.text('AI Chat'), findsNothing);

      await tester.tap(find.byIcon(Icons.grid_view_rounded));
      await tester.pumpAndSettle();
      expect(find.text('AI Chat'), findsOneWidget);

      // Open GTM Copilot chat screen
      await tester.tap(find.text('AI Chat'));
      await tester.pumpAndSettle();

      expect(find.text('GTM Copilot'), findsOneWidget);
      expect(find.text('Acme Labs · AI connected'), findsOneWidget);
      expect(find.text('What are you working through?'), findsOneWidget);

      // Tap a suggestion and send it
      await tester.tap(find.text('Draft a launch plan for our product'));
      await tester.pump();
      await tester.tap(find.byTooltip('Send message'));
      await tester.pumpAndSettle();

      expect(
        find.text('Draft a launch plan for our product'),
        findsOneWidget,
      );
      expect(
        find.text('I created an editable GTM plan draft for Acme Labs.'),
        findsOneWidget,
      );
      expect(find.text('Plan draft saved'), findsOneWidget);

      // Clear chat history
      await tester.tap(find.byTooltip('Clear chat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();

      expect(find.text('What are you working through?'), findsOneWidget);
    },
  );

  testWidgets(
    'Settings opens Change Password, Help Center, and Company Workspaces CRUD',
    (tester) async {
      final authRepo = _FakeAuthRepository();
      final workspaceRepo = _FakeWorkspaceRepository(const [
        Company(id: 1, name: 'Acme Labs', websiteUrl: 'https://acme.com'),
      ]);
      const account = Account(
        token: 'test-token',
        user: UserProfile(
          id: 1,
          email: 'founder@acme.com',
          fullName: 'Priya Nair',
        ),
        organization: OrganizationInfo(id: 1, name: 'Acme Labs'),
        role: 'owner',
        subscription: SubscriptionInfo(planCode: 'free', status: 'active'),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            splashDurationProvider.overrideWithValue(Duration.zero),
            sessionProvider.overrideWith(() => _FakeSessionController(account)),
            authRepositoryProvider.overrideWithValue(authRepo),
            workspaceRepositoryProvider.overrideWithValue(workspaceRepo),
            apiKeysProvider.overrideWith(() => _FakeApiKeysController(const [])),
          ],
          child: const ClopsGtmApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Open Settings tab
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();

      // Scroll past the floating dock and open Change password screen
      await tester.scrollUntilVisible(
        find.text('Sign out'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Change password'));
      await tester.pumpAndSettle();

      expect(find.text('Update your password'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Current password'),
        'current-pass-1',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'New password'),
        'updated-pass-123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm new password'),
        'mismatch-pass',
      );
      await tester.ensureVisible(find.text('Update password'));
      await tester.tap(find.text('Update password'));
      await tester.pumpAndSettle();
      expect(find.text('Passwords do not match'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm new password'),
        'updated-pass-123',
      );
      await tester.tap(find.text('Update password'));
      await tester.pumpAndSettle();
      expect(authRepo.lastNewPassword, 'updated-pass-123');
      expect(find.text('Security & support'), findsOneWidget);

      // Open Help center and search guides
      await tester.scrollUntilVisible(
        find.text('Sign out'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Help center'));
      await tester.pumpAndSettle();

      expect(find.text('Learn the workspace'), findsOneWidget);
      expect(find.text('Get your first GTM result'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Search help and docs'),
        'outbound webhooks',
      );
      await tester.pumpAndSettle();
      expect(find.text('Connect outbound webhooks'), findsOneWidget);
      expect(find.text('Get your first GTM result'), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // Open Company workspaces and Add -> Edit -> Delete a company
      await tester.scrollUntilVisible(
        find.text('Account & workspace'),
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Company workspaces'));
      await tester.tap(find.text('Company workspaces'));
      await tester.pumpAndSettle();

      expect(find.text('Acme Labs'), findsOneWidget);

      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Company name'),
        'Delta Co',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Company website'),
        'delta.io',
      );
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      expect(find.text('Delta Co'), findsOneWidget);

      await tester.tap(find.byTooltip('Edit company').first);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Company name'),
        'Delta Labs',
      );
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(find.text('Delta Labs'), findsOneWidget);

      await tester.tap(find.byTooltip('Delete company').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delta Labs'), findsNothing);
    },
  );

  testWidgets('CompanyHeroCard website pill launches external URL independently', (
    tester,
  ) async {
    var switchTapped = false;
    Uri? launchedUri;
    const company = Company(
      id: 1,
      name: 'Acme Labs',
      websiteUrl: 'acme.com',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => CompanyHeroCard(
              company: company,
              canSwitchCompany: true,
              onSwitchTap: () => switchTapped = true,
              onWebsiteTap: () => openExternalWebsite(
                context,
                company.websiteUrl,
                launcher: (uri) async {
                  launchedUri = uri;
                  return true;
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('acme.com'));
    await tester.pumpAndSettle();

    expect(launchedUri, Uri.parse('https://acme.com'));
    expect(switchTapped, false);

    await tester.tap(find.text('Switch'));
    await tester.pumpAndSettle();
    expect(switchTapped, true);
  });

  testWidgets('Settings Sign out asks for confirmation before signing out', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboarding_seen': true});
    await tester.pumpWidget(
      _signedInApp(
        const WorkspaceState(
          companies: [
            Company(id: 1, name: 'Acme Labs', websiteUrl: 'https://acme.com'),
          ],
          selectedCompany: Company(
            id: 1,
            name: 'Acme Labs',
            websiteUrl: 'https://acme.com',
          ),
          research: [],
          workflows: [],
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(Scrollable).first, const Offset(0, -450));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -450));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();

    expect(find.text('Sign out?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Security & support'), findsOneWidget);

    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(find.text('Sign out?'), findsOneWidget);
    await tester.tap(find.text('Sign out').last);
    await tester.pumpAndSettle();

    expect(find.text('Welcome back.'), findsOneWidget);
  });

  testWidgets('Settings Delete account confirms password and signs out', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'onboarding_seen': true});
    final authRepo = _FakeAuthRepository();
    const account = Account(
      token: 'test-token',
      user: UserProfile(
        id: 1,
        email: 'founder@acme.com',
        fullName: 'Priya Nair',
      ),
      organization: OrganizationInfo(id: 1, name: 'Acme Labs'),
      role: 'owner',
      subscription: SubscriptionInfo(planCode: 'free', status: 'active'),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          splashDurationProvider.overrideWithValue(Duration.zero),
          sessionProvider.overrideWith(() => _FakeSessionController(account)),
          authRepositoryProvider.overrideWithValue(authRepo),
          workspaceRepositoryProvider.overrideWithValue(
            _FakeWorkspaceRepository(const [
              Company(
                id: 1,
                name: 'Acme Labs',
                websiteUrl: 'https://acme.com',
              ),
            ]),
          ),
          apiKeysProvider.overrideWith(() => _FakeApiKeysController(const [])),
        ],
        child: const ClopsGtmApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -450));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -450));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Delete account'));
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();

    expect(find.text('This action cannot be undone'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirm your password'),
      'my-secret-pass',
    );
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Delete account'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Delete account'));
    await tester.pumpAndSettle();

    expect(find.text('Permanently delete account?'), findsOneWidget);
    await tester.tap(find.text('Delete permanently'));
    await tester.pumpAndSettle();

    expect(authRepo.lastDeletedPassword, 'my-secret-pass');
    expect(find.text('Welcome back.'), findsOneWidget);
  });

  testWidgets('Overview shows Analytics section below Workflows with Founder and Sales views', (
    tester,
  ) async {
    final now = DateTime.now().toUtc();
    const company = Company(
      id: 1,
      name: 'Acme Labs',
      websiteUrl: 'https://acme.com',
    );
    final workspace = WorkspaceState(
      companies: const [company],
      selectedCompany: company,
      research: [
        ResearchRun(
          id: 1,
          companyId: 1,
          status: 'completed',
          sourceUrl: 'https://acme.com',
          findings: const {'title': 'Acme Report', 'summary': 'Strong traction.'},
          createdAt: now.subtract(const Duration(days: 2)).toIso8601String(),
        ),
      ],
      workflows: const [
        Workflow(
          id: 10,
          companyId: 1,
          name: 'Weekly launch brief',
          description: 'Summarize launches',
          trigger: 'weekly',
          enabled: true,
        ),
      ],
      workflowRuns: [
        WorkflowRun(
          id: 21,
          workflowId: 10,
          status: 'completed',
          createdAt: now.subtract(const Duration(days: 1)).toIso8601String(),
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
      leads: [
        AnalyticsLead(
          id: 1,
          name: 'Alex Morgan',
          emailStatus: 'verified',
          suppressed: false,
          source: 'apollo',
          createdAt: now.subtract(const Duration(days: 1)).toIso8601String(),
        ),
      ],
    );

    await tester.pumpWidget(_signedInApp(workspace));
    await tester.pumpAndSettle();

    Future<void> bringIntoView(Finder target) async {
      await tester.scrollUntilVisible(
        target,
        140,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      final dy = tester.getCenter(target).dy;
      if (dy < 110 || dy > 440) {
        await tester.drag(find.byType(Scrollable).first, Offset(0, 180 - dy));
        await tester.pumpAndSettle();
      }
    }

    await bringIntoView(find.text('Analytics'));

    expect(find.text('Analytics'), findsOneWidget);
    expect(find.text('Founder view'), findsOneWidget);
    expect(find.text('Sales view'), findsOneWidget);
    expect(find.text('GTM readiness'), findsOneWidget);
    // 1 plan*12 + 1 competitor*8 + 1 completed research*12 = 32%
    expect(find.text('32%'), findsOneWidget);
    expect(find.text('Competitor signals'), findsOneWidget);

    await bringIntoView(find.text('7d'));
    await tester.tap(find.text('7d'));
    await tester.pumpAndSettle();
    expect(find.text('LAST 7 DAYS'), findsOneWidget);

    await bringIntoView(find.text('Sales view'));
    await tester.tap(find.text('Sales view'));
    await tester.pumpAndSettle();
    expect(find.text('Sales performance'), findsOneWidget);
    await bringIntoView(find.text('From prospect to sent'));
    expect(find.text('From prospect to sent'), findsOneWidget);
    await bringIntoView(find.text('Alex Morgan'));
    expect(find.text('Alex Morgan'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Founder view'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    final founderDy = tester.getCenter(find.text('Founder view')).dy;
    if (founderDy < 110 || founderDy > 440) {
      await tester.drag(
        find.byType(Scrollable).first,
        Offset(0, 180 - founderDy),
      );
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Founder view'));
    await tester.pumpAndSettle();
    await bringIntoView(find.text('Progress over time'));
    expect(find.text('Progress over time'), findsOneWidget);
    await bringIntoView(find.text('What’s in place'));
    expect(find.text('What’s in place'), findsOneWidget);
    expect(find.text('GTM strategy'), findsOneWidget);
    expect(find.text('Competitive coverage'), findsOneWidget);

    await bringIntoView(find.text('Market evidence'));
    await tester.tap(find.text('Market evidence'));
    await tester.pumpAndSettle();
    expect(find.text('Market intelligence & website scans'), findsOneWidget);
    expect(AppTextStyles.sectionHeading.fontSize, 16);
  });

  testWidgets('ResearchReportScreen renders categorized markdown sections and sources', (
    tester,
  ) async {
    const item = ResearchRun(
      id: 42,
      companyId: 1,
      status: 'completed',
      sourceUrl: 'https://acme.com',
      createdAt: '2026-11-30T09:00:00Z',
      findings: {
        'title': 'Acme Web Research',
        'analysis': '''
## Company and offer
* **Core product:** AI workspace for growth teams.

## Ideal customer profile
- Seed and Series A B2B founders

## Competitors and market signals
| Rival | Focus |
| --- | --- |
| Beta | Outbound |
''',
        'sources': [
          {'title': 'Acme Home', 'url': 'https://acme.com'},
        ],
      },
    );

    await tester.pumpWidget(
      const MaterialApp(home: ResearchReportScreen(item: item)),
    );
    await tester.pumpAndSettle();

    expect(find.text('RESEARCH BRIEF'), findsOneWidget);
    expect(find.text('3 categories · sourced analysis'), findsOneWidget);
    expect(find.textContaining('SECTION'), findsNothing);
    expect(find.text('Company & offer'), findsOneWidget);
    expect(find.text('Ideal customer profile'), findsOneWidget);
    // Raw markdown symbols must not leak in section headings
    expect(find.textContaining('##'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Research sources'),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Research sources'), findsOneWidget);
    expect(find.text('Acme Home'), findsOneWidget);
  });

  testWidgets(
    'ChatMessageBubble renders structured sections, clean markdown, and task details',
    (tester) async {
      const message = ChatMessage(
        id: 99,
        companyId: 1,
        role: 'assistant',
        content: '''
Here is your GTM draft overview.

### Target audience
- **Primary buyer:** Seed SaaS founders
- Secondary: RevOps leads

### Next steps
1. Finalize messaging
''',
        action: {
          'actions': [
            {
              'name': 'create_gtm_plan',
              'result': {
                'action': 'plan_created',
                'plan_id': 3,
                'title': 'Acme Q2 Launch Plan',
                'status': 'draft',
              },
            },
          ],
          'provider_error_fallback': true,
        },
        createdAt: '2026-11-30T10:15:00Z',
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              padding: EdgeInsets.all(16),
              child: ChatMessageBubble(message: message),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('GTM Copilot'), findsOneWidget);
      expect(find.text('Workspace guidance'), findsOneWidget);
      expect(find.text('Here is your GTM draft overview.'), findsOneWidget);
      expect(find.text('Target audience'), findsOneWidget);
      expect(find.text('Next steps'), findsOneWidget);
      expect(find.text('Plan draft saved'), findsOneWidget);
      expect(find.text('Acme Q2 Launch Plan'), findsOneWidget);
      // Raw markdown syntax must not appear in rendered content
      expect(find.textContaining('###'), findsNothing);
      expect(find.textContaining('**'), findsNothing);
    },
  );
}
