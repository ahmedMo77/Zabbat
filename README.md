# Zabbat

Zabbat (ظبّط) is a home-services app for booking a technician in Egypt. A customer requests a visit for
a trade (electricity, plumbing, carpentry or air conditioning), the admin assigns a technician, and the
technician goes to the address, inspects the problem and agrees a price with the customer face to face.

It serves three kinds of account: customers who need something fixed, technicians who do the work, and
the small team that runs the operation from a dashboard. The problem it solves is the one everybody in
that market knows: finding a technician you can trust, agreeing a price before the work, and not being
overcharged after it. Zabbat makes the request, the assignment, the amount and the rating visible to all
three sides.

A customer can keep a list of saved addresses and the technicians he trusts, stored on the server, so
the next request takes a few taps.

The launch area is New Damietta, New Mansoura and Gamasa; Mansoura city and the districts around it come
after.

Trades are data, not code. The admin adds, edits and suspends them from the dashboard, so a new trade
needs no build.

All money is cash on site: the platform records what was collected and never moves money.

The product is Arabic and right to left throughout, in the app and in the dashboard.

## Repository layout

| Folder | What it is | Its own document |
| --- | --- | --- |
| `zabbat-backend/` | ASP.NET Core API, database, accounts, email codes, the end-to-end suites, and the static host for both web builds | `zabbat-backend/README.md` |
| `zabbat-mobile/` | Flutter app for customers and technicians, plus the four shared packages it depends on | `zabbat-mobile/README.md` |
| `zabbat-admin/` | React dashboard for the team | `zabbat-admin/README.md` |

Each folder is self-contained and can be pushed as its own repository. Inside `zabbat-mobile/`,
`mobile/` and `packages/` are siblings: `mobile/pubspec.yaml` depends on the shared packages by
relative path.

## The three parts

| Part | Stack | What it does | Served at |
| --- | --- | --- | --- |
| Backend API | ASP.NET Core (.NET 8), Clean Architecture, EF Core, PostgreSQL in production and SQLite locally | Every rule, the database, authentication, email codes | `/api/` |
| Mobile app | Flutter, one codebase, two roles | Customer flow and technician flow, chosen after login | `/app/` as a web build |
| Admin web | React 19 + Vite + TypeScript, plain CSS | Assignment, disputes, technicians, customers, trades, visit fee, ratings, dashboard | `/admin/` |

## How the three fit

- **One site.** The backend serves the API under `/api/` and both web bundles as static files: the
  customer and technician app under `/app/`, the admin under `/admin/`.
- **One database.** PostgreSQL in production, SQLite for local development. The provider is two settings
  lines, with no detection from the connection string. The app creates and migrates the schema on start
  and seeds roles, trades, settings and the admin account on the first run.
- **One login.** A JWT bearer token with a role of Customer, Technician or Admin. The same token works
  on the API, the Flutter app and the admin.
- **No rebuild for a hostname change.** The web build calls `/api/...` on the origin that served it (an
  empty `API_BASE_URL`), and the admin calls relative paths. Both follow whatever host they are loaded
  from.

## The order flow

The price is agreed verbally, on site, after the inspection. Nothing about the price goes through the
app before the work: there is no quote step and no screen where the customer approves a price.

| # | Step | Who | In the app | Status after |
| --- | --- | --- | --- | --- |
| 1 | Create the request: trade, address, problem description, contact number. The visit fee and how it applies are shown before submitting | Customer | `POST /api/requests` | `Pending` |
| 2 | Assign a technician registered in that trade | Admin | `POST /api/admin/requests/{id}/assign` | `Assigned` |
| 3 | On the way, then arrived | Technician | Two buttons | `OnTheWay`, then `Arrived` |
| 4 | Inspect and agree the price face to face | Both, in person | Nothing | `Arrived` |
| 5a | No agreement: mark it, the visit fee is recorded, the request closes for good | Technician | `POST /api/technician/jobs/{id}/refuse` | `Refused` (terminal) |
| 5b | Agreement: do the work. "Start the repair" is optional | Technician | `POST /api/technician/jobs/{id}/start` | `InProgress` |
| 6 | Record the amount collected, once | Technician | `POST /api/technician/jobs/{id}/complete` | `AwaitingCustomerConfirmation` |
| 7 | Confirm that amount, once | Customer | `POST /api/requests/{id}/confirm` | `Closed` if the same amount, `PriceDisputed` if different |
| 8 | Rate the technician, immediately, once | Customer | `POST /api/requests/{id}/approve` | Status unchanged |
| 9 | Settle a price dispute | Admin | `POST /api/admin/requests/{id}/resolve-dispute` | `ResolvedByAdmin` |

What the flow guarantees:

- The technician cannot record an amount before he has marked the arrival.
- The amount is entered once and confirmed once. A second entry or a second confirmation is refused
  (409), and nothing can change the amount after the request closes.
- Both endings of step 7 close the request and open the rating immediately: a confirmed amount and a
  disputed amount are both finished from the customer's side.
- A refusal at step 5a ends the request. Nothing else can happen to it, and the visit fee is the whole
  bill.
- The admin only steps in on a dispute, and only from the dashboard. The customer and the technician
  never settle an amount between themselves in the app.

