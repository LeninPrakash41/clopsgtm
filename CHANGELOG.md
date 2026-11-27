# CHANGELOG

All notable changes to **Clops GTM** are documented here.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

---

## [0.3.0] — 2026-11-27 — Mobile UI/UX Polish, Standardized Motion System & Accessibility-Aware Animations — by @Karthick

**Commit**: *Pending (uncommitted)*. Mobile only (`mobile/`).

Reviewed every screen in the mobile app from a UI/UX perspective and introduced a centralized motion/elevation system, tactile micro-interactions, status badges, skeleton loading, and smoother transitions across all screens while preserving accessibility (`disableAnimations`).

### 🎨 Global Motion, Shadows & Navigation Transitions
- **Centralized Motion System** (`mobile/lib/core/theme/app_motion.dart`) — added `AppMotion` durations (`fast`, `normal`, `medium`, `slow`, `staggerStep`, `maxStagger`), curves (`standard`, `emphasized`, `smooth`), `staggerFor(index)` helper, and `reduceMotion(context)` accessibility check.
- **Custom Page Transitions** (`mobile/lib/core/navigation/app_page_route.dart`) — added `AppPageRoute` combining subtle vertical slide (`0.04`) and fade transitions when opening `ResearchReportScreen` and `WorkflowReportScreen`.
- **Semantic Status & Shadow Tokens** (`mobile/lib/core/theme/app_colors.dart`, `mobile/lib/core/theme/app_text_styles.dart`) — added `warningSurface`, `warningText`, `neutralSurface`, `errorBorder`, `shadow`, `heroShadow`, and `AppTextStyles.badge`.

### ✨ Reusable Animated & Status Widgets (`mobile/lib/features/shared/widgets/`)
- **`PressableScale`** (`pressable_scale.dart`) — smooth `AnimatedScale` press feedback (`0.975`) with optional selection haptics for cards, hero banner, and CTAs.
- **`FadeSlideIn`** (`fade_slide_in.dart`) — staggered entrance animation (opacity + vertical slide) with safe timer cleanup on dispose and reduce-motion bypass.
- **`AnimatedCounter`** (`animated_counter.dart`) — `TweenAnimationBuilder<int>` count-up animation for KPI metric cards.
- **`StatusBadge`** (`status_badge.dart`) — color-coded status pill (`success`, `warning`, `error`, `info`, `neutral`) with optional glowing status dot.
- **`WorkspaceSkeleton` & Branded Splash** (`loading_view.dart`) — replaced plain loading spinner with a branded `LoadingView(showBrand: true)` on boot and a layout-matched `WorkspaceSkeleton` while fetching workspace data.
- **Elevated Cards & Report Enhancements** (`app_surface_card.dart`, `report_viewer.dart`) — added subtle elevation shadows to `AppSurfaceCard`, `StatusBadge` to `ReportHeader`, green section accent bars, staggered entrance, and 1-tap **Copy section** button on every `ReportSectionCard`.

### 📱 Screen-by-Screen UX Enhancements
- **SessionGate & AuthScreen** (`features/auth/session_gate.dart`, `auth_screen.dart`) — added smooth `AnimatedSwitcher` gate transitions, staggered form entrance, `AnimatedSize` + `AnimatedSwitcher` when toggling Sign in / Create free workspace, prefix icons on all inputs, styled animated error banner, and inline button spinner transition.
- **WorkspaceShell** (`features/shell/workspace_shell.dart`) — added `AnimatedSwitcher` transitions for tabs and page titles, `WorkspaceSkeleton` loading state, and per-workflow `runningWorkflowId` tracking so only the active workflow shows an inline spinner.
- **TodayTab** (`features/today/today_tab.dart`, `widgets/`) — enhanced `CompanyHeroCard` with soft radial highlight, shadow, live indicator dot, and `Switch` pill badge; made `MetricCard`s tappable with `AnimatedCounter` to jump straight to Research/Workflows; added running feedback to `NextStepCard`.
- **ResearchTab & WorkflowsTab** (`features/research/`, `features/workflows/`) — added icon containers, `StatusBadge` status/trigger/paused pills, domain host subtitles, per-item running indicators, and `AppPageRoute` navigation.
- **SettingsTab** (`features/settings/settings_tab.dart`) — added role badge on profile card, `StatusBadge` (`Active` with live dot vs `Not set`) on OpenAI card, and pressable card feedback.

### ✅ Verified
- `flutter analyze --no-pub` (in `mobile/`): **0 errors, 0 warnings, 0 infos**.
- `flutter test --no-pub` (in `mobile/`): **10 of 10 passed** (including expanded tests for `CompanyHeroCard` switcher, `ResearchReportScreen`, `StatusBadge`, and all 4 tabs).
- `flutter build apk --debug --no-pub --dart-define=API_BASE_URL=http://192.168.29.236:8001` (in `mobile/`): **Succeeded** (`build\app\outputs\flutter-apk\app-debug.apk`).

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
