# Zabbat mobile app: architecture notes

## 1. What it is

The customer and technician client for Zabbat, a home-services app for booking a technician in Egypt.
One Flutter codebase serves both sides. A customer account lands in the customer shell, a technician
account lands in the technician shell, and the account's role decides which, at sign-in and on every
route.

The same code builds for the web, and that build is what runs at `https://zabbat.runasp.net/app/`
today, because there is no Google Play listing yet.

## 2. How it was built, and why

**One codebase, two roles.** A separate technician app would have doubled the work for a product whose
two sides share the request model, the money model and the design language. Role-based routing keeps the
split at the edge: two shells, two tab sets, one domain.

**Flutter, for the web build as much as Android.** The customer web app had to exist anyway, and Flutter
web meant the customer flow did not have to be written twice: one build serves the browser and the
phone, and the web build behaves like the app rather than a separate site.

**A monorepo with four packages.** The layer boundaries are enforced by the package graph rather than by
convention:

| Package | Holds | Depends on |
| --- | --- | --- |
| `core_shared` | `ApiClient` on Dio, `Result`/`Failure`, session storage, trade name translation | - |
| `domain_shared` | entities, enums, repository interfaces, status rules | `core_shared` |
| `data_shared` | `RemoteBackend` (the real API), `MockBackend`, DTO mapping, error messages | `domain_shared` |
| `ui_kit` | theme, palettes, brand mark, cards, headers, timeline, the Tajawal font | - |

The domain layer knows nothing about Dio or HTTP: repositories return `Result<T>`, and an error arrives
as one `Failure` type with an Arabic message.

## 3. Layout

```
lib/
  main.dart                  restore session, load the theme, optional dev auto-login, runApp
  app/
    app.dart                 MaterialApp, localizations, theme
    di.dart                  get_it registrations, API base URL, the mock switch
    router.dart              go_router: public routes, role redirect, both shells
    theme_controller.dart    the light/dark choice, stored in shared_preferences
  core/
    format.dart              greeting, Arabic plurals, validation, relative time
    fees.dart                visit-fee rule maths
    status_labels.dart       Arabic status names
  features/
    auth/                    login, register, email code, forgot password, change password
    onboarding/              splash, three onboarding screens
    customer_requests/       home, create request, my requests, details, profile, addresses,
                             contact numbers, saved technicians, notifications
    technician_jobs/         today, schedule, job details, work summary, ratings
packages/                    the four shared packages
```

Feature-first, then `presentation/` inside each feature. Cubits sit next to the screens that own them.

## 4. State management

`flutter_bloc` with plain `Cubit`s, no code generation. Three of them carry the app: `AuthCubit`
(session, user, status), `RequestsCubit` (the customer request list and filters) and the technician job
cubit. Screens read state through `BlocBuilder`/`context.watch` and call cubit methods. There is no
global mutable singleton outside the DI container.

`get_it` registers the backends and cubits in `app/di.dart`, so the tests swap `MockBackend` in with one
line.

**Session restore.** `AuthCubit.restore()` runs before the first frame in `main.dart`. Without it, any
browser refresh on the web build would bounce a signed-in user back to login, because the router
evaluates its redirect before storage is read.

## 5. How it talks to the API

`RemoteBackend` in `packages/data_shared/lib/src/remote_backend.dart` implements the repository
interfaces on top of `ApiClient` (Dio, one shared client, one retry on a network failure only, never on
a server error).

- The base URL comes from `--dart-define=API_BASE_URL`, default `http://localhost:5080`.
- On the web build the base is empty, so calls are relative `/api/...` and follow whatever host the site
  ends up on.
- The bearer token comes from the session store (`flutter_secure_storage`); a 401 starts a fresh
  session.
- Server messages are mapped to Arabic by error code (`invalid_credentials`, `account_locked`,
  `network_throttled`, `password_change_required`), and a message that arrives in Latin script is
  replaced with a generic Arabic one, so an English string never appears inside the Arabic UI.
- A 502 from register or resend means the mail channel could not send the code, and gets its own Arabic
  message.

The saved addresses and the saved technicians are stored on the server (`api/customers/me/addresses` and
`api/customers/me/saved-technicians`), so they survive a restart and a web refresh.