`QuotePending`, `QuoteAccepted` and `QuoteRefused` also exist as status values, for requests created
before the quote step was removed. Nothing sets them, and no step requires them. A startup sweep moves
any row still sitting in one of them to the status that means the same thing today.

## The money model

- **Cash on site.** The app records what was collected; it never moves money. No card, wallet or online
  collection is involved, and no commission is deducted from any amount.
- **The visit fee** is set by the admin (100 EGP initially) with a mode: added to the repair price,
  included in it, or free. Each request takes a snapshot of the fee when it is created, so changing the
  fee later never moves an existing request, and a refusal never re-reads it from settings.
- **On a refusal** the customer pays the visit fee and nothing else. The technician can record what he
  actually collected; when he leaves it out, the admin sees that the fee was assumed, not confirmed.
- **The amount the technician records** is the total he took from the customer, visit fee included. The
  repair part is derived from the fee mode.
- **Why the amount step exists:** the technician enters what he took, and the customer sees the same
  number and confirms or objects. One entry, one confirmation, no editing afterwards, so the technician
  cannot under-report a job.
- **Admin totals** separate money from finished repairs (`revenue`), visit fees collected on refusals
  (`refusedVisitFees`), and the sum of the two (`totalCollected`), for today and for a chosen range.

## Ratings

- The customer rates the technician immediately after the money step, on both endings: a confirmed
  amount and a disputed one.
- Stars and a note, once per request. The rating does not change the request status, and a second rating
  answers 409.
- An admin settlement keeps the rating the customer already left.
- The technician sees his average and latest ratings in "my work summary"; the admin sees ratings per
  technician and the top technicians per trade.

## Accounts

| Role | How the account exists | Sign-in |
| --- | --- | --- |
| Customer | Signs up in the app with email and password, then confirms a code sent by email. The account stays inactive until the code is confirmed | Email and password |
| Technician | Created by the admin: name, phone, email, national ID, trades. The system generates the password and shows it once, and the admin sends it to the technician on WhatsApp. No self sign-up, and a suspended technician cannot sign in | Email and generated password |
| Admin | Seeded once on the first run from environment variables, stored with bcrypt, changed at first login | Email and password |

A customer adds one or more contact numbers in the profile, one of them the default, and picks the
number the technician should call when creating a request.

## What each part needs

| Part | Needs | Detail |
| --- | --- | --- |
| Backend | .NET SDK 8 or newer; the ASP.NET Core 8 runtime on the host; PostgreSQL for production (SQLite locally); environment variables for the JWT key, connection string, database provider, the first-run admin and one code-delivery channel. The end-to-end suites also need Python 3.9 or newer (standard library only) and bash | `zabbat-backend/README.md` |
| Mobile | Flutter 3 with Dart 3; the Android SDK for an APK | `zabbat-mobile/README.md` |
| Admin | Node 22 and npm 10 | `zabbat-admin/README.md` |

No repository carries a secret: no password, connection string, JWT key or API key. Every real value
comes from environment variables.

## Where it runs

Zabbat is live at `https://zabbat.runasp.net`: the API under `/api/`, the customer and technician app at
`/app/`, the admin at `/admin/`, and the site root redirects to the app.

The app ships as that web build, which carries both the customer and the technician flow. The same
Flutter code also builds an Android APK.

## Deploy shape and build commands

One site that runs ASP.NET and one database. On MonsterASP today: the publish output goes to the site
root, and the two web bundles go under the folder the site serves as its static root.

| Part | Command | Output | Lands in |
| --- | --- | --- | --- |
| Backend | `dotnet publish src/Zabbat.Presentation/Zabbat.Presentation.csproj -c Release -o publish /p:UseAppHost=false` | `publish/`, with `web.config` at its root | the site root |
| Mobile, web build | `flutter build web --release --base-href /app/ --dart-define=API_BASE_URL=` | `zabbat-mobile/mobile/build/web/` | the `app/` folder under the static root |
| Mobile, Android | `flutter build apk --release --dart-define=API_BASE_URL=https://<host>` | `zabbat-mobile/mobile/build/app/outputs/flutter-apk/app-release.apk` | the phone |
| Admin | `npm ci && npm run build` | `zabbat-admin/dist/` | the `admin/` folder under the static root |

- `--base-href /app/` keeps the web assets under `/app/`. An empty `API_BASE_URL` makes the app call
  `/api/...` on its own origin, and an APK passes the API host instead.
- The admin builds with `base: '/admin/'` and uses hash routing (`/admin/#/requests`), so a refresh or a
  deep link needs no server rewrite.
- The backend deletes `.pdb` files from the publish before zipping, and the zip has the publish contents
  at its root, not inside a `publish` folder.
- The database needs an empty database on the server and nothing else: the app migrates on start and
  seeds the first run. Migrations are only generated by hand when the tables change after real data
  exists.

## Tests

| Part | Command | What runs |
| --- | --- | --- |
| Backend | `cd zabbat-backend/tests/e2e && ./run_all.sh` | Sixteen Python end-to-end suites, 495 checks, each against its own server and scratch SQLite database |
| Mobile | `flutter test` | The widget and unit suite; `flutter analyze` for the analyzer |
| Admin | `node e2e/admin_data.test.mjs` and `node e2e/admin_auth.test.mjs` | Two Node scripts against a running backend, with credentials from the environment |

Each project's README has the detail, including what the suites cover.
