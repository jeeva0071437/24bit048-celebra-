# Implementation Plan — RainWater Calculator

> **Status:** Draft — awaiting approval (no app code modified yet)  
> **App Name:** RainWater Calculator (`rainwater_calculator`)  
> **Package / Application ID:** `com.example.rainwater_calculator`  
> **Version:** `1.0.0+1`  
> **Working Folder:** `greatest/Source-Code/` *(until `greatest/` is flattened into the repo root, relative paths below such as `Source-Code/`, `assets/`, `apk/`, and `setup/` live under `greatest/`)*  
> **Baseline:** Existing 4-tab Material 3 Flutter shell (`main.dart`, `app.dart`, `app_theme.dart`, `dashboard_screen.dart`, 3 placeholder screens, 1 smoke test)

---

## 1. Goal (Restated from Codebase & App Brief)

**Problem Statement:** Build an offline-first Flutter mobile and web application (**RainWater Calculator**) that helps households estimate rooftop rainwater collection potential from roof area, rainfall, and roof material, and recommends practical water storage tank capacities and maintenance practices.

**Outcome ("Done" State):** Opening the app reveals a polished Material 3 dashboard showing household harvesting summaries and a quick entry point into the calculator. Users can run validated calculations (metric or imperial), save results locally with `SharedPreferences`, review/search/compare/delete past estimates in History, check off offline harvesting maintenance tasks in Guide, and switch cleanly between light and dark modes — with zero login, zero network dependency, passing `flutter analyze` and `flutter test`, real app screenshots, and release Android build outputs.

> *Note:* Because custom `Statement` / `Outcome` text was not pasted into this session's prompt, the above is grounded in the existing `rainwater_calculator` codebase (`Source-Code/`) and the prompt text visible in the repo's initial brief. Confirm or adjust these before Milestone 1 starts.

---

## 2. Features

### Core Calculation Features
- **Inputs:** Label/title (optional), roof catchment area, rainfall depth (monthly or annual mode), roof material type, household size (optional, for days-of-supply estimate), and daily water demand per person.
- **Units:** Metric (`m²`, `mm`, `L`) and Imperial (`ft²`, `in`, `gal`) with lossless conversion/display helpers.
- **Roof Runoff Coefficients** (standard rainwater harvesting defaults):
  - Metal / Corrugated Sheet: `0.90`
  - Concrete / RCC Slab: `0.80`
  - Clay / Ceramic Tile: `0.75`
  - Asphalt Shingle / Gravel: `0.70`
- **Formula (metric basis):**
  $$\text{Harvestable Liters} = \text{Roof Area (m}^2\text{)} \times \text{Rainfall (mm)} \times \text{Runoff Coefficient}$$
  - Includes optional **First-Flush Loss** deduction (configurable toggle, default `0.0` or `2 mm` per event option clearly labeled).
- **Recommendations:**
  - Suggested **standard storage tank size** (rounded up to realistic market tiers: e.g., `500 L`, `1,000 L`, `2,000 L`, `3,000 L`, `5,000 L`, `7,500 L`, `10,000 L`, `15,000 L`, `20,000 L`, or `1.2×` overflow buffer noted clearly).
  - Estimated **days of household supply** (when household size & daily usage are provided).
  - **Efficiency rating** band (High / Moderate / Low) based on roof material and capture ratio.
  - Plain-English **first-flush diverter** sizing tip (`~1–2 L per m²` of roof area).
- **Validation:** Guard against empty, non-numeric, zero, negative, or unrealistically huge values with clear inline error messages.

### App Experience & Data Features
- **Dashboard (`Home`):** Hero CTA to start a calculation, KPI summary cards (saved count, total/latest estimated liters, largest recommended tank), recent saved calculations preview, and quick link to Guide.
- **History:** Persisted list of saved calculations, search by label, filter chips by roof material, tap to open full breakdown bottom sheet, delete with Undo snackbar, and confirmed "Clear all" action.
- **Guide:** Offline educational cards covering catchment prep, first-flush diverters, filtration, tank hygiene, and mosquito/safety precautions — plus an interactive, persisted seasonal maintenance checklist.
- **Theming:** Material 3 Light, Dark, and System theme modes accessible from an app bar toggle / menu, persisted locally.
- **Offline-first & privacy:** 100% on-device storage; no accounts, analytics, remote APIs, or permissions beyond standard Flutter defaults.

