# Zabbat backend

The API for Zabbat, a home-services app for booking a technician in Egypt. It holds every rule, the
database, the accounts and the email codes, and it also serves the two web clients as static files:
the Flutter app (customer and technician) under `/app/` and the React admin under `/admin/`.

Built with ASP.NET Core on .NET 8 in Clean Architecture, with no CQRS and no MediatR. EF Core with
PostgreSQL in production and SQLite for local work, ASP.NET Core Identity for accounts, JWT bearer
tokens for the API.

All money is cash on site. The backend records what was collected; it never moves money.

## Layout

```
Zabbat.sln
src/
  Zabbat.Domain/          entities, enums, role names. Depends on nothing
  Zabbat.Application/     the rules: services, interfaces, DTOs, options
  Zabbat.Infrastructure/  EF Core, configurations, repositories, Identity, JWT, OTP senders
  Zabbat.Presentation/    controllers, middleware, Program.cs, wwwroot
tests/e2e/                the end-to-end suites: Python 3 scripts against a real server
scripts/                  SQL that removes test data before a release
```

### Zabbat.Domain

```
Entities/       ServiceRequest, Rating, Trade, TradeVisitFee, CustomerProfile, CustomerPhone,
                CustomerAddress, CustomerSavedTechnician, TechnicianProfile, TechnicianTrade, OtpCode,
                AppSetting, RequestPhoto, RequestStatusHistory, RequestNumberCounter
Enums/          RequestStatus, VisitFeeMode, VisitFeeBasis, OtpPurpose, Labels
Constants/      AppRoles (Customer, Technician, Admin)
```

### Zabbat.Application

```
Abstractions/
  Persistence/  IUnitOfWork
  Security/     ICurrentUser, ILoginThrottle, IOtpThrottle
Common/Models/  PageDto (the paged envelope)
Configuration/  JwtOptions, OtpOptions, OtpDeliveryOptions, AppOptions
Exceptions/     AppException and its subclasses (validation, not found, forbidden, conflict, unauthorized)
Support/        Money, PhoneNumber, PasswordGenerator
Features/
  Auth/         register, confirm, resend, login, password reset, change password, current user
  Customers/    profile, contact numbers, saved addresses, saved technicians, email change,
                admin-side customer management
  Requests/     creation, queries, assignment, the technician job steps, customer confirmation,
                dispute resolution, cancellation, status history, access guard
  Technicians/  admin-side technician accounts, the technician's own summary and ratings
  Trades/       the trade list, admin add and edit
  Settings/     the visit fee, its mode, the note shown to the customer
  Dashboard/    today and range figures, daily series, top technicians
DependencyInjection.cs   AddApplication()
```

Each feature keeps its DTOs, its interfaces (`Interfaces/`) and its services (`Services/`) together,
and no service exists without an interface.

### Zabbat.Infrastructure

```
Persistence/
  AppDbContext.cs        DbSets only
  Configurations/        one IEntityTypeConfiguration per entity, including the saved addresses and
                         the saved technicians
  DbInitializer.cs       creates the schema, runs the legacy sweep, seeds roles, admin, trades, settings
  LegacyStatusNormalizer.cs  moves rows left in the removed quote statuses
  AppDbContextFactory.cs design-time factory for the EF tools
  UnitOfWork.cs
Migrations/              eight migrations, InitialCreate first
Identity/                AppUser, IdentityService, JwtTokenService, BcryptPasswordHasher
Repositories/            one repository per interface, including CustomerAddressRepository and
                         CustomerSavedTechnicianRepository
Services/                the OTP senders: Console, Email (Resend), Smtp, and the router between them
DependencyInjection.cs   AddInfrastructure()
```

### Zabbat.Presentation

```
Controllers/   18 controllers (see the API surface below)
Auth/          CurrentUser
Middleware/    ExceptionHandlingMiddleware, PasswordChangeRequiredMiddleware
Program.cs     configuration, auth, CORS, rate limiting, static files, SPA fallback, seeding
wwwroot/       index.html (redirects the site root to /app/)
```

### tests/e2e

