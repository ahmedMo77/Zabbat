# Zabbat mobile app

The customer and technician app for Zabbat, a home-services app for booking a technician in Egypt. One
Flutter codebase serves both sides: a customer account lands in the customer shell, a technician
account lands in the technician shell, and the role decides which, at sign-in and on every route.

The same code builds for the web. That build carries both flows and runs at
`https://zabbat.runasp.net/app/`, and the Android APK builds from the same source.

A customer keeps saved addresses and a list of the technicians he trusts. Both are stored on the server
through the API, so they are there after a restart or a browser refresh.

Arabic and right to left throughout, with the Tajawal font shipped inside `packages/ui_kit`.

## Layout

```
mobile/            the app
packages/          the four shared packages the app depends on by relative path
```

`mobile/pubspec.yaml` points at `../packages/...`, so the two folders are siblings and are cloned
together. `mobile/pubspec.lock` is committed, so the app resolves to the same versions everywhere; the
packages are libraries and do not carry a lock file.

### mobile/

```
lib/main.dart        restores the session and the theme, optional dev auto-login, runApp
lib/app/
  app.dart           MaterialApp, Arabic locale, theme wiring
  di.dart            get_it registrations, API base URL, the mock switch
  router.dart        go_router: public routes, role redirect, both shells
  theme_controller.dart  the light/dark choice, stored in shared_preferences
lib/core/
  format.dart        greetings, Arabic plurals, validation, relative time
  fees.dart          the visit-fee rules
  status_labels.dart Arabic names for the request statuses
lib/features/
  auth/              login, register, email code, forgot password, change password
  onboarding/        splash and the three onboarding screens
  customer_requests/ customer shell (home, my requests, notifications, account), create a request,
                     request details, technician profile, addresses, contact numbers, saved
                     technicians, edit profile
  technician_jobs/   technician shell (today, schedule, summary, ratings, account), job details
test/                the widget and unit tests, plus test/support for the shared harness and fonts
web/                 the web shell: index.html, manifest, icons
android/             the Android host project and the launcher icons
ios/                 the iOS host project
docs/                architecture notes
```

### packages/

| Package | Holds | Depends on |
| --- | --- | --- |
| `core_shared` | `ApiClient` on Dio, `Result`/`Failure`, session storage, trade name translation | nothing |
| `domain_shared` | entities, enums, repository interfaces, status rules | `core_shared` |
| `data_shared` | `RemoteBackend` (the real API), `MockBackend`, the remote repository, error messages | `domain_shared` |
| `ui_kit` | palettes, theme, brand mark, cards, buttons, fields, the Tajawal fonts | nothing |

The domain layer knows nothing about HTTP: repositories return `Result<T>`, and an error arrives as
one `Failure` with an Arabic message.

## Requirements and versions

- **Flutter 3.x with Dart `^3.14.0`** (the constraint in every pubspec).
- **Android SDK** for an APK build. Nothing is needed for the web build.
- Dependencies of the app: `flutter_bloc ^9.1.2`, `go_router ^18.1.5`, `get_it ^9.3.0`,
  `equatable ^3.0.0`, `dio ^5.11.1`, `intl`, `shared_preferences ^2.5.6`, `material_ui ^1.1.0`,
  `cupertino_icons ^1.0.8`, plus the four local packages.
- `data_shared` adds `flutter_secure_storage ^11.2.0`.
- Dev: `flutter_test`, `flutter_lints ^6.0.0`.

## Configuration

There is no config file and no secret in the tree. Everything that changes between builds is a
compile-time define, passed with `--dart-define`.

| Build flag | Default | What it does |
| --- | --- | --- |
| `API_BASE_URL` | `http://localhost:5080` | Base address of the .NET API (`lib/app/di.dart`). An APK passes the API host; the web build passes an empty value so calls go to `/api/...` on the page's own origin |
| `USE_MOCK` | `false` | Runs against `MockBackend` in memory instead of the API |
| `DEV_LOGIN_EMAIL` | empty | Signs in by itself at startup, skipping the login screen |
| `DEV_LOGIN_PASSWORD` | empty | The password for that sign-in |

Because the defines are compile-time values, a build that talks to a different API address is a new
build.

Local state the app keeps:

| What | Where | Key |
| --- | --- | --- |
| Session token | `flutter_secure_storage` (Keystore/Keychain on mobile, WebCrypto plus localStorage on web) | `zabbat.session.token` |
| Light or dark choice | `shared_preferences` | `zabbat.theme` |

Light is the default whatever the device prefers. The switch sits in the account tab of both roles.

Android signing reads `android/key.properties`:

```
storePassword=...
keyPassword=...
keyAlias=...
storeFile=...
```

Without that file the release build signs with the debug key.

## Build and run

```bash
cd mobile
flutter pub get
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:5080
```

Web bundle, the one that is served at `/app/`:

```bash
flutter build web --release --base-href /app/ --dart-define=API_BASE_URL=
```

The output lands in `mobile/build/web`. Copy its contents into the `app/` folder the backend serves.
`--base-href /app/` keeps the asset paths there, and an empty `API_BASE_URL` makes the app call
`/api/...` on the host that served it, so a hostname change needs no rebuild.

Android:

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://your-host
```

## Tests

```bash
flutter analyze      # the analyzer, with build/, android/, ios/ and web/ excluded
flutter test         # the whole suite, no network needed
```

`test/` holds 20 test files plus `test/support/` (`harness.dart`, the mock backend harness, and
`fonts.dart`, which loads Tajawal for the widget tests). They cover:

- `app_smoke`, `themes_walk`: walk every tab and detail screen in both themes.
- `button_wiring`, `money_flow`, `failure_states`: drive the real buttons against a recording mock and
  assert the right call with the right argument, plus the empty, failed and retry states.
- `account_flow`, `profile_edit`, `flow`, `logic`, `completed_counts`, `refused_row`, `refused_state`,
  `technician_ratings`, `error_messages`, `no_red_states`, `theme`: registration, session restore,
  contact numbers, email change, phone and email validation, the fee rules, and the colour rule that
  keeps red for real failures and destructive actions.
- `saved_addresses`, `saved_technicians`: the saved lists against the recording mock, from adding and
  removing to what the screen shows.
- `schedule`: the technician's schedule tab.
- `remote_wiring` talks to a real backend on `http://localhost:5080` and carries the `remote` tag, so
  the default run skips it:

```bash
flutter test test/remote_wiring_test.dart --tags remote
```