---

## 3. Screens & Bottom Navigation

### Bottom Navigation (`NavigationBar` — matching existing `lib/app.dart`)

| Tab Index | Label | Icon (Outlined / Selected) | Screen File | One-Line Description |
| :---: | :--- | :--- | :--- | :--- |
| 0 | `Home` | `home_outlined` / `home` | `lib/screens/dashboard_screen.dart` | Summary KPIs, hero call-to-action, latest calculation preview, and quick jump to Calculate/Guide. |
| 1 | `Calculate` | `calculate_outlined` / `calculate` | `lib/screens/calculator_screen.dart` | Validated rainwater estimator form with unit switch, roof material selector, live breakdown, tank recommendation, and Save action. |
| 2 | `History` | `history_outlined` / `history` | `lib/screens/history_screen.dart` | Searchable, filterable list of saved calculations with detail sheet, Undo delete, and clear-all confirmation. |
| 3 | `Guide` | `menu_book_outlined` / `menu_book` | `lib/screens/guide_screen.dart` | Offline rainwater harvesting best-practices cards and a persisted maintenance checklist. |

### Modal / Secondary Views (no extra bottom-nav tabs)
- **Calculation Detail Sheet** (`lib/widgets/calculation_detail_sheet.dart`) — Full breakdown of a saved estimate (inputs, formula summary, tank tier, days of supply, delete/duplicate-into-calculator actions).
- **Theme / Settings Sheet** (`lib/widgets/theme_mode_sheet.dart`) — Switch between System, Light, and Dark themes and default unit system (`Metric` / `Imperial`).

---

## 4. Architecture

### Design Principles
- **Keep existing conventions:** Continue using `package:material_ui/material_ui.dart` (already declared as `material_ui: ^1.14.0` in `Source-Code/pubspec.yaml` and used throughout `lib/`).
- **Zero unnecessary dependencies:** Use `shared_preferences` (already in `pubspec.yaml` and `pubspec.lock`) for offline persistence and Flutter's built-in `ChangeNotifier` + `ListenableBuilder` / `InheritedNotifier` for state management.
- **Separation of concerns:** Pure Dart calculation formulas (`core/` / `services/`), immutable data models (`models/`), JSON persistence (`services/`), reactive controllers (`providers/`), reusable components (`widgets/`), and thin screens (`screens/`).

### Data Flow

```mermaid
flowchart LR
    UI["Screens & Widgets (lib/screens, lib/widgets)"] --> CTRL["Controllers (CalculationsController, SettingsController, ChecklistController)"]
    CTRL --> CALC["RainwaterCalculatorService (pure Dart formulas)"]
    CTRL --> REPO["LocalStorageService (SharedPreferences + JSON)"]
    REPO --> DISK["On-device Storage (offline-first)"]
    CTRL --> UI
```

### Data Models (`lib/models/`)
- **`UnitSystem`** (enum): `metric` (`m²`, `mm`, `L`), `imperial` (`ft²`, `in`, `gal`).
- **`RainfallPeriod`** (enum): `monthly`, `annual`.
- **`RoofType`** (enum): `metal` (`0.90`), `concrete` (`0.80`), `tile` (`0.75`), `shingle` (`0.70`) — each carries display name, runoff coefficient, and short note.
- **`HarvestCalculation`** (immutable):
  - `id` (`String`, timestamp-based unique ID)
  - `label` (`String`)
  - `createdAt` (`DateTime`, ISO-8601 serialized)
  - `roofAreaSqMeters` (`double`, canonical metric value)
  - `rainfallMm` (`double`, canonical metric value)
  - `rainfallPeriod` (`RainfallPeriod`)
  - `roofType` (`RoofType`)
  - `applyFirstFlush` (`bool`)
  - `householdSize` (`int?`)
  - `dailyLitersPerPerson` (`double?`)
  - `harvestableLiters` (`double`)
  - `recommendedTankLiters` (`int`)
  - `firstFlushLiters` (`double`)
  - `estimatedSupplyDays` (`double?`)
  - Methods: `toJson()`, `fromJson(Map<String, dynamic>)`, `copyWith(...)`.
