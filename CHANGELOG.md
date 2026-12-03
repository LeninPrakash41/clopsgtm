# CHANGELOG

All notable changes to **Clops GTM** are documented here.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

---

## [0.6.0] — 2026-12-03 — Account Deletion, Encrypted Token Storage, Branded Launch Screen & Build Hardening — by @Karthick

**Commit**: *Pending (uncommitted)*. Mobile (`mobile/`) and Backend (`backend/`).

Added Play Store–required in-app and backend account deletion, moved session tokens to encrypted platform storage, added a branded native Android launch screen and runtime app version label, and upgraded Android Gradle Plugin / Kotlin versions.

### 🗑️ Account Deletion & Session Reset (Backend & Mobile)
- **Account Deletion API & Multi-Tenant Safeguards** (`backend/app/accounts.py`) — added `DeleteAccountBody` and `POST /api/auth/delete-account` (verifies password on the request's DB session, blocks superadmin self-deletion, deletes the `Organization` and cascades all workspace records when the user is the sole member, returns `409` if the last owner attempts deletion while other members remain, nulls `ExecutionApproval.created_by`/`approved_by`, and deletes only the user + membership in shared orgs); exempted `/api/auth/delete-account` in `auth_and_tenant_middleware` so `viewer` and organization-less accounts can delete their own accounts.
- **In-App Delete Account Flow** (`mobile/lib/data/repositories/auth_repository.dart`, `mobile/lib/state/session_provider.dart`, `mobile/lib/features/settings/delete_account_screen.dart`, `mobile/lib/features/settings/settings_tab.dart`) — added `AuthRepository.deleteAccount`, `SessionController.deleteAccount`, a **Delete account** row under **Security & support**, and `DeleteAccountScreen` with warning summary, password confirmation, and `Permanently delete account?` dialog returning cleanly to `AuthScreen`.
- **Automatic Session State Reset** (`mobile/lib/state/workspace_provider.dart`) — updated `NavigationTabController` and `SelectedCompanyIdController` to watch `sessionProvider.select((s) => s.value?.user.id)` so bottom navigation resets to **Overview** (`0`) and selected company resets to `null` on sign-out, account deletion, or account switch.

### 🔐 Security, Native Launch Screen & Build Tooling (Mobile)
- **Encrypted Token Storage** (`mobile/lib/core/storage/session_storage.dart`, `mobile/pubspec.yaml`, `mobile/pubspec.lock`) — added `flutter_secure_storage: ^11.2.0` to store `session_token` in platform-encrypted storage with automatic one-time migration from legacy `SharedPreferences` entries while keeping `onboarding_seen` in `SharedPreferences`.
- **Runtime Version Label in Settings** (`mobile/lib/state/settings_provider.dart`, `mobile/lib/features/settings/settings_tab.dart`, `mobile/pubspec.yaml`, `mobile/pubspec.lock`) — added `package_info_plus: ^10.2.2` and `appVersionProvider` to display `Clops GTM Mobile · v<version> (<buildNumber>)` in Settings.
- **Branded Native Android Launch Screen** (`mobile/android/app/src/main/res/drawable/launch_background.xml`, `mobile/android/app/src/main/res/drawable-v21/launch_background.xml`, `mobile/android/app/src/main/res/drawable-{mdpi,hdpi,xhdpi,xxhdpi,xxxhdpi}/launch_logo.png`) — replaced the plain white launch background with a centered `launch_logo` on `#F5F7F8` matching `ClopsSplashScreen`.
- **AGP & Kotlin Upgrade** (`mobile/android/settings.gradle.kts`) — bumped `com.android.application` (`9.1.1` → `9.3.1`) and `org.jetbrains.kotlin.android` (`2.4.0` → `2.4.20`) to clear Flutter Gradle deprecation warnings.

### ✅ Verified
- `flutter analyze` (in `mobile/`): **0 issues found**.
- `flutter test` (in `mobile/`): **40 of 40 passed** (added `SessionStorage` encryption & legacy migration test, `SessionController.deleteAccount` reset test, `AuthRepository.deleteAccount` test, `DeleteAccountScreen` widget flow test, and Settings version label check in `mobile/test/core_test.dart` and `mobile/test/widget_test.dart`).
- `.\gradlew.bat processDebugManifest processReleaseManifest processDebugResources processReleaseResources --quiet` (in `mobile/android/`): **exited 0** with no warnings.
- **Live Backend & PostgreSQL Cascade Check** (`http://localhost:8001` + `postgres:16-alpine`): verified unauthenticated rejection (`401`), wrong password (`400`), sole-owner deletion cascading all workspace child tables (`200`, `0` orphaned rows in Postgres, old token/login `401`), and shared-org safeguards (`409` for sole owner with remaining viewer, `200` for viewer self-deletion, `200` once owner is sole remaining member).

---

## [0.5.0] — 2026-11-30 — Web-Parity Overview Analytics, Categorized Research Reports & Structured GTM Copilot Chat — by @Karthick

**Commit**: *Pending (uncommitted)*. Mobile (`mobile/`), Backend (`backend/`), Web (`app/`), and local environment config (`.env`).

Aligned mobile analytics and research reports 1:1 with the web workspace, upgraded GTM Copilot chat responses with structured section cards and formatted Markdown across mobile, backend, and web, and stabilized the local Docker stack while preserving existing Postgres data.

### 📊 Overview Analytics, Tab Headers & Research Reports (Mobile)
- **Compact Tab Intro Headers & Larger Section Titles** (`mobile/lib/features/shell/widgets/tab_intro_strip.dart`, `mobile/lib/features/shell/workspace_shell.dart`, `mobile/lib/features/settings/settings_tab.dart`, `mobile/lib/core/theme/app_text_styles.dart`) — replaced the oversized `29px` tab-echo page titles (`Overview`, `Market research`, `Workflows`, `Settings`) at the start of all 4 bottom-nav screens with compact `14px` icon + contextual `TabIntroStrip` summaries (`Workspace pulse · Readiness & next moves`, `Market intelligence & website scans`, `Automated playbooks & reviewable outputs`, and `Account & workspace`), and increased `AppTextStyles.sectionHeading` by `2px` (`14px` → `16px`) across all section titles.
- **Web-Parity Overview Analytics (`OverviewAnalyticsSection`)** (`mobile/lib/data/models/analytics_records.dart`, `mobile/lib/features/overview/models/workspace_analytics.dart`, `mobile/lib/features/overview/widgets/overview_analytics_section.dart`, `mobile/lib/features/overview/overview_tab.dart`, `mobile/lib/data/repositories/workspace_repository.dart`, `mobile/lib/state/workspace_provider.dart`) — aligned Overview Analytics 1:1 with Web `AnalyticsView` powered by live company endpoints (`plans`, `competitors`, `signals`, `gtm-artifacts`, `leads`, `executions/approvals`, `research`, `workflows`, and `workflows/{id}/runs`); includes **Founder view** / **Sales view** lens switching, `7d` / `30d` / `90d` period filtering, exact Web **GTM readiness** formula (`min(100, plans*12 + competitors*8 + completedResearch*12)`), Founder KPIs (`GTM readiness`, `Research reports`, `Competitor signals`, `Automation success`), 4-series 8-bucket **Progress over time** chart (`Leads`, `Research`, `Signals`, `Workflows`), 5 **Launch foundations** (`Market evidence`, `GTM strategy`, `Competitive coverage`, `Sales-ready contacts`, `Execution system`), **Sales snapshot**, and full **Sales view** (`Contacts sourced`, `Verified emails`, `Outreach awaiting review`, `Emails sent`, `Contact journey`, `Outreach queue`, and `Recent contacts`).
- **Web-Parity Research Report & Markdown Viewer** (`mobile/lib/features/research/models/report_sections.dart`, `mobile/lib/features/research/research_report_screen.dart`, `mobile/lib/features/shared/widgets/markdown_report_body.dart`, `mobile/lib/features/shared/widgets/report_viewer.dart`, `mobile/lib/data/models/research_run.dart`) — ported Web’s `categorizeReport` + `reportCategory` pipeline (`ReportSectionParser`) to parse Markdown headings (`#` / `**Heading**`) into clean section cards with semantic category titles, icons, and tones (`mint`, `blue`, `violet`, `peach`, `amber`) without `SECTION 01+` count labels; built `MarkdownReportBody` rendering formatted bold/italic/code spans, clickable links (`openExternalWebsite`), bullet/numbered lists, blockquotes, horizontal rules, code blocks, and scrollable tables across Research, Workflow, and Chat views; added `RESEARCH BRIEF` copy-all bar, numbered clickable `Research sources` shelf, and structured PMF assessment layout (`_PmfStructuredReportView`).

### 🤖 Structured GTM Copilot AI Chat (Mobile, Backend & Web)
- **Mobile Chat Layout & Action Outcomes** (`mobile/lib/features/chat/models/chat_response_sections.dart`, `mobile/lib/features/chat/widgets/chat_message_bubble.dart`, `mobile/lib/data/models/chat_message.dart`, `mobile/lib/features/shared/widgets/markdown_report_body.dart`) — added `ChatResponseParser` to split multi-section AI replies into an optional lead summary + semantically styled inner cards (and normalize historical one-line fallback replies), widened assistant cards to `95%` width, rendered formatted Markdown instead of raw plain text, added `ChatActionDetail` (`actionDetails`, `isFallbackResponse`) to display executed plan titles, workflow names, research focus/website, teammate names, and error details, and switched 1-tap copy to `MarkdownReportBody.toPlainText`.
- **Backend Chat Prompt & Fallback Formatting** (`backend/app/main.py`) — formatted `fallback_chat` responses (`workspace_help`, `openai_key_required`, `plan_created`) and OpenAI `provider_error_fallback` notices into structured Markdown sections and bullet lists, and updated `send_chat_message` instructions so OpenAI replies lead cleanly and organize multi-point recommendations and task outcomes in Markdown.
- **Web Chat Drawer Markdown & Action Chips** (`app/page.tsx`, `app/globals.css`) — updated `ChatPanel` to render assistant messages via `ReactMarkdown` + `remarkGfm` with `.chat-markdown` styling, and expanded `actionLabel` to cover `research_completed`, `research_failed`, `agent_completed`, and `openai_key_required`.

### 🛠️ Infrastructure & Environment
- **Local Docker Stack Recovery** (`.env`, `docker-compose.yml`) — restored valid local environment configuration (`POSTGRES_PASSWORD`, `APP_SECRET`, `ENCRYPTION_KEY`) and rebuilt `api` and `web` containers while preserving existing Postgres volume data.

### ✅ Verified
- `flutter analyze --no-pub` (in `mobile/`): **0 issues found**.
- `flutter test --no-pub` (in `mobile/`): **35 of 35 passed** (including `ChatResponseParser & ChatActionDetail` unit tests and `ChatMessageBubble` structured rendering widget test on top of the existing suite).
- `python -m py_compile backend/app/main.py` and `docker compose up -d --build api web`: **compiled and started cleanly** (`next build` + TypeScript check succeeded).

---

## [0.4.0] — 2026-11-28 — Floating Nav Dock, GTM Copilot AI Chat, Settings Management & Website Launcher — by @Karthick

**Commit**: *Pending (uncommitted)*. Mobile only (`mobile/`).

Added today's uncommitted mobile capabilities on top of `[0.3.0]`: a shared profile-and-greeting `WorkspaceAppBar` across all tabs (removing the inline logo header), a floating frosted navigation dock, renaming the `Today` tab to `Overview` across code and UI to match the web workspace, full backend-connected GTM Copilot AI chat launched from the Overview screen, Change Password, searchable Help Center, Add/Edit/Delete Company Workspaces, and clickable external website launching.

### ✨ Navigation & Overview Screen
- **Overview Workspace Analytics (`OverviewAnalyticsSection`)** (`mobile/lib/features/overview/models/workspace_analytics.dart`, `mobile/lib/features/overview/widgets/overview_analytics_section.dart`, `mobile/lib/features/overview/overview_tab.dart`, `mobile/lib/data/repositories/workspace_repository.dart`, `mobile/lib/state/workspace_provider.dart`) — added a mobile-scoped Analytics section below **Workflows** on the Overview screen powered by `WorkspaceRepository.fetchWorkflowRuns` (`GET /api/workflows/{id}/runs`), research runs, workflows, company details, and connected AI key state; includes a `7d` / `30d` / `90d` period switcher, 2×2 KPI pulse grid (`GTM readiness`, `Completed reports`, `Automation success`, `Activity`), interactive 8-bucket stacked **Progress over time** chart (`Research` + `Workflow runs`), **Launch foundations** progress breakdown (`What's in place`), and actionable **Suggested next moves** navigation cards.
- **Curved Gradient Profile App Bar (`WorkspaceAppBar`)** (`mobile/lib/features/shell/widgets/workspace_app_bar.dart`, `mobile/lib/core/theme/app_colors.dart`, `mobile/lib/core/utils/formatters.dart`, `mobile/lib/features/shell/workspace_shell.dart`, `mobile/lib/features/settings/settings_tab.dart`) — replaced the per-tab `BrandMark` header and separate greeting block with a persistent bottom-curved `AppBar` (`24px` bottom radius + `AppColors.heroShadow`) styled with the brand 3-stop slate-to-teal gradient (`heroStart` `#1A2D45` → `heroEnd` `#264661` → `appBarEnd` `#1A5A59`), soft `heroMint` orb accent, and `SystemUiOverlayStyle.light` status bar contrast across all 4 tabs, displaying a ringed tappable `UserAvatar`, uppercase day/date eyebrow (`Formatters.fullDateUppercase()`, e.g. `SATURDAY, 28 NOVEMBER 2026`), white greeting with capitalized name (`Formatters.displayName()`, e.g. `Good afternoon, Karthi`), trailing frosted notification button (`Icons.notifications_none_rounded`), and frosted `+` **Analyze website** action on **Research**.
- **Floating Frosted Navigation Dock** (`mobile/lib/features/shell/workspace_shell.dart`, `mobile/lib/features/shell/widgets/workspace_nav_bar.dart`, `mobile/lib/features/settings/settings_tab.dart`) — replaced the stock `NavigationBar` with `WorkspaceNavBar`, a `66px` translucent capsule dock (`BackdropFilter` blur + dual shadows) with a gliding `AppColors.mintTint` active pill, `AnimatedScale`/`AnimatedDefaultTextStyle` transitions, haptic feedback, and `extendBody: true` scroll-under clearance (`Overview`–`Settings`).
- **Today → Overview Rename** (`mobile/lib/features/overview/overview_tab.dart`, `mobile/lib/features/overview/widgets/*`, `mobile/lib/features/shell/workspace_shell.dart`, `mobile/lib/features/settings/data/help_topics.dart`, `mobile/lib/features/settings/help_center_screen.dart`, `mobile/lib/data/models/chat_message.dart`, `mobile/test/widget_test.dart`) — renamed `features/today/` and `TodayTab` to `features/overview/` and `OverviewTab`, updated bottom navigation, app bar title, `HelpActionTarget.overview` (`Open Overview`), and widget tests to use `Overview`.
- **Clickable Company Website Launcher** (`mobile/pubspec.yaml`, `mobile/pubspec.lock`, `mobile/lib/core/utils/external_links.dart`, `mobile/lib/features/overview/widgets/company_hero_card.dart`, `mobile/lib/features/overview/overview_tab.dart`, `mobile/android/app/src/main/AndroidManifest.xml`, `mobile/android/gradle.properties`) — added `url_launcher: ^6.3.3` and made the frosted website domain bar on `CompanyHeroCard` launch the company site in the external browser via `openExternalWebsite` (`externalApplication` → `platformDefault` fallback) without triggering the workspace `Switch` picker; configured `http`/`https`/`CustomTabsService` `<queries>` on Android and added `kotlin.incremental=false` to resolve Kotlin 2.4.10 incremental `.tab` daemon cache failures on Windows.

### 🤖 GTM Copilot AI Chat
- **Overview-Only Floating AI Chat Launcher** (`mobile/lib/features/shell/workspace_shell.dart`) — added an animated `_CopilotFab` (`"AI Chat"`) visible only on the Overview tab when a company workspace is active.
- **Copilot Chat UI & Backend Sync** (`mobile/lib/features/chat/copilot_chat_screen.dart`, `mobile/lib/features/chat/widgets/chat_message_bubble.dart`, `mobile/lib/features/chat/widgets/chat_welcome_view.dart`, `mobile/lib/data/models/chat_message.dart`, `mobile/lib/data/repositories/chat_repository.dart`, `mobile/lib/state/chat_provider.dart`, `mobile/lib/state/core_providers.dart`, `mobile/lib/core/network/api_client.dart`, `mobile/lib/core/utils/formatters.dart`) — added `ApiClient.delete`, `Formatters.displayTime`, typed `ChatMessage`/`AiStatus`/`ChatSendResult` models, `ChatRepository`, and `chatProvider` wired to `GET/POST/DELETE /api/companies/{id}/chat` and `GET /api/ai/status`; includes starter suggestions, optimistic sends with error rollback, tool-action `StatusBadge`s, automatic `workspaceProvider` refresh, 1-tap response copy, OpenAI configuration banner with Settings shortcut, and clear-history confirmation.

### ⚙️ Settings, Help Center & Company Workspace CRUD
- **Change Password Flow** (`mobile/lib/features/settings/change_password_screen.dart`, `mobile/lib/data/repositories/auth_repository.dart`) — added `AuthRepository.changePassword` (`POST /api/auth/change-password`) and `ChangePasswordScreen` with current/new/confirm password visibility toggles, 10-character live check, and mismatch validation.
- **Searchable Help Center** (`mobile/lib/features/settings/help_center_screen.dart`, `mobile/lib/features/settings/data/help_topics.dart`) — ported all 10 web help & docs guides with live search filtering, expandable numbered steps, and deep-link navigation to `Overview`, `Market research`, `Workflows`, or `Settings`.
- **Add, Edit & Delete Company Workspaces** (`mobile/lib/features/settings/company_workspaces_screen.dart`, `mobile/lib/features/settings/widgets/company_form_dialog.dart`, `mobile/lib/data/repositories/workspace_repository.dart`, `mobile/lib/state/workspace_provider.dart`, `mobile/lib/core/network/api_client.dart`, `mobile/lib/core/utils/formatters.dart`, `mobile/lib/features/overview/overview_tab.dart`, `mobile/lib/features/shell/workspace_shell.dart`) — added `ApiClient.patch`, `Formatters.normalizeWebsiteUrl`, `createCompany`/`updateCompany`/`deleteCompany` (`POST/PATCH/DELETE /api/companies`), `CompanyWorkspacesScreen`, `CompanyFormDialog`, `Manage`/`Add company` actions in Overview's workspace picker, and empty-workspace onboarding button.
- **Settings UI Redesign & Navigation Groups** (`mobile/lib/features/settings/settings_tab.dart`, `mobile/lib/features/settings/widgets/setting_row.dart`, `mobile/lib/features/settings/widgets/openai_key_dialog.dart`, `mobile/lib/features/shared/widgets/app_surface_card.dart`) — added pull-to-refresh (`RefreshIndicator`), plan-badge header row, Account Summary hero card with deduplicated organization/company pills (showing plan, interactive multi-company switcher pills with active highlighting or `+N more`, and omitting the separate org pill when a visible company shares the organization name), non-truncating `SettingRow` layout (`Expanded` left + intrinsic-width trailing value) with `subtitle`/`iconTint`/`trailingIcon` and clipped `AppSurfaceCard` ink ripples, clickable **Website** launcher, **Company workspaces** row, masked OpenAI key hint pill (`••••`) + validated `OpenAiKeyDialog` with key visibility toggle, **Security & support** group (`Change password`, `Help center` with `10 guides` badge), and `Sign out` confirmation dialog (`Sign out?` → `Cancel` / `Sign out`).

### ✅ Verified
- `flutter analyze --no-pub` (in `mobile/`): **0 issues found**.
- `flutter test --no-pub` (in `mobile/`): **29 of 29 passed** (unit & widget tests covering `WorkspaceAnalytics`, `OverviewAnalyticsSection` period filtering & navigation, `Formatters.displayName`, `Formatters.fullDateUppercase`, `WorkspaceAppBar`, `OverviewTab` & `Sign out?` confirmation dialog, `CopilotChatScreen`, `ChatMessage`/`ChatRepository`, `ChangePasswordScreen`, `HelpCenterScreen`, `CompanyWorkspacesScreen` CRUD, `AuthRepository.changePassword`, `WorkspaceRepository` company CRUD, `Formatters.normalizeWebsiteUrl`, and `CompanyHeroCard` external URL launch isolation).

---

## [0.3.0] — 2026-11-27 — Mobile UI/UX Polish, Standardized Motion System & Accessibility-Aware Animations — by @Karthick

**Commit**: *Pending (uncommitted)*. Mobile only (`mobile/`).

Reviewed every screen in the mobile app from a UI/UX perspective and introduced a centralized motion/elevation system, tactile micro-interactions, status badges, skeleton loading, and smoother transitions across all screens while preserving accessibility (`disableAnimations`).

### 🎨 Global Motion, Shadows & Navigation Transitions
- **Centralized Motion System** (`mobile/lib/core/theme/app_motion.dart`) — added `AppMotion` durations (`fast`, `normal`, `medium`, `slow`, `staggerStep`, `maxStagger`), curves (`standard`, `emphasized`, `smooth`), `staggerFor(index)` helper, and `reduceMotion(context)` accessibility check.
- **Custom Page Transitions** (`mobile/lib/core/navigation/app_page_route.dart`) — added `AppPageRoute` combining subtle vertical slide (`0.04`) and fade transitions when opening `ResearchReportScreen` and `WorkflowReportScreen`.
- **Global `Inter` Typography & Asset Cleanup** (`mobile/pubspec.yaml`, `mobile/assets/fonts/`, `mobile/lib/core/theme/app_theme.dart`, `mobile/lib/core/theme/app_text_styles.dart`) — pruned unused variable fonts, italics, optical variants (`24pt`/`28pt`), `OFL.txt`/`README.txt`, and `static/` subfolder down to the 5 required static `Inter_18pt` weights (`400` Regular, `500` Medium, `600` SemiBold, `700` Bold, `800` ExtraBold); registered `Inter` in `pubspec.yaml` and wired `AppTextStyles.fontFamily` globally through `AppTheme.light()`, `appBarTheme`, `inputDecorationTheme`, and every `AppTextStyles` token.
- **Semantic Status & Shadow Tokens** (`mobile/lib/core/theme/app_colors.dart`, `mobile/lib/core/theme/app_text_styles.dart`) — added `warningSurface`, `warningText`, `neutralSurface`, `errorBorder`, `shadow`, `heroShadow`, and `AppTextStyles.badge`.

### ✨ Reusable Animated & Status Widgets (`mobile/lib/features/shared/widgets/`)
- **`PressableScale`** (`pressable_scale.dart`) — smooth `AnimatedScale` press feedback (`0.975`) with optional selection haptics for cards, hero banner, and CTAs, plus `scaleOnly` `Listener` mode for wrapping Material buttons without gesture-arena conflicts.
- **Global App Logo with Asset & Fallback Support** (`mobile/lib/core/config/app_config.dart`, `mobile/lib/features/shared/widgets/brand_mark.dart`, `mobile/pubspec.yaml`, `mobile/assets/images/`) — configured `AppConfig.logoAssetPath` (`assets/images/logo.png`) and updated `BrandMark` to render the image asset when present and automatically fall back to the default dark container badge (`Icons.north_east_rounded`) when missing or on load failure.
- **`FadeSlideIn`** (`fade_slide_in.dart`) — staggered entrance animation (opacity + vertical slide) with safe timer cleanup on dispose and reduce-motion bypass.
- **`FadeThroughSwitcher`** (`fade_through_switcher.dart`) — sequential non-overlapping fade-through transition (`85ms` out before `150ms` in) preventing text ghosting/overlap during tab and auth-mode switches.
- **`AnimatedCounter`** (`animated_counter.dart`) — `TweenAnimationBuilder<int>` count-up animation for KPI metric cards.
- **`StatusBadge`** (`status_badge.dart`) — color-coded status pill (`success`, `warning`, `error`, `info`, `neutral`) with optional glowing status dot.
- **`WorkspaceSkeleton` & Branded Splash** (`loading_view.dart`) — replaced plain loading spinner with a branded `LoadingView(showBrand: true)` on boot and a layout-matched `WorkspaceSkeleton` while fetching workspace data.
- **Elevated Cards, Section Headers, Empty States & Reports** (`app_surface_card.dart`, `section_header.dart`, `empty_state_view.dart`, `report_viewer.dart`, `app_theme.dart`) — layered `PressableScale(scaleOnly: true)` + `InkWell` ripple cleanly on `AppSurfaceCard`, added optional count pill and styled action buttons to `SectionHeader`, upgraded `EmptyStateView`/`EmptyInlineCard` into bordered cards with soft icon containers, polished global `NavigationBarThemeData` and `OutlinedButtonThemeData`, and added `StatusBadge` + 1-tap **Copy section** to `ReportSectionCard`.

### 📱 Screen-by-Screen UX Enhancements
- **Pre-Login Onboarding Flow & Rich Animations** (`features/onboarding/onboarding_screen.dart`, `features/onboarding/widgets/onboarding_illustrations.dart`, `core/storage/session_storage.dart`, `state/session_provider.dart`, `features/auth/session_gate.dart`) — created a 4-slide animated onboarding experience distilled from the web pre-login landing page (`PublicSite`) with reduce-motion-safe layered choreography:
  - Scroll-reactive ambient background orbs, `PageView` scale/opacity parallax (`0.94..1.0` / `0.65..1.0`), `FadeSlideIn` slide headers/footers, animated step counter (`1/4`–`4/4`), and `PressableScale(scaleOnly: true, haptic: true)` primary CTA feedback.
  - Slide 1: *Growth map* staggered wave bar chart (`780ms` per-bar `Interval` + `Curves.easeOutBack`), glowing live dot, staggered mini-chips, and `"5 AI teammates ready"` scale pop (`GrowthMapIllustration`).
  - Slide 2: *Website & market research → Focused GTM launch plan* with staggered card entrance and animated arrow connector badge (`MarketAndPlanIllustration`).
  - Slide 3: *Shared GTM Playbook → Competitor Watch → Repeatable Workflows* with staggered `01`/`02`/`03` workflow step rows and human-approval safety notice (`CompetitorWorkflowIllustration`).
  - Slide 4: *Free Workspace* summary (`FreeWorkspaceIllustration`) with staggered `"Free forever"` pill and checkmark pop-in rows, direct `"Create free workspace"` (opens `AuthScreen` in Register mode via `authInitialCreatingProvider`), and `"Already have an account? Sign in"` / `"Skip"` actions.
  - Persists `onboarding_seen` in `SharedPreferences` (`onboardingSeenProvider`) so first-time users see `ClopsSplashScreen` → `OnboardingScreen` → `AuthScreen`, while returning or signed-in users go straight to `AuthScreen` or `WorkspaceShell`.
- **Splash Screen & Aligned Startup Flow** (`features/splash/splash_screen.dart`, `app.dart`, `features/auth/session_gate.dart`, `state/session_provider.dart`, `core/theme/app_colors.dart`) — implemented light-theme `ClopsSplashScreen` (`AppColors.surface`/`canvas`/`splashBottom` gradient with soft emerald radial glow), concentric orbital rings and glowing lead dot, elevated navy centerpiece tile (`AppColors.heroStart` → `AppColors.heroEnd`) with progressive mint growth-arrow canvas mark (`_ClopsMarkPainter`), `clops` + mint `GTM` badge, `"Your next move starts here."`, `"Encrypted Workspace"` badge, `"RESEARCH • PLAN • GROW"`, reduce-motion support, and `450ms` fade `pushReplacement` into `SessionGate`; pre-warms `sessionProvider` via `ref.listen` in `ClopsGtmApp` during the `2.6s` splash animation (`splashDurationProvider`).
- **SessionGate & AuthScreen Login Redesign** (`features/auth/session_gate.dart`, `auth_screen.dart`, `core/theme/app_theme.dart`) — added `FadeThroughSwitcher` transitions, ambient light gradient & glow orbs (`_AuthBackground`), centered `BrandMark` (`clops GTM`) + centered hero header, elevated white login card, `AppTheme` enabled/focused/error input borders with light hint styling, `AutofillGroup` + native autofill hints, live 10-character password requirement hint and **Confirm password** match validation in Register mode, styled `_ErrorBanner`, `PressableScale` primary CTA with inline spinner, and tap-outside keyboard dismissal.
- **WorkspaceShell** (`features/shell/workspace_shell.dart`) — added `FadeThroughSwitcher` transitions for tabs on opaque canvas, crisp hairline top border on `NavigationBar`, clickable top-right `UserAvatar` shortcut to Settings, `WorkspaceSkeleton` loading state, and per-workflow `runningWorkflowId` tracking.
- **TodayTab** (`features/today/today_tab.dart`, `widgets/`) — enhanced `CompanyHeroCard` with frosted domain container, `Switch` pill badge, and upgraded company switcher bottom sheet; matched `MetricCard` icon tints (`iconColor` + subtitles) with `AnimatedCounter`; upgraded `NextStepCard` with `RECOMMENDED` / `IN PROGRESS` micro-eyebrow and `AnimatedSwitcher`; added count pills to `SectionHeader`s.
- **ResearchTab & WorkflowsTab** (`features/research/`, `features/workflows/`) — added overview hero cards on both tabs (company/domain context + report/active playbook counts + human-review safety strip on Workflows), `SectionHeader` counts, refined `ResearchTile`/`WorkflowTile` icon badges, `Ready`/`Paused` live badges, and `PressableScale` run buttons.
- **SettingsTab** (`features/settings/settings_tab.dart`, `widgets/setting_row.dart`) — aligned top bar with `WorkspaceShell`, grouped `Workspace`/`Plan`/`Website` into a single hairline-divided card (`grouped: true`), added `Account & workspace` header, role badge on profile card, `StatusBadge` (`Active` vs `Not set`) and pill button on OpenAI card, and `PressableScale` sign-out button.

### ✅ Verified
- `flutter pub get`, `flutter analyze --no-pub` (in `mobile/`): **0 issues found**.
- `flutter test --no-pub` (in `mobile/`): **17 of 17 passed** (including `AuthScreen` validation/mode switch/password toggle, `AppTheme` global `Inter` typography check, `ClopsSplashScreen`, 4-slide `OnboardingScreen` Register & Skip flows, `CompanyHeroCard` switcher, `ResearchReportScreen`, `StatusBadge`, `BrandMark` asset + missing-asset fallback, and all 4 tabs).

---

## [0.2.0] — 2026-11-27 — Mobile Riverpod Architecture, Global Design System, Android Build Fix & Test Suite — by @Karthick

**Commit**: *Pending (uncommitted)*. Mobile only (`mobile/`); no backend, web, or database schema changes.

Decomposed the single-file 1,835-line `mobile/lib/main.dart` prototype into a layered **Riverpod** architecture with global theme tokens, typed models, repository isolation, reusable shared widgets, Android build compatibility fixes, and automated unit/widget tests.

### 🏗️ Architecture & Modularization
- **App Entry & Bootstrap Separation** (`mobile/lib/main.dart`, `mobile/lib/app.dart`) — reduced `main.dart` to a minimal `ProviderScope(child: ClopsGtmApp())` entry point and isolated `MaterialApp` configuration inside `app.dart`.
- **Riverpod State Management** (`mobile/pubspec.yaml`, `mobile/lib/state/`) — added `flutter_riverpod: ^3.5.0` and introduced dedicated providers replacing raw `StatefulWidget` + `setState()` boilerplate:
  - `state/core_providers.dart`: DI wiring for `httpClientProvider`, `sessionStorageProvider`, `authTokenProvider`, `apiClientProvider`, `authRepositoryProvider`, `workspaceRepositoryProvider`, and `settingsRepositoryProvider`.
  - `state/session_provider.dart` (`SessionController`): manages startup token restoration, login, organization registration, and sign-out.
  - `state/workspace_provider.dart` (`WorkspaceController`, `NavigationTabController`, `SelectedCompanyIdController`): loads companies, research runs, and workflows once without tab-switch re-fetching; supports multi-company switching and research/workflow actions.
  - `state/settings_provider.dart` (`ApiKeysController`): loads and saves encrypted organization OpenAI API keys.
- **Typed Data Models & Repositories** (`mobile/lib/data/`) — replaced raw `Map<String, dynamic>` handling across UI screens:
  - `data/models/`: `Account` (`UserProfile`, `OrganizationInfo`, `SubscriptionInfo`), `Company`, `ResearchRun`, `Workflow` (`WorkflowRun`, `WorkflowStepOutput`), and `ApiKeyInfo`.
  - `data/repositories/`: `AuthRepository`, `WorkspaceRepository`, and `SettingsRepository`.
- **Network & Storage Core** (`mobile/lib/core/`) — extracted `AppConfig` (`core/config/app_config.dart`), `ApiClient` & `ApiException` (`core/network/`), `SessionStorage` (`core/storage/session_storage.dart`), and `Formatters` (`core/utils/formatters.dart`).
- **Feature Module Decomposition** (`mobile/lib/features/`) — split screens into self-contained feature folders:
  - `features/auth/`: `SessionGate` and `AuthScreen`.
  - `features/shell/`: `WorkspaceShell` bottom-tab navigation and shared refresh scaffold.
  - `features/today/`: `TodayTab`, `CompanyHeroCard`, `MetricCard`, and `NextStepCard`.
  - `features/research/`: `ResearchTab`, `ResearchReportScreen`, and `ResearchTile`.
  - `features/workflows/`: `WorkflowsTab`, `WorkflowReportScreen`, and `WorkflowTile`.
  - `features/settings/`: `SettingsTab`, `SettingRow`, and `OpenAiKeyDialog`.

### 🎨 Global Design System & Reusable Widgets
- **Centralized Theme & Design Tokens** (`mobile/lib/core/theme/`) — eliminated hardcoded hex colors and inline text styles across screens:
  - `app_colors.dart` (`AppColors`): global brand, surface, border, tint, hero-gradient, and semantic error/note colors.
  - `app_spacing.dart` (`AppSpacing`, `AppRadius`): consistent spacing and border-radius tokens.
  - `app_text_styles.dart` (`AppTextStyles`): unified typography hierarchy across auth, dashboard, reports, and settings.
  - `app_theme.dart` (`AppTheme.light()`): global `FilledButtonThemeData`, `OutlinedButtonThemeData`, `InputDecorationTheme`, `AppBarTheme`, `NavigationBarThemeData`, and `SnackBarThemeData`.
- **Shared Reusable Widgets** (`mobile/lib/features/shared/widgets/`) — extracted duplicated UI blocks into common components:
  - `AppSurfaceCard` (replaces 6+ duplicated white bordered card containers across metrics, tiles, reports, and settings rows).
  - `ReportHeader`, `ReportSectionCard`, and `ReportValueView` (shared by both `ResearchReportScreen` and `WorkflowReportScreen`).
  - `UserAvatar`, `BrandMark`, `SectionHeader`, `EmptyStateView`, `EmptyInlineCard`, `ErrorCard`, `LoadingView`, and `showAppSnackBar`.

### ➕ Added
- **Multi-Company Workspace Switcher** (`mobile/lib/features/today/widgets/company_hero_card.dart`, `mobile/lib/features/today/today_tab.dart`) — tapping the hero workspace card opens a bottom sheet to switch companies when an organization has more than one company (previously locked to `companies.first`).
- **Automated HTTP `401` Session Sign-Out** (`mobile/lib/core/network/api_client.dart`) — `ApiClient` triggers `onUnauthorized` when protected endpoints return `401`, clearing stale tokens automatically.
- **Unit & Widget Test Suite** (`mobile/test/core_test.dart`, `mobile/test/widget_test.dart`) — expanded test coverage from 1 smoke test to **10 tests**:
  - `test/core_test.dart`: `Formatters` (`initials`, `extractHost`, `titleCase`, `humanizeKey`), typed model parsing (`Account`, `ResearchRun`, `WorkflowRun`), and `ApiClient` bearer headers + `401` `ApiException` handling via `MockClient`.
  - `test/widget_test.dart`: unauthenticated `AuthScreen` sign-in/register toggle and authenticated `WorkspaceShell` navigation across all 4 tabs (`Today`, `Research`, `Workflows`, `Settings`) using Riverpod overrides.

### 🔄 Changed
- **Flutter Material Package Migration** (`mobile/pubspec.yaml`, `mobile/lib/`, `mobile/test/`) — added `material_ui: ^1.11.1` and migrated imports from deprecated `package:flutter/material.dart` to `package:material_ui/material_ui.dart` for Flutter 3.50 compatibility.
- **Removed Imperative UI Anti-Patterns** — eliminated `GlobalKey<_WorkspacePageState>`, `context.findAncestorStateOfType<_WorkspaceShellState>()`, static mutable `Api.token`, `.replaceFirst('Exception: ', '')` error parsing, and `didUpdateWidget` re-fetching on every tab switch.

### 🐞 Fixed
- **Android Gradle Plugin & Gradle Wrapper Build Failure** (`mobile/android/settings.gradle.kts`, `mobile/android/gradle/wrapper/gradle-wrapper.properties`) — upgraded `com.android.application` from `9.1.0` to `9.1.1` and Gradle wrapper from `9.3.1` to `9.5.0`, resolving `assembleDebug` exit code 1.
- **CamelCase Key Formatting Bug** (`mobile/lib/core/utils/formatters.dart`) — fixed `Formatters.humanizeKey` (formerly `_label`) where `String.replaceAll(..., r'$1 $2')` rendered literal `$1 $2` substrings instead of spaces; replaced with `replaceAllMapped`.
- **TextEditingController Memory Leaks** (`mobile/lib/features/auth/auth_screen.dart`, `mobile/lib/features/settings/widgets/openai_key_dialog.dart`) — added `dispose()` for all 5 form controllers in `AuthScreen` and moved the OpenAI key dialog controller into a dedicated `StatefulWidget` (`OpenAiKeyDialog`) with proper disposal.

### ✅ Verified
- `flutter analyze --no-pub` (in `mobile/`): **0 errors, 0 warnings, 0 infos**.
- `flutter test --no-pub` (in `mobile/`): **10 of 10 passed** (100% pass rate).
- `flutter build apk --debug --no-pub --dart-define=API_BASE_URL=http://192.168.29.236:8001` (in `mobile/`): **Succeeded** (`build\app\outputs\flutter-apk\app-debug.apk`).
