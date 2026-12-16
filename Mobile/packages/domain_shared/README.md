# domain_shared

The model of the product, with no Flutter widgets and no HTTP. It holds the entities and enums the whole
app speaks in, and the repository interfaces each side of the app is written against.

The entities cover the accounts and the request: `AppUser` and `UserRole`, `ServiceRequest` with
`RequestStatus` and `VisitFeeRule`, `AppSettings`, the technician profile and the ratings, the saved
addresses, the contact numbers, and the registration and code-challenge types. The repository interfaces
are `AuthRepository`, `RequestRepository`, `SettingsRepository`, `TechnicianRepository` and
`ProfileRepository`, and each method returns a `Result<T>` from `core_shared`.

The app's screens and cubits depend on these interfaces, so the same screen runs against the real API or
against the in-memory backend without changing a line.
