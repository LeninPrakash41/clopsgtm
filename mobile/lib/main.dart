import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const ink = Color(0xFF17243A);
const muted = Color(0xFF758197);
const green = Color(0xFF168A70);
const canvas = Color(0xFFF5F7F8);

void main() => runApp(const ClopsGtmApp());

class ClopsGtmApp extends StatelessWidget {
  const ClopsGtmApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Clops GTM',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: canvas,
      colorScheme: ColorScheme.fromSeed(
        seedColor: green,
        surface: Colors.white,
      ),
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: canvas,
        foregroundColor: ink,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF7F8FA),
        hintStyle: const TextStyle(color: muted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
      ),
    ),
    home: const SessionGate(),
  );
}

class Api {
  static const configuredBase = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );
  static String get base {
    if (configuredBase.isNotEmpty) return configuredBase;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8001';
    }
    return 'http://localhost:8001';
  }
  static String? token;
  static Future<dynamic> request(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$base$path');
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (token != null) headers['Authorization'] = 'Bearer $token';
    late http.Response response;
    try {
      final req = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) req.body = jsonEncode(body);
      response = await http.Response.fromStream(
        await req.send().timeout(const Duration(seconds: 40)),
      );
    } catch (e) {
      throw Exception(
        'Could not reach Clops GTM. Check the API address and try again.',
      );
    }
    dynamic data;
    try {
      data = response.body.isEmpty ? null : jsonDecode(response.body);
    } catch (_) {
      data = response.body;
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final detail = data is Map ? (data['detail'] ?? data['message']) : null;
      throw Exception(
        detail?.toString() ?? 'Request failed (${response.statusCode}).',
      );
    }
    return data;
  }
}

class SessionGate extends StatefulWidget {
  const SessionGate({super.key});
  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  bool loading = true;
  Map<String, dynamic>? account;
  @override
  void initState() {
    super.initState();
    _restore();
  }

