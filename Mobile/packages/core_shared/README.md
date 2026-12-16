# core_shared

The foundation every other package and the app build on. It holds the one HTTP client the app uses, the
one result and error type the layers pass around, and the Arabic display names for the trades.

It exports `ApiClient` (a Dio client with its timeouts, a bearer-token interceptor and a single retry on
a network or timeout failure), `Result<T>` with `Ok` and `Err`, `Failure` (a message plus the optional
machine-readable code), and the trade name translation that turns the English trade names the API keeps
into the Arabic names the UI shows.

`domain_shared` depends on it for `Result` and `Failure`, and `data_shared` builds `RemoteBackend` on top
of `ApiClient`. Nothing here imports Flutter widgets or knows about a screen.