```
run_all.sh          builds the solution once, then runs every suite and prints one line each
adminlogin.py       the shared helper: the throwaway admin, HTTP calls, assertions
<suite>.py          one suite per area (see Tests below)
README.md           what each suite needs and what it covers
```

Dependencies flow one way: Presentation -> Infrastructure -> Application -> Domain.

## Requirements and versions

- **.NET SDK 8.0 or newer.** Every project targets `net8.0`. There is no `global.json`, so SDK 8, 9 or
  10 all build it and the `net8.0` targeting pack is restored on the first build.
- **ASP.NET Core 8 runtime on the host.** The publish is framework-dependent, so a server with only the
  .NET 9 or 10 runtime will not start it.
- **PostgreSQL** for production, **SQLite** for local work (nothing to install; the database is a file).
- **Python 3.9 or newer, standard library only**, and **bash** (WSL or Git Bash on Windows) for the
  end-to-end suites. Nothing to install with pip.
- Node and Flutter are only needed to produce the two web bundles, which are not part of this tree.

Packages, as pinned in the project files:

| Project | Package | Version |
| --- | --- | --- |
| Application | Microsoft.Extensions.DependencyInjection.Abstractions | 8.0.0 |
| Application | Microsoft.Extensions.Options | 8.0.0 |
| Infrastructure | Microsoft.EntityFrameworkCore.Sqlite | 8.0.11 |
| Infrastructure | Npgsql.EntityFrameworkCore.PostgreSQL | 8.0.11 |
| Infrastructure | Microsoft.AspNetCore.Identity.EntityFrameworkCore | 8.0.11 |
| Infrastructure | Microsoft.EntityFrameworkCore.Design / Tools | 8.0.11 / 8.0.0 |
| Infrastructure | BCrypt.Net-Next | 4.0.3 |
| Infrastructure | System.IdentityModel.Tokens.Jwt | 7.7.1 |
| Presentation | Microsoft.AspNetCore.Authentication.JwtBearer | 8.0.11 |
| Presentation | Swashbuckle.AspNetCore | 6.6.2 |
| Presentation | Microsoft.Extensions.Diagnostics.HealthChecks.EntityFrameworkCore | 8.0.11 |

## Configuration

No secret is in this repository. `appsettings.json` carries empty placeholders and every real value
comes from an environment variable (or `dotnet user-secrets` in development). The JWT signing key is
one of them: it is read from `Jwt__Key` and is never written into `appsettings.json`.

### Core settings

| Setting | Environment variable | Default | What it does |
| --- | --- | --- | --- |
| `Jwt:Key` | `Jwt__Key` | none, required | Signs the tokens. At least 32 characters, checked at startup |
| `Jwt:Issuer` | `Jwt__Issuer` | `Zabbat` | Token issuer, validated on every request |
| `Jwt:Audience` | `Jwt__Audience` | `ZabbatApp` | Token audience, validated on every request |
| `Jwt:ExpiryDays` | `Jwt__ExpiryDays` | `7` | Token lifetime in days |
| `ConnectionStrings:Postgres` | `ConnectionStrings__Postgres` | empty | The production database |
| `ConnectionStrings:Sqlite` | `ConnectionStrings__Sqlite` | `Data Source=zabbat.db` | The local database file |
| `Database:Provider` | `Database__Provider` | `Postgres` | `Postgres` or `Sqlite`. Set it to match the connection string in use |
| `App:TimeZone` | `App__TimeZone` | `Africa/Cairo` | The zone that decides what "today" means on the dashboard |
| `Urls` | `Urls` or `ASPNETCORE_URLS` | `http://localhost:5080` | Where Kestrel listens. On a server, let the proxy decide |
| `Cors:AllowedOrigins` | `Cors__AllowedOrigins__0`, `__1`, ... | empty | The browser origins allowed to call the API. Required in production |
| `ForwardedHeaders:KnownProxies` | `ForwardedHeaders__KnownProxies__0`, ... | empty | Extra proxy addresses whose `X-Forwarded-For` / `X-Forwarded-Proto` are trusted |
| `AllowedHosts` | `AllowedHosts` | `*` | The standard ASP.NET host filter |

