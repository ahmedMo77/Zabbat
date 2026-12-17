# Zabbat dashboard

The operations console for Zabbat. The team uses it to watch incoming requests, assign a technician,
settle amount disputes, create technician accounts, manage the trades and the visit fee, and read the
ratings. Customers and technicians never see it; they use the app.

React with Vite and TypeScript, TanStack Query for everything that talks to the API, React Router for
the screens, and one hand-written stylesheet. No component library. Arabic and right to left, with a
light and a dark theme.

## Layout

```
index.html               the shell: applies the saved theme before first paint, mounts src/main.tsx
src/
  main.tsx               mount, the stylesheet, StrictMode
  app/
    App.tsx              the query client, the auth provider, the route table
    Layout.tsx           sidebar, navigation, theme switch, sign out
  features/              one folder per screen
  shared/                the API client, the small libraries, the shared components, the API types
  styles.css             the whole theme and layout
public/                  the favicon and the Tajawal fonts
```

### features/

Each folder is a screen and the state it owns:

| Folder | Screen |
| --- | --- |
| `auth/` | `AuthContext` (the session), `LoginPage` (sign in, the forced password change, the technician try-out) |
| `dashboard/` | `DashboardPage`, and `analytics.ts`, which turns the raw figures into the period views and the per-trade leaders |
| `requests/` | `RequestsPage` (the list, the filters, assigning) and `RequestDetailsPage` (the timeline, the amounts, the actions) |
| `conflicts/` | `ConflictsPage`: the amount disputes, uphold or adjust |
| `technicians/` | `TechniciansPage`: create the account, send the credentials, suspend, reset the password |
| `customers/` | `CustomersPage`: the list, blocking, resetting a password |
| `services/` | `ServicesPage`: the trades, adding, editing, enabling |
| `ratings/` | `RatingsPage`: the ratings and the leaders |
| `settings/` | `SettingsPage`: the visit fee, its mode, and the note the customer reads |

A screen keeps its own state, and the data it reads lives in the query cache under the key it asked
with. There is no global store: server state is the cache's, the session is one context, everything
else is local to the component that owns it.

### shared/

- `api/client.ts` is the only place that speaks HTTP. It holds the token, adds the bearer header, maps a
  failed answer to a typed error with the Arabic message the backend sent, and sends every call to
  `/api/...` on the origin that served the page, so a host change needs no rebuild.
- `types.ts` is the shape of the API, and the Arabic label maps the screens display.
- `lib/` holds the small pieces the screens share: money and amount formatting, the trades hook, the
  theme hook, the trade label, and the WhatsApp link and message a technician's credentials are sent
  with.
- `ui/` holds the components more than one screen draws: the brand mark, the star rating, the status
  badge, the one-time password panel, and the charts.

### The stylesheet

`src/styles.css` is the entire design language: the brand tokens (clay, mustard, sand), the light and
the dark palette, the layout, the tables and the components. It is hand-written on purpose. The console
has a specific look, and a general-purpose UI kit would have meant fighting its defaults on every table
and badge.

### Routing

`HashRouter` with `base: '/admin/'`, so the console lives under `/admin/` and a refresh or a deep link
needs no server rewrite.

## Where a change goes

- **A new screen** — a folder under `features/`, a route in `app/App.tsx`, and an entry in the
  navigation in `app/Layout.tsx`.
- **A new API call** — a method on `shared/api/client.ts`, its response type in `shared/types.ts`, and a
  query or mutation in the screen that needs it.
- **A different field on an existing screen** — the type in `shared/types.ts` and the screen itself.
- **A shared look or a new colour** — `styles.css` first; a component that more than one screen needs
  goes in `shared/ui/`.
- **A rule about the data** — the backend. The console shows what the API returns and does not decide
  what a status means or what an amount includes.