- **`GuideTopic`** (immutable): `id`, `title`, `category`, `summary`, `steps` (`List<String>`), `icon`.
- **`ChecklistItem`** (immutable): `id`, `title`, `season`, `description`, `isDone`.

### Local Persistence (`lib/services/local_storage_service.dart`)
- Backed by `SharedPreferences` (offline-first, works identically on Android and Web).
- Versioned keys:
  - `rainwater_calculations_v1` — JSON-encoded array of `HarvestCalculation`.
  - `rainwater_settings_v1` — JSON object `{ themeMode, unitSystem }`.
  - `rainwater_checklist_v1` — JSON list of completed checklist item IDs.
- Resilient loading: gracefully ignores/recovers from missing keys or malformed JSON without crashing (returns empty list/defaults and surfaces non-fatal message if needed).
- All calculations store canonical metric values (`m²`, `mm`, `L`) so switching between Metric and Imperial never causes rounding drift on saved history.

### Theme (`lib/theme/app_theme.dart`)
- Material 3 (`useMaterial3: true`), preserving the existing teal seed color `Color(0xFF177B86)`.
- **Light theme:** `scaffoldBackgroundColor: Color(0xFFF5F9F8)`, flat `Card` elevation `0`, rounded `20px` corners.
- **Dark theme:** `scaffoldBackgroundColor: Color(0xFF101718)`, matching `20px` rounded card geometry.
- Consistent typography hierarchy (`headlineMedium`, `titleMedium`, `bodyMedium`, tabular numerals where supported for metrics), clear contrast ratios, and `48dp+` touch targets.

### Folder-by-Folder `lib/` Structure (aligned with existing `.gitkeep` dirs)

```text
Source-Code/lib/
├── main.dart                                # App entry point (WidgetsFlutterBinding init + runApp)
├── app.dart                                 # RainWaterApp, ThemeMode wiring, 4-tab NavigationBar
├── core/
│   └── app_constants.dart                   # Storage keys, runoff coefficients, tank tiers, defaults
├── models/
│   ├── harvest_calculation.dart             # HarvestCalculation, RoofType, RainfallPeriod, UnitSystem
│   ├── guide_topic.dart                     # GuideTopic & ChecklistItem models
│   └── app_settings.dart                    # Persisted themeMode & default UnitSystem
├── providers/
│   ├── calculations_controller.dart         # ChangeNotifier: CRUD, search, roof-type filter, KPIs
│   ├── settings_controller.dart             # ChangeNotifier: theme mode & unit system preferences
│   └── checklist_controller.dart            # ChangeNotifier: guide checklist completion state
├── routes/
│   └── app_tabs.dart                        # Tab index constants & metadata helper
├── services/
│   ├── rainwater_calculator_service.dart    # Pure Dart formulas, tank sizing, supply-day logic
│   ├── local_storage_service.dart           # SharedPreferences JSON read/write wrapper
│   └── guide_content_service.dart           # Curated offline harvesting guides & checklist seed data
├── theme/
│   └── app_theme.dart                       # Material 3 light & dark ThemeData (seed #177B86)
├── utils/
│   ├── unit_converter.dart                  # m² <-> ft², mm <-> in, L <-> gal conversions
│   ├── formatters.dart                      # Number, volume, date, and duration formatting
│   └── validators.dart                      # Form input validation helpers
├── widgets/
│   ├── hero_banner_card.dart                # Gradient dashboard hero card
│   ├── kpi_stat_card.dart                   # Compact metric tile for Home & Calculator results
│   ├── calculation_result_card.dart         # Live output breakdown & tank recommendation card
│   ├── calculation_list_tile.dart           # History list row + recent preview item
│   ├── calculation_detail_sheet.dart        # Modal bottom sheet for saved entry breakdown
│   ├── theme_mode_sheet.dart                # Settings sheet (theme mode + default unit system)
│   └── empty_state_view.dart                # Reusable empty/filtered-empty state widget
└── screens/
    ├── dashboard_screen.dart                # Home tab
    ├── calculator_screen.dart               # Calculate tab
    ├── history_screen.dart                  # History tab
    └── guide_screen.dart                    # Guide tab
```