### First-run admin

The admin account is seeded once, on the first start against a database that has no admin.

| Setting | Environment variable | What it does |
| --- | --- | --- |
| `Admin:Email` | `Admin__Email` | The admin's email. Must be a valid address |
| `Admin:Password` | `Admin__Password` | Temporary password, 12 characters minimum, not a well-known password and not the email |
| `Admin:Phone` | `Admin__Phone` | Optional mobile number |
| `Admin:FullName` | `Admin__FullName` | Optional name, defaults to "Zabbat Admin" |

The password is stored with bcrypt, never logged and never returned. The first login answers
`mustChangePassword: true` and the token is locked to `POST /api/auth/change-password` and
`GET /api/auth/me` until the change happens. Once an admin exists, the `Admin__*` variables are not
read at all.

### OTP (the email code)

| Setting | Environment variable | Default | What it does |
| --- | --- | --- | --- |
| `Otp:Length` | `Otp__Length` | `4` | Digits in the code |
| `Otp:ExpiryMinutes` | `Otp__ExpiryMinutes` | `5` | How long a code lives |
| `Otp:MaxAttempts` | `Otp__MaxAttempts` | `5` | Wrong tries before the code is burned |
| `Otp:ReturnInResponse` | `Otp__ReturnInResponse` | `false` | Returns the code in the response. Forced to `false` outside Development whatever the setting says |
| `Otp:Delivery:DefaultChannel` | `Otp__Delivery__DefaultChannel` | `Console` | `Console`, `Email`, `Smtp` or `Sms` |
| `Otp:Delivery:Channels:<Purpose>` | `Otp__Delivery__Channels__Register` etc. | empty | Overrides the channel for one purpose: `Register`, `ResetPassword`, `ChangeEmail` |
| `Otp:Delivery:Email:Provider` | `Otp__Delivery__Email__Provider` | `Resend` | Label for the HTTPS email channel |
| `Otp:Delivery:Email:ApiKey` | `Otp__Delivery__Email__ApiKey` | empty | The Resend API key |
| `Otp:Delivery:Email:FromAddress` | `Otp__Delivery__Email__FromAddress` | empty | The sender, on a domain verified in Resend |
| `Otp:Delivery:Email:FromName` | `Otp__Delivery__Email__FromName` | `Zabbat` | The sender name |
| `Otp:Delivery:Email:BaseUrl` | `Otp__Delivery__Email__BaseUrl` | `https://api.resend.com` | The email API base |
| `Otp:Delivery:Email:TimeoutSeconds` | `Otp__Delivery__Email__TimeoutSeconds` | `15` | HTTP timeout |
| `Otp:Delivery:Smtp:Host` | `Otp__Delivery__Smtp__Host` | empty | SMTP host, for example `smtp.gmail.com` |
| `Otp:Delivery:Smtp:Port` | `Otp__Delivery__Smtp__Port` | `587` | SMTP port |
| `Otp:Delivery:Smtp:User` | `Otp__Delivery__Smtp__User` | empty | SMTP user. Empty means an unauthenticated relay |
| `Otp:Delivery:Smtp:Password` | `Otp__Delivery__Smtp__Password` | empty | SMTP password or app password |
| `Otp:Delivery:Smtp:FromAddress` | `Otp__Delivery__Smtp__FromAddress` | empty | The sender address |
| `Otp:Delivery:Smtp:FromName` | `Otp__Delivery__Smtp__FromName` | `Zabbat` | The sender name |
| `Otp:Delivery:Smtp:EnableSsl` | `Otp__Delivery__Smtp__EnableSsl` | `true` | STARTTLS. Gmail needs it on 587 |
| `Otp:Delivery:Smtp:TimeoutSeconds` | `Otp__Delivery__Smtp__TimeoutSeconds` | `20` | SMTP timeout |

`Console` prints the code into the log and is meant for development. `Email` and `Smtp` are the two
sending channels, chosen per purpose through `Otp:Delivery`.

## Build and run

