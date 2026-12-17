# Zabbat mobile

The customer and technician app for Zabbat. One Flutter codebase serves both sides: a customer account
lands in the customer shell, a technician account lands in the technician shell, and the role decides
which — at sign-in and on every route.

The same code also builds for the web, which is how the app is shipped today; the Android build comes
from the same source.

Arabic and right to left throughout, with the Tajawal font carried inside the design system.

## Layout

```
mobile/          the app
packages/        the four packages the app is built from, depended on by relative path
```

`mobile/pubspec.yaml` points at `../packages/...`, so the two folders are siblings and stay together.

The split into packages is deliberate. Everything the product is made of that is not a screen —
the design system, the HTTP client, the model, the implementations of that model — is a library with
its own dependencies and no knowledge of the app's routes. A screen can then only use what a package
actually exports, and the layers stay in the direction they were meant to.

```
ui_kit          the design system: palettes, theme, brand marks, shared widgets, the font
core_shared     the HTTP client, the Result and Failure types, the trade names
domain_shared   the entities, the enums, and the repository interfaces
data_shared     the API and in-memory implementations, the session store, the Arabic error text
mobile          the app: routes, screens, state
```

Dependencies run one way: `data_shared` → `domain_shared` → `core_shared`, and the app uses all of
them. `ui_kit` depends on nothing but Flutter.

### ui_kit

The look, in one place, so a screen never hard-codes a colour or a radius. `tokens.dart` holds the two
palettes — `Z` light and `Zd` dark — the radii and the shadow, and `context.z` picks the right one for
the current theme, so a widget asks for `primary` and gets the correct one in either mode. `app_theme.dart`
builds both `ThemeData` objects from the same tokens. `brand.dart` draws the mark and the Arabic name,
`art.dart` the decorative shapes, `widgets.dart` the cards, buttons and rows the screens share.

The dark palette is a warm one built on purpose, not the light one inverted: a near-black background,
surfaces lifted by colour and borders, and the clay lightened so it is not dark on dark.

### core_shared

`ApiClient` is the one Dio client: the timeouts, the bearer-token interceptor and the single retry.
`Result` and `Failure` are how every layer passes an outcome without throwing across a boundary, and
`failure.dart` is the one place a failure is described. `trade_names.dart` translates a trade name.

### domain_shared

The model of the product, with no Flutter widgets and no HTTP. `entities.dart` holds the accounts and
the request — `AppUser`, `ServiceRequest` with its status, its amounts, its visit fee and its rating —
as immutable values that compare by value. `repositories.dart` is the set of interfaces the app is
written against: `AuthRepository`, `RequestRepository`, `ProfileRepository`, `SettingsRepository`,
`TechnicianRepository`.

Writing the app against these interfaces is what makes the two implementations interchangeable, and it
is why a screen never knows whether its data came from the network or from memory.

### data_shared

The implementations of those interfaces. `remote_backend.dart` is the real one: it calls the API, maps
the JSON to the entities, and turns a failed answer into a `Failure` carrying the Arabic message the
backend sent. `mock_backend.dart` is the same interfaces held in memory, with a few demo accounts, so
the app runs with no server behind it. `session_store.dart` keeps the token between runs.
`error_messages.dart` is the Arabic text for the error codes the API returns, and the fallback when a
code is unknown.

### mobile

The app itself.

```
lib/main.dart          restores the session and the theme, then starts the app
lib/app/
  app.dart             MaterialApp, the Arabic locale, the theme wiring
  di.dart              the get_it registrations, the API address, the mock switch
  router.dart          go_router: the public routes, the role redirect, both shells
  theme_controller.dart the light/dark choice, kept between runs
lib/core/
  format.dart          Arabic plurals, dates, relative time, the input validators
  fees.dart            the visit-fee rules as the customer reads them
  status_labels.dart   the Arabic name, colour and icon of each request status
lib/features/
  auth/                sign in, register, the email code, forgot and change password
  onboarding/          the splash and the onboarding screens
  customer_requests/   the customer shell and everything a customer does
  technician_jobs/     the technician shell and everything a technician does
web/                   the web shell: index.html, manifest, icons
android/, ios/         the two host projects
```

`app/router.dart` is the spine: it decides from the signed-in role whether a route belongs to the
customer shell or the technician shell, and it is the only place that knows the route names.

A feature folder holds its screens and the cubit that owns their state. The screens are built from
`ui_kit` widgets and read the repositories through `di.dart`, so a screen asks for data and draws the
result; it does not know where the data came from.

## Where a change goes

- **A new screen** — a file under the feature it belongs to, a route in `app/router.dart`, and the
  entry that leads to it.
- **A new call to the API** — the method on `remote_backend.dart` (and `mock_backend.dart` if the
  offline mode should keep working), its declaration in `repositories.dart`, and the screen or cubit
  that uses it.
- **A new field on a request or an account** — the entity in `domain_shared/entities.dart`, the JSON
  mapping in `remote_backend.dart`, and the screen that shows it.
- **A colour, a radius, a shared widget** — `ui_kit`. A screen should not carry its own.
- **Arabic wording for a status or an error** — `core/status_labels.dart` for a status,
  `data_shared/error_messages.dart` for an error code.
- **A rule about what a request may do** — the backend. The app reflects the status it is given and
  does not decide what is allowed.