---

## 5. Milestones (M1 – M6)

Each milestone is sized to be one working, verifiable, commit-ready increment (`flutter analyze` + `flutter test` + 1 real screenshot). Per `PROMPT.md`, each checkpoint produces 2 commits via the progression workflow (change commit + `docs(changelog): record progression for <hash>`).

| Milestone | Scope / What It Delivers | Key Files | Verification Gate | Screenshot |
| :---: | :--- | :--- | :--- | :--- |
| **M1** | **Models, constants, unit converters & calculation engine:** Implement canonical data models, `RainwaterCalculatorService` (runoff coefficients, optional first-flush, tank tier recommender, days-of-supply), `unit_converter.dart`, `validators.dart`, `formatters.dart`, and `app_tabs.dart`. | `core/`, `models/`, `routes/`, `utils/`, `services/rainwater_calculator_service.dart` | Unit tests for formulas, conversions, tank tiers, validators, JSON round-trip; `flutter analyze` | `01-app-shell.png` *(replace mis-captured baseline screenshot with real Dashboard shell)* |
| **M2** | **Offline persistence, controllers & settings:** Implement `LocalStorageService` (`SharedPreferences`), `CalculationsController`, `SettingsController`, `ThemeModeSheet`, and wire controller injection & theme toggle into `main.dart` / `app.dart`. | `services/local_storage_service.dart`, `providers/calculations_controller.dart`, `providers/settings_controller.dart`, `widgets/theme_mode_sheet.dart`, `app.dart`, `main.dart` | Persistence round-trip + corrupt JSON recovery tests; theme switch widget test; `flutter analyze` | `02-home-settings.png` |
| **M3** | **Interactive Calculator screen:** Build complete form (optional label, roof area, rainfall + monthly/annual toggle, roof material selector, optional first-flush switch, household size & daily usage), live validation, `CalculationResultCard`, tank sizing breakdown, and Save to History with snackbar confirmation. | `screens/calculator_screen.dart`, `widgets/calculation_result_card.dart`, `widgets/kpi_stat_card.dart` | Widget tests: validation errors, valid calculation math, unit switch, save action updates controller; `flutter analyze` | `03-calculator-results.png` |
| **M4** | **History screen, search/filter & Dashboard KPIs:** Build searchable/filterable History list, `CalculationDetailSheet` (with "Load in Calculator" and delete), Undo delete snackbar, confirmed Clear All, and live KPI/recent preview cards on `DashboardScreen`. | `screens/history_screen.dart`, `screens/dashboard_screen.dart`, `widgets/calculation_list_tile.dart`, `widgets/calculation_detail_sheet.dart`, `widgets/empty_state_view.dart`, `widgets/hero_banner_card.dart` | Widget tests: empty state, search, roof filter, detail sheet open, delete + undo, Dashboard reflects saved count; `flutter analyze` | `04-history-detail.png` |
| **M5** | **Water Guide screen & persisted maintenance checklist:** Add curated offline harvesting topics (roof prep, first-flush, filtration, hygiene, storage safety) and interactive seasonal checklist persisted via `ChecklistController`. | `services/guide_content_service.dart`, `providers/checklist_controller.dart`, `screens/guide_screen.dart` | Controller + widget tests: topic cards render, checklist toggles persist across reload, progress count updates; `flutter analyze` | `05-harvesting-guide.png` |
| **M6** | **Polish, accessibility, metadata & release readiness:** Refine narrow/wide responsive layouts, semantic labels, Android `android:label` & Web `manifest.json` display name (`RainWater Calculator`), dark-mode contrast audit, docs (`README.md`), final test/analyze run, and Android APK/AAB release builds. | `android/app/src/main/AndroidManifest.xml`, `web/manifest.json`, `web/index.html`, `README.md`, polish across `lib/` | Full `flutter analyze`, `flutter test`, responsive overflow test, `flutter build apk --release` & `appbundle --release` (if toolchain available) | `06-dark-mode-dashboard.png` |