```bash
dotnet restore
dotnet build
dotnet run --project src/Zabbat.Presentation
```

In development, `appsettings.Development.json` supplies an empty JWT key slot and turns the OTP code
return on, so set a key yourself:

```powershell
$env:Jwt__Key = "a-local-development-key-of-32-characters-or-more"
$env:Database__Provider = "Sqlite"
$env:Admin__Email = "you@example.com"
$env:Admin__Password = "a-strong-password-12-chars"
dotnet run --project src/Zabbat.Presentation
```

The app opens on `http://localhost:5080/swagger`. Swagger exists in Development only.

The first start creates the database and seeds it:

- **PostgreSQL**: `MigrateAsync` applies the migrations in `Infrastructure/Migrations`.
- **SQLite**: `EnsureCreated` builds the schema from the model into `zabbat.db` next to the
  Presentation project. `EnsureCreated` does not alter an existing file, so an old `zabbat.db` from a
  different model has to be deleted.
- Roles, four trades (Electrical, Plumbing, Carpentry, Air conditioning), the settings row (visit fee
  100 EGP, added on top, Arabic note) and the first admin.
- `LegacyStatusNormalizer` runs before the first request: it moves any row left in `QuotePending`,
  `QuoteAccepted`, `QuoteRefused`, `AwaitingApproval` or `Completed` to the status that means the same
  thing today, writes a history row and logs the count. It is idempotent.

### Adding a migration

```bash
dotnet tool install --global dotnet-ef --version 8.*
dotnet ef migrations add <Name> --project src/Zabbat.Infrastructure
```

The design-time factory uses PostgreSQL; `DATABASE_PROVIDER=Sqlite` switches it. Deploying needs
nothing here, because the app migrates on start.

### Cleaning test data before a release

`scripts/clean-test-data.postgres.sql` and `scripts/clean-test-data.sqlite.sql` delete requests,
history, ratings, customers, technicians, OTP codes and every user except the admin, and keep the
admin, the trades, the per-trade fees, the settings and the roles. Read the counts at the top first,
and take a backup.

## API surface

All controllers live in `Presentation/Controllers`. Errors answer `{ status, code, message }` with an
Arabic `message` and an English machine-readable `code`, so a client switches on the code.

| Controller | Route | Who | What it covers |
| --- | --- | --- | --- |
| `AuthController` | `api/auth` | anyone | register, confirm, resend, login, password reset, change password, me |
| `HealthController` | `api/health` | anyone | health, including a real database check (503 when it is down) |
| `TradesController` | `api/trades` | anyone | the active trades |
| `SettingsController` | `api/settings` | anyone | the visit fee and its note, as the customer sees them |
| `CustomerRequestsController` | `api/requests` | customer | create, my list, cancel, confirm the amount, dispute, rate |
| `RequestsController` | `api/requests/{id}` | owner customer, assigned technician, admin | one request in detail |
| `CustomerProfileController` | `api/customers/me` | customer | name, address, default number |
| `CustomerPhonesController` | `api/customers/me/phones` | customer | add, edit, delete contact numbers |
| `CustomerContactController` | `api/customers/me/email` | customer | change the email with a code |
| `CustomerAddressesController` | `api/customers/me/addresses` | customer | list, add and delete the customer's saved addresses |
| `CustomerSavedTechniciansController` | `api/customers/me/saved-technicians` | customer | list the saved technician ids, save one, remove one |
| `TechnicianController` | `api/technician` | technician | jobs, on the way, arrived, start, complete, refuse, availability, summary, profile |
| `AdminRequestsController` | `api/admin/requests` | admin | list, assign, resolve, resolve-dispute |
| `AdminTechniciansController` | `api/admin/technicians` | admin | list, create (returns the generated password once), suspend, activate, reset password |
| `AdminCustomersController` | `api/admin/customers` | admin | list, block, unblock, reset password |
| `AdminTradesController` | `api/admin/trades` | admin | list, add, edit, suspend |
| `AdminSettingsController` | `api/admin/settings` | admin | the visit fee, its mode and note, and the per-trade fee |
| `AdminDashboardController` | `api/admin/dashboard` | admin | today and a chosen range: revenue, refused visit fees, total collected, series, top technicians |

