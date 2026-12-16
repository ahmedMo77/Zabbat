# Zabbat admin dashboard: architecture notes

## 1. What it is

The operations console for Zabbat, a home-services app for booking a technician in Egypt. Staff use it
to watch incoming requests, assign a technician, settle amount disputes, manage trades and the visit
fee, create technician accounts and read the ratings. Customers and technicians never see it.

## 2. How it was built, and why

React 19 with Vite and TypeScript, kept deliberately small: four runtime dependencies (`react`,
`react-dom`, `react-router-dom`, `@tanstack/react-query`) and no component library. The dashboard has
about a dozen screens, all Arabic and right to left, with a design language specific to Zabbat. A
general-purpose UI kit would have meant fighting its defaults on every table and badge, so the styling
is one hand-written stylesheet, `src/styles.css`, built on the brand tokens (clay `#C4552F`, mustard
`#E8A33D`, sand `#F6EFE6`).

`@tanstack/react-query` handles everything that talks to the API: caching, background refetch, loading
and error states. There is no global store. Server state lives in the query cache, session state lives in
one React context, and everything else is local component state.

## 3. Layout

```
src/
  main.tsx                 mount + QueryClient + Router
  app/
    App.tsx                route table
    Layout.tsx             sidebar, navigation, theme switch, sign out
  features/
    auth/                  AuthContext, LoginPage (sign in, forced password change, technician try-out)
    dashboard/             DashboardPage, analytics.ts (figures, per-trade leaders)
    requests/              RequestsPage (list, filters, assign), RequestDetailsPage
    conflicts/             ConflictsPage (amount disputes: uphold or adjust)
    customers/             CustomersPage
    ratings/               RatingsPage
    services/              ServicesPage (trades: add, edit, enable)
    settings/              SettingsPage (visit fee, its mode, the customer-facing note)
    technicians/           TechniciansPage (create account, send credentials, reset password)
  shared/
    api/client.ts          fetch wrapper: base URL, token, 401 handling
    lib/money.ts           the collected amount by status and visit-fee rule
    lib/whatsapp.ts        wa.me link builder
    lib/useServices.ts     the trades query hook
    lib/useTheme.ts        the light/dark choice
    types.ts               API types plus the Arabic label maps
    ui/                    Brand, Stars, StatusBadge, TempPassword, charts
  styles.css
public/                    Tajawal fonts, icons.svg, favicon.svg
e2e/                       Node HTTP scripts: admin_data, admin_auth, plus lib.mjs and run.sh
```

Feature-first folders: a screen and everything only it needs live together. Anything two screens share
moves to `shared/`.

## 4. How it talks to the API

`src/shared/api/client.ts` is a thin `fetch` wrapper:

- `BASE` comes from `VITE_API_URL`, and is empty when it is not set, so calls are relative `/api/...`
  paths on the origin that served the page. A hostname change needs no rebuild.
- The session token is attached as a bearer header on every call.
- A `401` clears the session and dispatches a `zabbat:unauthorized` event, so `AuthProvider` sends the
  user to the login screen instead of leaving them on a page full of failed queries.
- A `403` with `password_change_required` clears the session the same way.
- A `429` is turned into the right Arabic sentence for `network_throttled` and `account_locked`.
- Every other failure becomes one `Error` carrying the server message, so screens render one error shape.

Two backend shapes shape the data flow. The admin list returns request summaries without customer data,
so the requests table fetches each request's details (a bounded number per page). And assignment takes
only a technician id, so there is no expected-arrival field to send.

## 5. Auth

Email and password against `/api/auth/login`, Admin role only. The token is kept in `localStorage`;
`AuthContext` exposes the signed-in user and a `mustChange` state for an account that still has the
temporary password it was seeded with. In that state the app forces the change-password form before
anything else.

The same login screen can also test a technician account against the real `/api/auth/login`, which is how
staff check that a newly created technician can sign in.

## 6. Screens

**Dashboard.** Counts and money for the period, plus the best technicians per trade, computed in
`features/dashboard/analytics.ts` from the request list. Comparisons are made by calendar day, not by
instant, so timezone drift between the backend and the browser does not break the numbers.

**Requests.** Filterable table with status badges, the customer, the trade and the technician. Assigning
a technician is the main action; it posts the assignment and refreshes the row.

**Request details.** One request end to end: the timeline, the money card, the amount the technician
recorded, what the customer confirmed, and the admin actions that status allows.

**Conflicts.** The queue of amount disputes. Two ways to settle: `upheld` (the amount the technician
recorded stands) or `adjusted` (with a final amount). Differences are shown as words, not a minus sign:
a customer confirming less reads as a shortfall.

**Customers.** The customer list, with block, unblock and reset password. Reset calls
`POST /api/admin/customers/{id}/reset-password`, which returns the temporary password once; the panel
shows it with a copy button and a warning that it will not be shown again.

**Ratings, services, settings.** Lookups and configuration. `services` is the single source of trades for
the whole system: any screen that needs the trade list reads it, and the mobile app reads the same list
from the API. `settings` holds the visit fee, its mode (flat amount or per trade) and the optional note
the customer reads in the app.

**Technicians.** Creates the account on the backend, then builds a `wa.me` message with the login email
and the temporary password, so the technician receives his credentials on WhatsApp and is forced to
change the password at first login. If that password is lost, the row's reset action issues a new
temporary one the same way; nobody at support ever needs the old one. The rating column shows the
technician's own `ratingAverage` and `ratingsCount` from the API, not an average recomputed from the
requests on the page, so a rating on a job outside the loaded page still moves the number. The job counts
beside it still come from the loaded request list.

## 7. Money

All of it in `shared/lib/money.ts` and the settings screen: the visit fee and its three rules (`add` =
the inspection fee on top of the repair price, `deduct` = counted inside it, `waive` = free inspection).
The amount collected for a request is derived from its status: the technician's recorded amount when the
repair was agreed and confirmed, the visit fee alone when the repair was refused or the request closed
after inspection.

## 8. Serving it

The build is static. On `zabbat.runasp.net` the customer web app owns `/app/`, so the dashboard is served
from `/admin/`: `base: '/admin/'` in `vite.config.ts`, and hash routing so a refresh or a deep link needs
no server rewrite. The backend serves the folder as static files and returns its `index.html` for a
folder request, which is what makes `/admin` and `/admin/` open the console rather than the customer app.

The font faces in `styles.css` use root-absolute URLs (`/fonts/Tajawal-...ttf`), so the fonts have to be
reachable at the site root, not only under `/admin/`.

## 9. Testing

`e2e/admin_data.test.mjs` checks the data screens against a live backend; `e2e/admin_auth.test.mjs` walks
login, the forced password change, re-login and the lockout paths. Both read credentials from the
environment and expect a throwaway admin on a backend you control. `e2e/run.sh` boots a backend snapshot,
runs the scripts you name and stops it again; `BE_DIR` and `BE_DLL` point it at that snapshot.

`npx tsc --noEmit` and `npm run build` are the static checks, and `npm run lint` (oxlint) reports 0 errors
and 15 warnings on this tree.
