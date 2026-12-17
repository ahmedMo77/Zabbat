# Zabbat backend

The API behind Zabbat. It owns the request lifecycle, the accounts, the trades, the visit fee, the
amounts, the ratings and the dashboard figures, and it serves the two web builds as static files. The
Flutter app and the React dashboard talk to it over HTTP and hold no rules of their own.

ASP.NET Core on .NET 8, laid out as Clean Architecture over four projects, with Entity Framework Core
over PostgreSQL, ASP.NET Core Identity for the accounts, and a JWT bearer token for every client.

## Layout

```
Zabbat.sln
src/
  Zabbat.Domain/          the model: entities, enums, the Arabic status labels
  Zabbat.Application/     the rules: services, interfaces, DTOs, mappings, options
  Zabbat.Infrastructure/  the outside world: EF Core, repositories, Identity, JWT, email codes
  Zabbat.Presentation/    the edge: controllers, middleware, Program.cs, appsettings, wwwroot
```

The projects point one way only: `Presentation` → `Application` → `Domain`, and `Infrastructure` →
`Application`. `Domain` depends on nothing. That direction is the point of the split: the rules can be
read and changed without knowing how the data is stored or how a request arrived.

### Zabbat.Domain

The words the product is written in, and nothing else. Entities are the tables the business cares about
(`ServiceRequest`, `TechnicianProfile`, `CustomerProfile`, `Trade`, `Rating`, `AppSetting`, `OtpCode`,
and the join and history rows around them). Enums are the closed sets — `RequestStatus`, `VisitFeeMode`,
`VisitFeeBasis`, `OtpPurpose` — and `Enums/Labels.cs` turns the status and fee values into the Arabic
text the clients display.

The label lives here, next to the enum, so a status can never be added in one place and left unlabelled
in another, and so both clients show the same wording without either of them carrying a translation
table.

### Zabbat.Application

The rules, one feature per folder. Every feature has the same five parts:

```
Features/<Feature>/
  DTOs/          what goes in and what comes out over HTTP
  Interfaces/    the contracts this feature needs, declared where they are used
  Services/      the rules themselves
  Mappings/      entity to DTO, as extension methods
  Models/        small internal shapes that are not part of the API
```

The features are `Auth`, `AdminSecurity`, `Customers`, `Technicians`, `Trades`, `Requests`, `Settings`
and `Dashboard`.

Two conventions run through it:

- **An interface for every service, declared with its feature**, not in a shared folder. A caller
  depends on the contract it actually uses, and a feature's surface is visible by opening one folder.
- **Services are small and single-purpose.** The request lifecycle is not one large service: creating,
  assigning, cancelling, approving the amount, resolving a dispute and moving status are separate
  services with separate interfaces, each with the guard it needs. `RequestAccessGuard` holds the shared
  "is this caller allowed to touch this request" check they all call.

`Abstractions/` holds the two contracts the layers share: `IUnitOfWork` for the transaction boundary and
`ICurrentUser` for who is asking. `Configuration/` holds the strongly typed settings (`JwtOptions`,
`OtpOptions`, `OtpDeliveryOptions`, `AppOptions`), so a setting is read once as a typed object instead
of by string key throughout the code. `Support/` holds the pure helpers — `Money` (amount validation),
`PhoneNumber` (normalising an Egyptian number) and `PasswordGenerator`. `Exceptions/AppException.cs` is
the one exception type the middleware turns into an HTTP answer.

### Zabbat.Infrastructure

Everything that reaches outside the process, behind the interfaces `Application` declared.

- `Persistence/AppDbContext.cs` is the EF Core context. Every entity is configured in its own
  `IEntityTypeConfiguration<T>` class under `Persistence/Configurations/`, not inline in the context, so
  a table's shape is one small file to open. `Persistence/DbInitializer.cs` brings the schema up to date
  and seeds what a fresh database needs: the roles, the first admin, the four trades and the default
  visit fee. `LegacyStatusNormalizer.cs` runs at the same point and moves rows left in statuses the
  current flow no longer produces.
- `Repositories/` implements the data access each feature asked for, one repository per aggregate.
  `UnitOfWork.cs` is where a request's work is committed once.
- `Identity/` holds the account plumbing: `AppUser`, the JWT token service, the identity service and a
  bcrypt password hasher, which also verifies an older Identity hash and rehashes it on first login.