  Future<void> _restore() async {
    final prefs = await SharedPreferences.getInstance();
    Api.token = prefs.getString('session_token');
    if (Api.token != null) {
      try {
        account = Map<String, dynamic>.from(await Api.request('/api/auth/me'));
      } catch (_) {
        Api.token = null;
        await prefs.remove('session_token');
      }
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> _signedIn(Map<String, dynamic> result) async {
    Api.token = result['token'] as String?;
    final prefs = await SharedPreferences.getInstance();
    if (Api.token != null) await prefs.setString('session_token', Api.token!);
    setState(() => account = result);
  }

  Future<void> _signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('session_token');
    Api.token = null;
    if (mounted) setState(() => account = null);
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: green)),
      );
    }
    return account == null
        ? AuthScreen(onSignedIn: _signedIn)
        : WorkspaceShell(account: account!, onSignOut: _signOut);
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.onSignedIn});
  final ValueChanged<Map<String, dynamic>> onSignedIn;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final formKey = GlobalKey<FormState>();
  final email = TextEditingController(),
      password = TextEditingController(),
      name = TextEditingController(),
      org = TextEditingController(),
      website = TextEditingController();
  bool creating = false, busy = false, hidePassword = true;
  String? error;
  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await Api.request(
        creating ? '/api/auth/register' : '/api/auth/login',
        method: 'POST',
        body: creating
            ? {
                'full_name': name.text.trim(),
                'organization_name': org.text.trim(),
                'website_url': website.text.trim(),
                'email': email.text.trim(),
                'password': password.text,
              }
            : {'email': email.text.trim(), 'password': password.text},
      );
      widget.onSignedIn(Map<String, dynamic>.from(result));
    } catch (e) {
      setState(() => error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const BrandMark(),
                  const SizedBox(height: 42),
                  Text(
                    creating ? 'Build your GTM plan.' : 'Welcome back.',
                    style: const TextStyle(
                      fontSize: 30,
                      height: 1.15,
                      fontWeight: FontWeight.w800,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    creating
                        ? 'A clear path from market insight to launch.'
                        : 'Your go-to-market workspace is ready.',
                    style: const TextStyle(fontSize: 16, color: muted),
                  ),
                  const SizedBox(height: 28),
                  Form(
                    key: formKey,
                    child: Column(
                      children: [
                        if (creating) ...[
                          TextFormField(
                            controller: name,
                            decoration: const InputDecoration(
                              labelText: 'Your name',
                            ),
                            validator: (v) => (v == null || v.trim().length < 2)
                                ? 'Enter your name'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: org,
                            decoration: const InputDecoration(
                              labelText: 'Organization',
                            ),
                            validator: (v) => (v == null || v.trim().length < 2)
                                ? 'Enter your organization'
                                : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: website,
                            keyboardType: TextInputType.url,
                            decoration: const InputDecoration(
                              labelText: 'Company website',
                              hintText: 'yourcompany.com',
                            ),
                            validator: (v) => (v == null || v.trim().length < 4)
                                ? 'Enter your website'
                                : null,
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextFormField(
                          controller: email,
                          keyboardType: TextInputType.emailAddress,
                          decoration: const InputDecoration(
                            labelText: 'Work email',
                          ),
                          validator: (v) => (v == null || !v.contains('@'))
                              ? 'Enter a valid email'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: password,
                          obscureText: hidePassword,
                          decoration: InputDecoration(
                            labelText: 'Password',
                            suffixIcon: IconButton(
                              onPressed: () =>
                                  setState(() => hidePassword = !hidePassword),
                              icon: Icon(
                                hidePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          validator: (v) =>
                              (v == null || v.length < (creating ? 10 : 1))
                              ? (creating
                                    ? 'Use at least 10 characters'
                                    : 'Enter your password')
                              : null,
                        ),
                        if (error != null) ...[
                          const SizedBox(height: 12),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              error!,
                              style: const TextStyle(color: Color(0xFFB54748)),
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: FilledButton(
                            onPressed: busy ? null : submit,
                            style: FilledButton.styleFrom(
                              backgroundColor: ink,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: busy
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    creating
                                        ? 'Create free workspace'
                                        : 'Sign in',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Center(
                    child: TextButton(
                      onPressed: busy
                          ? null
                          : () => setState(() {
                              creating = !creating;
                              error = null;
                            }),
                      child: Text(
                        creating
                            ? 'Already have an account? Sign in'
                            : 'New to Clops GTM? Create a free account',
                        style: const TextStyle(
                          color: green,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Center(
                    child: Text(
                      'One focused next step at a time.',
                      style: TextStyle(color: muted, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class WorkspaceShell extends StatefulWidget {
  const WorkspaceShell({
    super.key,
    required this.account,
    required this.onSignOut,
  });
  final Map<String, dynamic> account;
  final Future<void> Function() onSignOut;
  @override
  State<WorkspaceShell> createState() => _WorkspaceShellState();
}

class _WorkspaceShellState extends State<WorkspaceShell> {
  int tab = 0;
  final refreshKey = GlobalKey<_WorkspacePageState>();
  @override
  Widget build(BuildContext context) => Scaffold(
    body: WorkspacePage(
      key: refreshKey,
      tab: tab,
      account: widget.account,
      onSignOut: widget.onSignOut,
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: tab,
      onDestinationSelected: (i) => setState(() => tab = i),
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
  );
}

class WorkspacePage extends StatefulWidget {
  const WorkspacePage({
    super.key,
    required this.tab,
    required this.account,
    required this.onSignOut,
  });
  final int tab;
  final Map<String, dynamic> account;
  final Future<void> Function() onSignOut;
  @override
  State<WorkspacePage> createState() => _WorkspacePageState();
}

class _WorkspacePageState extends State<WorkspacePage> {
  bool busy = true;
  String? error;
  List<dynamic> companies = [], research = [], workflows = [];
  Map<String, dynamic>? company;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void didUpdateWidget(covariant WorkspacePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tab != widget.tab) load();
  }

  Future<void> load() async {
    if (!mounted) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final c = await Api.request('/api/companies') as List;
      companies = c;
      if (c.isNotEmpty) {
        company = Map<String, dynamic>.from(c.first as Map);
        final id = company!['id'];
        final results = await Future.wait([
          Api.request('/api/companies/$id/research'),
          Api.request('/api/companies/$id/workflows'),
        ]);
        research = results[0] as List;
        workflows = results[1] as List;
      }
    } catch (e) {
      error = e.toString().replaceFirst('Exception: ', '');
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> startResearch() async {
    if (company == null) return;
    try {
      await Api.request(
        '/api/companies/${company!['id']}/research',
        method: 'POST',
        body: {'website_url': company!['website_url']},
      );
      await load();
      if (mounted) _notice('Research started. Your report will appear here.');
    } catch (e) {
      if (mounted) _notice(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> runWorkflow(Map<String, dynamic> workflow) async {
    try {
      final run = await Api.request(
        '/api/workflows/${workflow['id']}/runs',
        method: 'POST',
        body: {'input_data': {}},
      );
      if (mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => WorkflowReportScreen(
              workflow: workflow,
              run: Map<String, dynamic>.from(run),
            ),
          ),
        );
      }
      await load();
    } catch (e) {
      if (mounted) _notice(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  void _notice(String text) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
  );
  @override
  Widget build(BuildContext context) {
    if (widget.tab == 3) {
      return SettingsScreen(
        account: widget.account,
        company: company,
        onSignOut: widget.onSignOut,
      );
    }
    final title = ['Today', 'Market research', 'Workflows'][widget.tab];
    return SafeArea(
      child: RefreshIndicator(
        color: green,
        onRefresh: load,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 8),
                child: Row(
                  children: [
                    const BrandMark(compact: true),
                    const Spacer(),
                    CircleAvatar(
                      radius: 19,
                      backgroundColor: const Color(0xFFE3F1EC),
                      child: Text(
                        _initials(
                          widget.account['user']?['full_name']?.toString() ??
                              'F',
                        ),
                        style: const TextStyle(
                          color: green,
                          fontWeight: FontWeight.w700,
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
                            _greeting(),
                            style: const TextStyle(color: muted, fontSize: 14),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 29,
                              fontWeight: FontWeight.w800,
                              color: ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.tab == 1)
                      IconButton.filledTonal(
                        onPressed: busy ? null : startResearch,
                        icon: const Icon(Icons.add_rounded, color: green),
                      ),
                  ],
                ),
              ),
            ),
            if (error != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _ErrorCard(message: error!, onRetry: load),
                ),
              ),
            if (busy)
              const SliverFillRemaining(
                child: Center(child: CircularProgressIndicator(color: green)),
              )
            else if (company == null)
              SliverFillRemaining(
                child: _EmptyState(
                  icon: Icons.language,
                  title: 'Start with your website',
                  subtitle: 'Add a company workspace from the web app to get your first GTM insights.',
                ),
              )
            else if (widget.tab == 0)
              _todayContent()
            else if (widget.tab == 1)
              _researchContent()
            else
              _workflowContent(),
            const SliverToBoxAdapter(child: SizedBox(height: 28)),
          ],
        ),
      ),
    );
  }

  Widget _todayContent() => SliverList(
    delegate: SliverChildListDelegate([
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: _welcomeCard(),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 10),
        child: Row(
          children: [
            const Expanded(
              child: Text(
                'Your GTM at a glance',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
            ),
            TextButton(onPressed: load, child: const Text('Refresh')),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(
          children: [
            Expanded(
              child: _metric(
                'Research reports',
                '${research.length}',
                Icons.auto_awesome_rounded,
                const Color(0xFFE7F4EF),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _metric(
                'Ready workflows',
                '${workflows.where((w) => w['enabled'] == true).length}',
                Icons.bolt_rounded,
                const Color(0xFFEAF0FA),
              ),
            ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
        child: const Text(
          'A good next step',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: ink,
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: _nextStepCard(),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
        child: Row(
          children: [
            const Expanded(
              child: Text(
                'Recent research',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
            ),
            TextButton(onPressed: () => _go(1), child: const Text('See all')),
          ],
        ),
      ),
      if (research.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _EmptyInline(
            text: 'Your first market report will show up here.',
          ),
        )
      else
        ...research
            .take(3)
            .map(
              (r) => Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                child: ResearchTile(
                  item: Map<String, dynamic>.from(r),
                  onTap: () => _openResearch(Map<String, dynamic>.from(r)),
                ),
              ),
            ),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 10),
        child: Row(
          children: [
            const Expanded(
              child: Text(
                'Workflows',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
            ),
            TextButton(onPressed: () => _go(2), child: const Text('View all')),
          ],
        ),
      ),
      if (workflows.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: _EmptyInline(
            text:
                'Create a workflow in the web app to automate your GTM tasks.',
          ),
        )
      else
        ...workflows
            .take(2)
            .map(
              (w) => Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                child: WorkflowTile(
                  item: Map<String, dynamic>.from(w),
                  onRun: () => runWorkflow(Map<String, dynamic>.from(w)),
                  onTap: () => _go(2),
                ),
              ),
            ),
    ]),
  );
  Widget _researchContent() => SliverList(
    delegate: SliverChildListDelegate([
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        child: Text(
          'Useful evidence about your market, customers, and competitors. Pull down to refresh.',
          style: TextStyle(color: muted, fontSize: 15, height: 1.45),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: SizedBox(
          height: 50,
          child: FilledButton.icon(
            onPressed: startResearch,
            icon: const Icon(Icons.auto_awesome),
            label: const Text('Analyze my website'),
            style: FilledButton.styleFrom(
              backgroundColor: ink,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 18),
      if (research.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: _EmptyState(
            icon: Icons.insights_outlined,
            title: 'No reports yet',
            subtitle: 'Analyze your website to create a focused market report.',
          ),
        )
      else
        ...research.map(
          (r) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 11),
            child: ResearchTile(
              item: Map<String, dynamic>.from(r),
              onTap: () => _openResearch(Map<String, dynamic>.from(r)),
            ),
          ),
        ),
    ]),
  );
  Widget _workflowContent() => SliverList(
    delegate: SliverChildListDelegate([
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        child: Text(
          'Let your GTM playbooks handle repeatable work. Review outputs before anything goes external.',
          style: TextStyle(color: muted, fontSize: 15, height: 1.45),
        ),
      ),
      if (workflows.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: _EmptyState(
            icon: Icons.account_tree_outlined,
            title: 'No workflows yet',
            subtitle: 'Set up a playbook in your workspace and run it here.',
          ),
        )
      else
        ...workflows.map(
          (w) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 11),
            child: WorkflowTile(
              item: Map<String, dynamic>.from(w),
              onRun: () => runWorkflow(Map<String, dynamic>.from(w)),
              onTap: () => _go(2),
            ),
          ),
        ),
    ]),
  );
  Widget _welcomeCard() => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [Color(0xFF1A2D45), Color(0xFF264661)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .12),
            borderRadius: BorderRadius.circular(30),
          ),
          child: const Text(
            'YOUR FOUNDER WORKSPACE',
            style: TextStyle(
              color: Color(0xFFBDE8D7),
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          company?['name']?.toString() ?? 'Your business',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 23,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'A clearer view of what to do next to find, reach, and win your market.',
          style: TextStyle(
            color: Colors.white.withValues(alpha: .78),
            fontSize: 14,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            const Icon(Icons.language, size: 15, color: Color(0xFFBDE8D7)),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                _host(company?['website_url']?.toString() ?? ''),
                style: TextStyle(
                  color: Colors.white.withValues(alpha: .85),
                  fontSize: 13,
                ),
              ),
            ),
            const Icon(Icons.arrow_outward, size: 16, color: Colors.white70),
          ],
        ),
      ],
    ),
  );
  Widget _metric(String title, String value, IconData icon, Color tint) =>
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: const Color(0xFFEBEEF1)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 19, color: green),
            ),
            const SizedBox(height: 14),
            Text(
              value,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
            const SizedBox(height: 3),
            Text(title, style: const TextStyle(color: muted, fontSize: 12)),
          ],
        ),
      );
  Widget _nextStepCard() => InkWell(
    onTap: startResearch,
    borderRadius: BorderRadius.circular(18),
    child: Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F4EF),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.auto_awesome, color: green),
          ),
          const SizedBox(width: 13),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Understand your market',
                  style: TextStyle(
                    color: ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Start with a research report from your website.',
                  style: TextStyle(color: muted, fontSize: 12, height: 1.3),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: green),
        ],
      ),
    ),
  );
  void _go(int i) {
    final shell = context.findAncestorStateOfType<_WorkspaceShellState>();
    if (mounted && shell != null) shell.setState(() => shell.tab = i);
  }

  Future<void> _openResearch(Map<String, dynamic> item) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ResearchReportScreen(item: item)),
    );
  }
}

class ResearchTile extends StatelessWidget {
  const ResearchTile({super.key, required this.item, required this.onTap});
  final Map<String, dynamic> item;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final findings = item['findings'];
    final title = findings is Map
        ? (findings['title'] ?? findings['focus'] ?? 'Market research report')
        : 'Market research report';
    return CardTile(
      onTap: onTap,
      child: Row(
        children: [
          const Icon(Icons.auto_awesome_outlined, color: green),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${_pretty(item['status'])} · ${_date(item['created_at'])}',
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: muted),
        ],
      ),
    );
  }
}

class WorkflowTile extends StatelessWidget {
  const WorkflowTile({
    super.key,
    required this.item,
    required this.onRun,
    required this.onTap,
  });
  final Map<String, dynamic> item;
  final VoidCallback onRun, onTap;
  @override
  Widget build(BuildContext context) => CardTile(
    onTap: onTap,
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: const Color(0xFFECF0F8),
            borderRadius: BorderRadius.circular(13),
          ),
          child: const Icon(
            Icons.account_tree_outlined,
            color: Color(0xFF526993),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item['name']?.toString() ?? 'GTM workflow',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700, color: ink),
              ),
              const SizedBox(height: 4),
              Text(
                item['description']?.toString() ?? 'A repeatable GTM playbook',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: muted,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        IconButton.filledTonal(
          onPressed: item['enabled'] == true ? onRun : null,
          tooltip: 'Run workflow',
          icon: const Icon(Icons.play_arrow_rounded, color: green),
        ),
      ],
    ),
  );
}