List endpoints answer a plain array by default. `?paged=true&page=1&pageSize=20` returns
`{ items, total, page, pageSize, totalPages }` instead; `pageSize` is capped at 200.

Enum values are serialized as strings (`"Closed"`, not `14`). Every error message the API returns is
Arabic, with the machine-readable `code` in English, and a malformed request body answers
`{ status: 400, code: "invalid_request", message: <Arabic> }`.

Login and OTP routes are rate limited per IP (60 requests per minute) and per address (5 codes and 10
verification attempts in 15 minutes), and an account locks for 15 minutes after 5 wrong passwords.
Every limit answers 429.

### Request statuses

```
Pending -> Assigned -> OnTheWay -> Arrived
Arrived -> InProgress -> AwaitingCustomerConfirmation -> Closed      (with "start the repair")
Arrived -> AwaitingCustomerConfirmation -> Closed                   (without it)
Arrived -> Refused                                                  (no agreement, terminal)
AwaitingCustomerConfirmation -> PriceDisputed                       (the customer confirmed a different amount)
Assigned/Pending -> Cancelled                                       (before the technician moves)
PriceDisputed -> ResolvedByAdmin                                    (admin settlement)
```

`QuotePending`, `QuoteAccepted` and `QuoteRefused` remain as enum values for rows created before the
quote step was removed. Nothing sets them, no step requires them, and the startup sweep clears them.

## Static files and the two web clients

`Program.cs` serves `wwwroot` before authentication, so a static file is never blocked by a token or
by the forced password change. The SPA fallback then:

- answers a JSON 404 for anything under `/api`,
- serves the `index.html` of a real folder when that folder has one (so `/admin/` opens the admin
  bundle, not the customer app),
- otherwise serves `wwwroot/index.html`, which redirects the site root to `/app/`.

The committed `wwwroot` holds only that redirect page. The bundles are built by their own projects and
copied in at deploy time: the Flutter web build goes to `wwwroot/app/` and the React build to
`wwwroot/admin/`.

## Tests

`tests/e2e/` holds the end-to-end suites: plain Python 3 scripts that start the real API on its own
port against a throwaway SQLite database, drive it over HTTP the way the apps do, check the answers
and stop it. Nothing there touches a real database or a deployed site. They are plain scripts on
purpose: no test framework to install, and what they exercise is the API over HTTP, which is what the
apps see.

```bash
cd tests/e2e
./run_all.sh          # builds once, then runs every suite and prints one line each
```

It builds the solution once, runs all sixteen suites and prints a line each:

```
e2e_clean :: 88/88 checks passed :: fails=0 :: 8s
flow_v13  :: 60/60 checks passed :: fails=0 :: 6s
...
```

That is 495 checks across the sixteen suites. The full output of each suite lands in
`/tmp/ztest/<suite>.log` (change the folder with `ZTEST_DIR`).

What they need:

| | |
| --- | --- |
| .NET | SDK 8 or newer, and the ASP.NET Core 8 runtime |
| Python | 3.9 or newer, standard library only (no `pip install`) |
| Shell | bash. On Windows use WSL or Git Bash: the suites start the server and stop it, which needs a shell |
| Ports | 5080 to 5099 on localhost, one per suite; nothing else may be listening there |

The runner sets the two settings the server cannot start without (`Jwt__Key` and
`Database__Provider=Sqlite`), and every suite deletes its scratch database when it starts.

