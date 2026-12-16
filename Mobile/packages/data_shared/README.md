# data_shared

The implementations of the repository interfaces in `domain_shared`: one against the real API and one in
memory, plus the session store and the Arabic error text.

`RemoteBackend` implements every interface on top of `ApiClient`, maps the JSON to the entities and turns
a server error into a `Failure` with an Arabic message, keyed by the API's error code. The saved addresses
and the saved technicians live on the server, through `api/customers/me/addresses` and
`api/customers/me/saved-technicians`, so a restart or a browser refresh keeps them. `MockBackend`
implements the same interfaces in memory with demo data, which is what the widget tests run against.
`SecureSessionStore` keeps the bearer token in `flutter_secure_storage` and `MemorySessionStore` keeps it
in memory for tests.

The app registers one of the two backends in `lib/app/di.dart` and never talks to Dio directly.