class CardTile extends StatelessWidget {
  const CardTile({super.key, required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(17),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: const Color(0xFFEBEEF1)),
        ),
        child: child,
      ),
    ),
  );
}

class ResearchReportScreen extends StatelessWidget {
  const ResearchReportScreen({super.key, required this.item});
  final Map<String, dynamic> item;
  @override
  Widget build(BuildContext context) {
    final findings = item['findings'];
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Market report',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
        children: [
          Text(
            findings is Map
                ? (findings['title'] ?? findings['focus'] ?? 'Market research')
                      .toString()
                : 'Market research report',
            style: const TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${_pretty(item['status'])} · ${_date(item['created_at'])}',
            style: const TextStyle(color: muted),
          ),
          const SizedBox(height: 20),
          if (findings is Map)
            ...findings.entries
                .where((e) => !['title', 'focus', 'sources'].contains(e.key))
                .map(
                  (e) => _ReportSection(title: _label(e.key), value: e.value),
                )
          else
            _ReportSection(
              title: 'Findings',
              value: findings ?? 'No findings are available yet.',
            ),
          if (findings is Map && findings['sources'] != null)
            _ReportSection(title: 'Sources', value: findings['sources']),
        ],
      ),
    );
  }
}

class WorkflowReportScreen extends StatelessWidget {
  const WorkflowReportScreen({
    super.key,
    required this.workflow,
    required this.run,
  });
  final Map<String, dynamic> workflow, run;
  @override
  Widget build(BuildContext context) {
    final output = run['output_data'];
    final steps = output is Map && output['steps'] is List
        ? output['steps'] as List
        : [];
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Workflow report',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          Text(
            workflow['name']?.toString() ?? 'Workflow run',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            '${_pretty(run['status'])} · ${_date(run['created_at'])}',
            style: const TextStyle(color: muted),
          ),
          if (output is Map && output['note'] != null)
            Container(
              margin: const EdgeInsets.only(top: 16, bottom: 6),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF3F0),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                output['note'].toString(),
                style: const TextStyle(color: Color(0xFF356759), height: 1.4),
              ),
            ),
          const SizedBox(height: 10),
          if (steps.isEmpty)
            _ReportSection(
              title: 'Output',
              value: output ?? 'No workflow output was returned.',
            )
          else
            ...steps.asMap().entries.map((entry) {
              final step = entry.value is Map
                  ? Map<String, dynamic>.from(entry.value as Map)
                  : {'result': entry.value};
              return _ReportSection(
                title:
                    '${(entry.key + 1).toString().padLeft(2, '0')}  ${step['title'] ?? step['action'] ?? 'Workflow result'}',
                value: step['result'] ?? step,
              );
            }),
        ],
      ),
    );
  }
}