### Target Commit Progression (aligned with `PROMPT.md`)
- Baseline / Audit + Plan (`2` + `2` commits)
- M1–M6 (`6 × 2 = 12` commits; split any milestone if it grows too large rather than padding)
- Final report / release documentation (`2` commits)
- *Note:* Per `PROMPT.md`, never create empty or no-op commits to chase a number.

---

## 6. Screenshot Plan (`assets/screenshots/`)

| File | Milestone | What Must Be Shown |
| :--- | :---: | :--- |
| `01-app-shell.png` | **M1** *(replaces current file)* | Real Flutter `RainWater` Home dashboard shell running at `localhost:8080` (light mode). |
| `02-home-settings.png` | **M2** | Home screen with theme/unit settings sheet open. |
| `03-calculator-results.png` | **M3** | Calculator tab showing filled inputs and live `CalculationResultCard` with recommended tank tier. |
| `04-history-detail.png` | **M4** | History tab with multiple saved calculations (and/or detail sheet open showing breakdown). |
| `05-harvesting-guide.png` | **M5** | Guide tab showing harvesting cards and partially checked seasonal maintenance checklist. |
| `06-dark-mode-dashboard.png` | **M6** | Dark-mode Home dashboard populated with live KPI cards and recent calculations. |

> [!WARNING]
> **Existing `assets/screenshots/01-app-shell.png` issue:** Inspecting the current file shows it accidentally captured a ChatGPT browser tab instead of the running Flutter app. It must be replaced during M1 with a genuine capture of `flutter run -d chrome --web-port=8080`. If a capture ever fails, record `"screenshot not captured"` — never fabricate or reuse an unrelated image.

**Capture command (Windows, Chrome focused & maximized):**
```powershell
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
$b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
$bmp = New-Object System.Drawing.Bitmap $b.Width, $b.Height
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
$bmp.Save("assets\screenshots\NN-short-name.png")
```

---

## 7. Testing & Verification Strategy

### Automated Gates (run at every milestone from `Source-Code/`)
1. **`flutter analyze`** — must report `0` errors (enforce `flutter_lints ^6.0.0`).
2. **`flutter test`** — all unit and widget tests must pass.

### Test Suite Layout (`Source-Code/test/`)
- `test/unit/unit_converter_test.dart` — metric ↔ imperial round-trip precision (`m²/ft²`, `mm/in`, `L/gal`).
- `test/unit/rainwater_calculator_service_test.dart` — runoff formula accuracy for all 4 roof types, optional first-flush deduction, tank tier rounding, days-of-supply edge cases (`0`, `null`, large inputs).
- `test/unit/validators_test.dart` — empty, non-numeric, negative, zero, and upper-bound checks.
- `test/unit/local_storage_service_test.dart` — `SharedPreferences.setMockInitialValues`, encode/decode round-trips, corrupt JSON resilience, checklist & settings persistence.
- `test/unit/calculations_controller_test.dart` — add, delete, undo restore, clear all, search, roof-type filter, aggregate KPI computation.
- `test/widget/app_shell_test.dart` — 4-tab navigation, theme switching (light/dark/system).
- `test/widget/calculator_screen_test.dart` — inline validation errors, live calculation display, unit toggle, save flow triggers snackbar + controller update.
- `test/widget/history_screen_test.dart` — empty state, list rendering, search/filter, detail sheet, delete + undo, clear-all confirmation.
- `test/widget/guide_screen_test.dart` — guide topics render, checklist toggle updates progress counter.
- `test/widget/responsive_test.dart` — smoke render at compact phone (`360×780`), standard phone (`412×915`), and desktop web (`1280×800`) without overflow exceptions.