- `Services/` holds the code-delivery channels — console, email over an HTTPS provider, and SMTP — plus
  `OtpSenderRouter`, which picks the channel each purpose is configured to use, and the in-memory
  throttles that limit how often a code or a login may be attempted.
- `Migrations/` is the schema history. It is append-only: a change to the model becomes a new migration,
  and an existing one is never edited.

`DependencyInjection.cs` registers all of it in one place. `AddInfrastructure` reads the one connection
string and hands the context to PostgreSQL; there is no provider switch, because there is one provider.

### Zabbat.Presentation

The HTTP edge and the composition root.

- `Controllers/` — one controller per area, `ControllerBase` with attribute routing. A controller does
  three things: take the request, call one service, return its result. No rules live here.
- `Middleware/ExceptionHandlingMiddleware.cs` turns an `AppException` into the shared JSON error shape,
  so every failure reaches the client as `{ status, code, message }` in Arabic.
  `Middleware/PasswordChangeRequiredMiddleware.cs` blocks every route except the password change while
  an account still has to change its password.
- `Auth/CurrentUser.cs` reads the caller's identity out of the token for `ICurrentUser`.
- `Program.cs` wires the pieces: the two layer registrations, Identity, JWT validation, CORS, the OTP
  channel check, rate limiting, Swagger in development only, the static file host, the SPA fallback and
  the first-run database work.
- `appsettings.json` holds the shape of the settings with no secret in it. Every real value — the
  connection string, the JWT key, the first admin, the mail account — arrives from the environment.
- `wwwroot/index.html` is the redirect that sends the site root to the app. The two web builds are
  copied in beside it when the site is assembled.

The front-end is served by this same app rather than a second host: no cross-origin calls, one
certificate, one place to look when something is wrong.

## The request lifecycle

`RequestStatus` is the spine of the product. A request moves Pending → Assigned → OnTheWay → Arrived,
then takes one of two endings: Refused (the customer said no after the inspection, and the visit fee is
the whole bill), or InProgress → AwaitingCustomerConfirmation → Closed. A disputed amount becomes
PriceDisputed and is settled by the admin as ResolvedByAdmin. The guards that make this hold — no amount
before the arrival, one amount, one confirmation, nothing after closing — live in the services that own
each step, not in the controllers and not in the clients.

## Configuration

The settings are grouped by what they configure, and each group is a typed options class in
`Application/Configuration`:

| Group | What it decides |
| --- | --- |
| `ConnectionStrings:Postgres` | the database the API talks to |
| `Jwt` | issuer, audience, signing key, token lifetime |
| `Otp` | code length, expiry, attempts, and whether the code may be returned in the response |
| `Otp:Delivery` | which channel each purpose uses, and that channel's settings |
| `App` | the time zone the dashboard counts "today" in |
| `Cors` | the origins allowed to call the API |
| `ForwardedHeaders` | the proxies whose `X-Forwarded-*` headers are trusted |
| `Admin` | the first-run admin, used once and never needed again |

Several of these are checked at startup rather than at the first request: a missing JWT key, a missing
connection string, a console code channel outside development, an incomplete mail channel or an empty
CORS list stops the app instead of failing quietly later. A misconfiguration should be loud at the
moment it is introduced.

## Where a change goes

- **A new rule, or a change to an existing one** — the service that owns that step, in
  `Application/Features/<Feature>/Services`. Its interface changes with it.
- **A new endpoint** — a method on the matching controller, calling a service. If the work is new, the
  service and its interface come first.
- **A new field on an existing table** — the entity in `Domain`, its configuration in
  `Infrastructure/Persistence/Configurations`, the DTO that carries it, the mapping that fills it, and a
  new migration.
- **A new table** — entity, configuration, `DbSet` on the context, repository if it needs one, and a new
  migration.
- **A new trade or a new status label** — trades are data, added from the dashboard. A status is a
  `Domain` enum plus its entry in `Enums/Labels.cs`.
- **A different code-delivery channel** — an `IOtpChannelSender` implementation in
  `Infrastructure/Services`, registered beside the others; the router picks it by configuration.
- **A change to how errors look** — `ExceptionHandlingMiddleware` and `AppException`.