class _ReportSection extends StatelessWidget {
  const _ReportSection({required this.title, required this.value});
  final String title;
  final dynamic value;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 12),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFEBEEF1)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: ink,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 11),
        _ReportValue(value: value),
      ],
    ),
  );
}

class _ReportValue extends StatelessWidget {
  const _ReportValue({required this.value});
  final dynamic value;
  @override
  Widget build(BuildContext context) {
    if (value == null) {
      return const Text('No details yet.', style: TextStyle(color: muted));
    }
    if (value is Map) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: value.entries
            .map<Widget>(
              (e) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _label(e.key.toString()),
                      style: const TextStyle(
                        color: muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    _ReportValue(value: e.value),
                  ],
                ),
              ),
            )
            .toList(),
      );
    }
    if (value is List) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: value
            .map<Widget>(
              (v) => Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 7),
                      child: Icon(Icons.circle, size: 6, color: green),
                    ),
                    const SizedBox(width: 9),
                    Expanded(child: _ReportValue(value: v)),
                  ],
                ),
              ),
            )
            .toList(),
      );
    }
    return Text(
      value.toString(),
      style: const TextStyle(
        color: Color(0xFF38475A),
        fontSize: 14,
        height: 1.55,
      ),
    );
  }
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.account,
    required this.company,
    required this.onSignOut,
  });
  final Map<String, dynamic> account;
  final Map<String, dynamic>? company;
  final Future<void> Function() onSignOut;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  List<dynamic> keys = [];
  bool loadingKeys = true;

  @override
  void initState() {
    super.initState();
    _loadKeys();
  }

  Future<void> _loadKeys() async {
    try {
      keys = await Api.request('/api/settings/api-keys') as List;
    } catch (_) {}
    if (mounted) setState(() => loadingKeys = false);
  }

  Future<void> _addOpenAiKey() async {
    final controller = TextEditingController();
    final secret = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Connect OpenAI'),
        content: TextField(
          controller: controller,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'OpenAI API key',
            hintText: 'sk-…',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save key'),
          ),
        ],
      ),
    );
    if (secret == null || secret.isEmpty) return;
    try {
      await Api.request(
        '/api/settings/api-keys',
        method: 'POST',
        body: {'provider': 'openai', 'label': 'OpenAI', 'secret': secret},
      );
      await _loadKeys();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('OpenAI connected securely.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.account['user'] is Map
        ? Map<String, dynamic>.from(widget.account['user'])
        : <String, dynamic>{};
    final org = widget.account['organization'] is Map
        ? Map<String, dynamic>.from(widget.account['organization'])
        : <String, dynamic>{};
    final sub = widget.account['subscription'] is Map
        ? Map<String, dynamic>.from(widget.account['subscription'])
        : <String, dynamic>{};
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 30),
        children: [
          const BrandMark(compact: true),
          const SizedBox(height: 30),
          const Text(
            'Settings',
            style: TextStyle(
              fontSize: 29,
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Your account and workspace details.',
            style: TextStyle(color: muted, fontSize: 15),
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFEBEEF1)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: const Color(0xFFE3F1EC),
                  child: Text(
                    _initials(user['full_name']?.toString() ?? 'F'),
                    style: const TextStyle(
                      color: green,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user['full_name']?.toString() ?? 'Founder',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        user['email']?.toString() ?? '',
                        style: const TextStyle(color: muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _SettingRow(
            icon: Icons.business_outlined,
            label: 'Workspace',
            value:
                org['name']?.toString() ??
                widget.company?['name']?.toString() ??
                'Your organization',
          ),
          _SettingRow(
            icon: Icons.stars_outlined,
            label: 'Plan',
            value: _pretty(sub['plan_code'] ?? 'free'),
          ),
          _SettingRow(
            icon: Icons.language_outlined,
            label: 'Website',
            value: widget.company?['website_url']?.toString() ?? 'Not set',
          ),
          const SizedBox(height: 10),
          const Text(
            'AI & integrations',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFEBEEF1)),
            ),
            child: Row(
              children: [
                const Icon(Icons.auto_awesome, color: green),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'OpenAI',
                        style: TextStyle(
                          color: ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        loadingKeys
                            ? 'Checking connection…'
                            : keys.any((k) => k['provider'] == 'openai')
                            ? 'Connected · key is encrypted'
                            : 'Connect a key for AI research and workflows',
                        style: const TextStyle(
                          color: muted,
                          fontSize: 12,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _addOpenAiKey,
                  child: Text(
                    keys.any((k) => k['provider'] == 'openai')
                        ? 'Update'
                        : 'Connect',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          OutlinedButton.icon(
            onPressed: () async {
              await widget.onSignOut();
            },
            icon: const Icon(Icons.logout),
            label: const Text('Sign out'),
            style: OutlinedButton.styleFrom(
              foregroundColor: ink,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label, value;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: const Color(0xFFEBEEF1)),
    ),
    child: Row(
      children: [
        Icon(icon, color: green, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Text(label, style: const TextStyle(color: muted)),
        ),
        Flexible(
          child: Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: ink, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
  final IconData icon;
  final String title, subtitle;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 50, 24, 30),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 42, color: green),
        const SizedBox(height: 14),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: ink,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(color: muted, height: 1.45),
        ),
      ],
    ),
  );
}

class _EmptyInline extends StatelessWidget {
  const _EmptyInline({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFFEBEEF1)),
      borderRadius: BorderRadius.circular(17),
    ),
    child: Text(text, style: const TextStyle(color: muted, height: 1.4)),
  );
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF0EF),
      borderRadius: BorderRadius.circular(15),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            message,
            style: const TextStyle(color: Color(0xFF9D3F3A)),
          ),
        ),
        TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    ),
  );
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.compact = false});
  final bool compact;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: compact ? 31 : 38,
        height: compact ? 31 : 38,
        decoration: BoxDecoration(
          color: ink,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          Icons.north_east_rounded,
          size: compact ? 18 : 22,
          color: const Color(0xFF8BE0BE),
        ),
      ),
      const SizedBox(width: 10),
      const Text(
        'clops',
        style: TextStyle(
          color: ink,
          fontSize: 19,
          fontWeight: FontWeight.w800,
          letterSpacing: -.6,
        ),
      ),
      const SizedBox(width: 4),
      const Text(
        'GTM',
        style: TextStyle(
          color: green,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: .8,
        ),
      ),
    ],
  );
}

String _initials(String name) {
  final bits = name.trim().split(RegExp(r'\s+'));
  return bits.take(2).map((s) => s.isEmpty ? '' : s[0].toUpperCase()).join();
}

String _greeting() {
  final h = DateTime.now().hour;
  return h < 12
      ? 'Good morning'
      : h < 17
      ? 'Good afternoon'
      : 'Good evening';
}

String _host(String url) {
  try {
    return Uri.parse(url.startsWith('http') ? url : 'https://$url').host
        .replaceFirst('www.', '');
  } catch (_) {
    return url;
  }
}

String _date(dynamic value) {
  if (value == null) return 'Recently';
  try {
    final date = DateTime.parse(value.toString()).toLocal();
    return '${date.day} ${_month(date.month)} ${date.year}';
  } catch (_) {
    return 'Recently';
  }
}

String _month(int n) => const [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
][n - 1];
String _pretty(dynamic value) => (value?.toString() ?? '')
    .replaceAll('_', ' ')
    .split(' ')
    .where((w) => w.isNotEmpty)
    .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
    .join(' ');
String _label(String value) => _pretty(
  value.replaceAll(RegExp(r'([a-z])([A-Z])'), r'$1 $2').replaceAll('_', ' '),
);