### Release & Manual Verification (M6)
- `flutter build apk --release` → copy to `apk/rainwater_calculator-1.0.0.apk` (do **not** commit binary unless explicitly requested).
- `flutter build appbundle --release` → copy to `apk/rainwater_calculator-1.0.0.aab` (do **not** commit binary unless explicitly requested).
- Record exact file sizes and real command outputs.
- Manual check on Chrome (and Android device/emulator if connected via `adb devices`): keyboard dismissal, scrolling, snackbar timing, dark-mode contrast, persistence across reload/restart.

---

## 8. Risks, Repository Blockers & Open Questions

### Known Risks & Blockers (from Prompt 1 Audit)
1. **Toolchain access in sandbox:** `C:\Users\Jeeva\Downloads\flutter\bin` returned `Access is denied`, `python`/`python3` WindowsApps aliases failed to launch, and `JAVA_HOME` / `ANDROID_HOME` / `FLUTTER_ROOT` are unset (though Android Studio JBR `OpenJDK 25.0.3` and Android SDK are installed). Running `flutter analyze`, `flutter test`, and builds will require permission/access to the Flutter SDK and configured SDK env vars.
2. **Nested Git repo & remote mismatch:** `c:\mock-wr` tracks `greatest` as an unregistered gitlink (`160000`) with no `.gitmodules`, has a duplicate typo remote `orgin` set as upstream, and both repos point to the same GitHub remote with divergent histories (`3e9c779` vs `a95a8d8`).
3. **Unresolved merge conflicts in `greatest/setup/`:** `AGENTS.md`, `COMMIT_COMMAND.md`, `setup/README.md`, and `keylogger/README.md` still contain `<<<<<<<` / `=======` / `>>>>>>>` conflict markers and conflicting instructions regarding keylogger log reading.
4. **Ignore rules & untracked logs:** `greatest/.gitignore` only ignores `.DS_Store` (missing `*.log`). Two untracked keylogger session logs exist in `setup/keylogger/Windows/logs/` (and binaries/old `log.txt` files are already tracked).
5. **Icon dependency mismatch:** `Source-Code/pubspec.yaml` declares `flutter_launcher_icons: ^0.14.3` pointing to `../assets/icon.png`, but it is not resolved in `pubspec.lock` and `assets/icon.png` does not exist. Keep default launcher icon unless you add a `1024×1024` icon.
6. **Mis-captured screenshot:** `assets/screenshots/01-app-shell.png` does not show the app and needs replacing.
7. **Release signing:** `android/app/build.gradle.kts` signs release builds with debug keys — fine for prototype/demo APKs, requires a production keystore before store publishing.
8. **Missing keylogger scripts:** `setup/keylogger/Windows/{build.ps1,run.ps1,check.ps1,klog_main.cpp}` and `logs/.gitkeep` referenced in `PROMPT.md` are absent.
9. **State / `material_ui` API compatibility:** `Source-Code` depends on `material_ui: ^1.14.0`; verify widget signatures against the installed Flutter/Dart `^3.14.3` toolchain once `flutter analyze` can run.

### Open Questions to Confirm Before Approval
1. **Plan & features:** Approve the `M1`–`M6` scope, runoff coefficients (`0.90` / `0.80` / `0.75` / `0.70`), and tank tiers (`500 L`–`20,000 L`)?
2. **State management:** OK with zero-extra-package `ChangeNotifier` + `ListenableBuilder`, or do you specifically want `Provider` / `Riverpod` added?
3. **File location & Git cleanup:** Keep `IMPLEMENTATION_PLAN.md` inside `greatest/` (next to `PROMPT.md` and `Source-Code/`), or flatten `greatest/` into `c:\mock-wr` and fix the `orgin` remote typo?
4. **Setup conflicts & `.gitignore`:** Should we resolve the 4 conflicted `setup/` docs (keeping which rule for keylogger logs — recommended: never read/commit log contents) and add `*.log` to `greatest/.gitignore`?
5. **App icon:** Keep the default Flutter icon (and skip/remove `flutter_launcher_icons` config) or provide a `1024×1024` `assets/icon.png`?
6. **Flutter access:** When starting M1, may I run `flutter` / `dart` commands with access to `C:\Users\Jeeva\Downloads\flutter\bin`?