`MockBackend` implements the same interfaces in memory with demo accounts, and is what the widget tests
run against.

## 6. The two roles

`app/router.dart` builds one router with a `redirect`: the public routes are splash, onboarding, login,
register, forgot password and the email code screen; everything else needs a session, and the shell is
chosen by `user.role`. A deep link into the wrong shell is redirected.

**Customer shell:** four tabs (home, my requests, notifications, account), plus stacked pages for
creating a request, request details, the technician profile, addresses, contact numbers and saved
technicians.

**Technician shell:** five tabs (today, my schedule, my summary, my ratings, my account), plus job
details with the status buttons the job's current status allows: on the way, arrived, start the repair,
enter the amount collected, record a refusal.

The technician's money view is deliberately narrow: he sees the amount he collected on his own job,
never a salary, a commission or a payout. That is a product rule, held in the summary screen rather than
by hiding a field.

**Technician ratings.** The ratings tab and the figure on the home tab read `GET /api/technician/summary`
through `TechnicianRepository.myRatings()`: the average, the number of ratings behind it, and the ten
newest comments with their stars, customer name and request number. The API counts every rated job,
while the request list the app holds is only this technician's loaded jobs, so an average computed in
the app would drift.

## 7. Theming and Arabic/RTL

One theme for the whole app in `ui_kit`: Tajawal, rounded cards and fields, warm palettes. The light
palette (`Z`) is the brand set: clay `#C4552F`, mustard `#E8A33D`, sand `#F6EFE6`, ink. The dark palette
(`Zd`) is warm rather than an inverted light one: near-black background, surfaces lifted by colour and
borders, clay lightened so it does not sit dark on dark. Screens read `context.z`, so nothing knows
which theme is active.

Light is the default whatever the device prefers, and the choice is stored under `zabbat.theme`.

Arabic and RTL come from three things: `Directionality` through `MaterialApp` with `locale: ar`, the
`flutter_localizations` delegates, and fonts shipped inside `ui_kit` (so the same font is used in tests
and on device). `core/format.dart` holds the Arabic grammar a generic `intl` call gets wrong: greetings
by hour, plural counts (one job, two jobs, three to ten jobs, eleven and up), and relative time.

`packages/core_shared/lib/src/trade_names.dart` translates trade names for display. The API keeps trades
in English so the identifiers stay stable; the UI shows كهربا, سباكة, نجارة, تكييف, and falls back to the
English name for a trade the admin added that the app does not know yet.

## 8. Money

The admin sets a visit fee and one of three rules: added on top of the repair price, included in it, or
free. `core/fees.dart` implements that maths. The request carries the fee that was in force when it was
created, so a later settings change does not rewrite history.

The flow: the technician arrives, inspects and agrees the price with the customer in person. There is no
quote step in the app. If they do not agree, he records the refusal and the request closes at the visit
fee. If they agree, he does the work and records the amount collected once; the customer confirms the
same amount and rates immediately, and a different amount turns the request into a price dispute for the
admin to settle.

## 9. Testing

```bash
flutter analyze
flutter test
```

`test/` holds 20 test files plus `test/support/`:

- `app_smoke`, `themes_walk` walk every tab and detail screen in both themes; any overflow or exception
  fails the run.
- `button_wiring`, `money_flow`, `failure_states` drive the real buttons against a recording mock
  backend, asserting the right call with the right argument, plus the empty, failed and retry states.
- `account_flow`, `profile_edit`, `flow`, `logic`, `completed_counts`, `refused_row`, `refused_state`,
  `technician_ratings`, `error_messages`, `no_red_states`, `theme` cover registration, session restore,
  contact numbers, email change, phone and email validation, the fee rules and the colour rule.
- `saved_addresses`, `saved_technicians` cover the saved lists against the recording mock, and
  `schedule` covers the technician's schedule tab.
- `remote_wiring` is the live check against a running backend and is skipped by default through the
  `remote` tag in `dart_test.yaml`.

`test/support/fonts.dart` loads the Tajawal font from `packages/ui_kit`, which keeps the tests on the same
font as the device.
