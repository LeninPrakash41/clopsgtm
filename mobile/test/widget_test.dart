import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile/app.dart';
import 'package:mobile/core/theme/app_text_styles.dart';
import 'package:mobile/data/models/account.dart';
import 'package:mobile/data/models/api_key_info.dart';
import 'package:mobile/data/models/company.dart';
import 'package:mobile/data/models/research_run.dart';
import 'package:mobile/data/models/workflow.dart';
import 'package:mobile/features/shared/widgets/brand_mark.dart';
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
    expect(find.text('Market reports'), findsOneWidget);

    // Switch to Workflows tab
    await tester.tap(find.byIcon(Icons.account_tree_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Your playbooks'), findsOneWidget);
    expect(find.text('Message house builder'), findsOneWidget);
    expect(find.text('Manual'), findsOneWidget);
    expect(find.text('Ready'), findsOneWidget);

    // Switch to Settings tab
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Account & workspace'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Active'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Connected · key is encrypted'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Sign out'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Sign out'), findsOneWidget);
  });

  testWidgets('BrandMark falls back to default container when logo missing', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: BrandMark())),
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
}
