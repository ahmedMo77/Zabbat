# Zabbat admin

The operations console for Zabbat, a home-services app for booking a technician in Egypt. Staff use it
to watch incoming requests, assign a technician, settle amount disputes, create technician accounts,
manage trades and the visit fee, and read the ratings. Customers and technicians use the mobile app.

React 19 with Vite, TypeScript, TanStack Query and React Router, and one hand-written stylesheet. No
component library. Arabic and right to left, with a light and a dark theme.

## Layout

```
index.html               the shell: sets the theme before first paint, mounts src/main.tsx
src/
  main.tsx               mount, QueryClient, Router
  app/
    App.tsx              the route table
    Layout.tsx           sidebar, navigation, theme switch, sign out
  features/
    auth/                AuthContext, LoginPage (sign in, forced password change, technician try-out)
    dashboard/           DashboardPage, analytics.ts (figures, per-trade leaders)
    requests/            RequestsPage (list, filters, assign), RequestDetailsPage (timeline, money, actions)
    conflicts/           ConflictsPage: the amount-dispute queue, uphold or adjust
    technicians/         TechniciansPage: create the account, send the credentials, suspend, reset password
    customers/           CustomersPage: list, block, reset password
    services/            ServicesPage: the trades, add, edit, enable
    ratings/             RatingsPage
    settings/            SettingsPage: the visit fee, its mode and the note the customer reads
  shared/
    api/client.ts        fetch wrapper: base URL, token, 401 handling, error mapping
    lib/                 money.ts, useServices.ts, useTheme.ts, tradeNames.ts, whatsapp.ts
    ui/                  Brand, Stars, StatusBadge, TempPassword, charts
    types.ts             API types and the Arabic label maps
  styles.css             the whole theme and layout
public/                  favicon, icons, the Tajawal fonts
e2e/                     Node scripts that drive a running backend, plus lib.mjs and run.sh
docs/                    architecture notes
```

## Screens

| Route | Screen | What it does |
| --- | --- | --- |
| `/login` | Login | Admin sign in, the forced password change, and a technician sign-in try-out |
| `/` | Dashboard | Counts and money for today and for a chosen range, daily series, top technicians per trade |
| `/requests` | Requests | Filterable list: status, customer, trade, technician, assign |
| `/requests/:id` | Request details | One request end to end: timeline, money card, the actions its status allows |
| `/conflicts` | Money and disputes | The amount disputes, settled as upheld or adjusted |
| `/technicians` | Technicians | Create an account (the generated password is shown once), suspend, activate, reset password, WhatsApp the credentials |
| `/services` | Trades | Add, rename, enable or disable a trade |
| `/customers` | Customers | List, block, unblock, reset password |
| `/ratings` | Ratings | The ratings customers left |
| `/settings` | Visit fee | The amount, the mode (added on top, included in the repair, free), the customer-facing note, and a per-trade fee |

## Requirements and versions

- **Node 22 and npm 10.** Verified here on Node 22.24.0 and npm 10.9.9.
- A running Zabbat backend and an admin account on it.

Runtime dependencies (`package.json`): `react ^19.3.1`, `react-dom ^19.3.1`,
`react-router-dom ^7.18.7`, `@tanstack/react-query ^5.108.4`.
Dev: `vite ^8.4.0`, `typescript ~7.0.2`, `@vitejs/plugin-react ^6.3.0`, `oxlint ^1.94.0`, the React
and Node type packages. `package-lock.json` is committed, so `npm ci` resolves the same tree.

## Configuration

There is no config file and no secret in the tree.

| Setting | Where | What it does |
| --- | --- | --- |
| `VITE_API_URL` | the build or dev environment | Optional API base. It is read at build time, so changing it means a new build. When it is not set, the client calls relative `/api/...` paths on the origin that served the page |
| `base: '/admin/'` | `vite.config.ts` | Every asset is requested from `/admin/...`. The dev server uses it too, so the console runs at `http://localhost:5173/admin/` |
| Hash routing | `src/app/App.tsx` | Routes live after `#` (`/admin/#/requests`), so a refresh or a deep link lands on the right screen |

The console is served from `/admin/` on the same site as the API. The `@font-face` rules in
`src/styles.css` use root-absolute URLs (`/fonts/Tajawal-...ttf`), so the Tajawal fonts are served from
the site root and the build copies them into `dist/fonts`.

What the browser stores:

| Key | Where | What it is |
| --- | --- | --- |
| `zabbat_admin_token` | `localStorage` | The bearer token |
| `zabbat_admin_user` | `sessionStorage` | The signed-in admin's basic details |
| `zabbat_admin_theme` | `localStorage` | `light` or `dark`. Light is the default, and the OS setting does not decide |

## Build and run

```bash
npm ci
npm run dev          # http://localhost:5173/admin/
```

Production build:

```bash
npm ci
npm run build        # tsc -b && vite build
```

The output goes to `dist/`: `index.html`, `assets/index-<hash>.js`, `assets/index-<hash>.css`,
`favicon.svg`, `icons.svg` and `fonts/Tajawal-*.ttf`. Upload the contents of `dist/` to the `admin/`
folder the backend serves.

Static checks:

```bash
npx tsc --noEmit -p tsconfig.app.json   # types
npm run lint                            # oxlint
```

`npm run build` and the type check pass on this tree. `npm run lint` reports 0 errors and 15 warnings,
mostly React Compiler advice about mutating accumulators during render.

## Tests

`e2e/` holds two Node scripts that drive a running backend and a headless Chrome over CDP, with no npm
dependencies:

| Script | What it checks |
| --- | --- |
| `e2e/admin_data.test.mjs` | The data screens against a live API: requests, assignment, disputes, technicians, customers, trades, settings |
| `e2e/admin_auth.test.mjs` | Sign in, the forced password change, re-login, and the lockout paths |

Both read credentials from the environment and expect a throwaway admin on a backend you control:

```bash
ADMIN_EMAIL=you@example.com ADMIN_PASSWORD='...' node e2e/admin_data.test.mjs
ADMIN_EMAIL=you@example.com ADMIN_PASSWORD='...' ADMIN_NEW_PASSWORD='...' node e2e/admin_auth.test.mjs
```

| Variable | Used by | What it is |
| --- | --- | --- |
| `ADMIN_EMAIL` | both | The throwaway admin |
| `ADMIN_PASSWORD` | both | Its current password |
| `ADMIN_NEW_PASSWORD` | `admin_auth` | The password the forced change sets |
| `API_URL` | both | The API base, default `http://localhost:5080` |
| `ONLY` | `admin_auth` | `account` or `ip` to run one lockout case on a fresh database |
| `BE_DIR` | `run.sh` | The folder that holds the backend snapshot and its `appsettings` |
| `BE_DLL` | `run.sh` | The backend DLL, default `<BE_DIR>/bin/Release/net8.0/Zabbat.Presentation.dll` |
| `DOTNET_ROOT` | `run.sh` | Optional. When set, `<DOTNET_ROOT>/dotnet` runs the backend; otherwise `dotnet` from `PATH` |

`e2e/run.sh` boots the backend, runs the scripts you name, and stops it again:

```bash
BE_DIR=/path/to/snapshot ./e2e/run.sh admin_data.test.mjs
```