| Suite | Checks | Covers |
| --- | --- | --- |
| `e2e_clean` | 88 | The whole customer, technician and admin surface from a clean database: registration with the email code, requests, assignment, the money step, refusals, cancelling, the admin lists |
| `e2e_auth` | 85 | Accounts and sessions: register, confirm, resend, login, lockout after 5 wrong passwords, the per-IP throttle, password reset, password change, roles |
| `clean_e2e` | 18 | The first-run seed: trades, the visit fee, the admin bootstrap and the forced password change |
| `prod_checks` | 29 | Production guards: no JWT key, no CORS origins, no admin password or a Console OTP channel stops the boot; Swagger off; CORS restricted; HSTS |
| `dash_money` | 36 | Dashboard figures: revenue, the visit fees collected on refusals, the total, and that nothing is counted twice |
| `status_flow` | 10 | The order of the flow, and that the removed quote routes answer 404 |
| `flow_v13` | 60 | The full money flow, the price dispute, the admin settlement, the rating on both endings, and every double entry refused |
| `rating_flow` | 18 | When rating opens, that it is once only, that it never changes the status, and what the technician summary shows |
| `rating_race` | 4 | Two ratings sent at the same moment: exactly one wins |
| `refuse_fee` | 14 | No agreement: the request closes at the visit fee snapshotted at creation, and the fee never moves afterwards |
| `legacy_sweep` | 24 | Rows left in a removed status or with an English fee note are normalised once at startup, idempotently, and current rows are untouched |
| `counters` | 12 | Every finished request counts, whichever version closed it: technician summary, customer list, admin dashboard, daily chart |
| `dp_check` | 11 | DataProtection: keys land on disk, survive a restart, and an unwritable key folder warns instead of stopping the boot |
| `saved` | 29 | Saved technicians and saved addresses: the caller's own list only, a save or delete that changes nothing the second time, 404 for a foreign id, and no leak between customers |
| `ar_strings` | 33 | Everything the user reads is Arabic: the visit fee note, the verification email, every error message, with the machine-readable `code` still English |
| `sec_probe` | 24 | Tampered and `alg=none` tokens are rejected, roles cannot be escalated, protected routes answer 401 without a token, CORS, HSTS, no server banner |

One suite on its own:

```bash
export Jwt__Key="local-dev-test-key-0123456789abcdefghij"
export Database__Provider=Sqlite
PROJ="$PWD/../../src/Zabbat.Presentation" python3 tests/e2e/flow_v13.py
```

`PROJ` points at the API project folder. `tests/e2e/README.md` has the same detail from inside the
folder.

**Credentials**: every value in the suites is a throwaway placeholder created inside the scratch
database and deleted with it. The admin is seeded from `Admin__Email` and `Admin__Password` in
`adminlogin.py`, the JWT key is a fixed local placeholder, and customers and technicians are
registered by the suites themselves. Each suite starts its own server and reads no production
connection string.

## Deploy

```powershell
dotnet publish src/Zabbat.Presentation/Zabbat.Presentation.csproj -c Release -o publish /p:UseAppHost=false
Get-ChildItem -Path publish -Recurse -Filter *.pdb | Remove-Item
Compress-Archive -Path publish\* -DestinationPath zabbat_backend.zip -Force
```

- `-o publish` collects the output in one folder with `web.config` at its root, which is what IIS on
  a Windows host expects.
- `/p:UseAppHost=false` skips the `.exe` launcher; the site runs the DLL.
- The star in `Compress-Archive -Path publish\*` puts the contents at the zip root, not in a `publish`
  folder.
- The host needs the ASP.NET Core 8 runtime, and an empty database it is allowed to write to.

On the server:

- **DataProtection keys** are written to `../private/keys` beside the site folder (created on start,
  proved writable). Do not delete that folder when you redeploy: it holds the keys that keep issued
  Identity tokens and antiforgery tokens readable. If the folder cannot be prepared the app still
  boots, logs a warning and uses the in-memory ring. Back the folder up with the database.
- **Behind a proxy**, `X-Forwarded-For` and `X-Forwarded-Proto` are trusted from loopback by default.
  A proxy on another machine has to be listed in `ForwardedHeaders:KnownProxies`, otherwise every
  visitor shares one throttle bucket and HSTS never fires. Never use `*`.
- **Connection pooling**: with PgBouncer in transaction mode keep `Maximum Pool Size` small per
  instance (20), so several instances stay inside the plan's connection limit. A direct PostgreSQL
  connection can go higher.
- **Single instance**: rate limiting and the OTP throttle are in memory, so a second instance keeps
  its own counters and the limits stop holding across them.
