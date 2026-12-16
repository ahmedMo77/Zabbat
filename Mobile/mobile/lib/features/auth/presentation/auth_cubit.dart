import 'package:domain_shared/domain_shared.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum AuthStatus { unauthenticated, authenticated }

class AuthState extends Equatable {
  const AuthState({
    this.status = AuthStatus.unauthenticated,
    this.user,
    this.loading = false,
    this.error,
    this.errorCode,
    this.pendingEmail,
  });
  final AuthStatus status;
  final AppUser? user;
  final bool loading;
  final String? error;

  /// The server's error code, when it sent one. `email_not_verified` sends the login screen to
  /// the sign-up code screen instead of showing a generic error.
  final String? errorCode;

  /// Set while a sign-up is waiting for its email code, so the register screen can open the
  /// code screen for this address.
  final String? pendingEmail;

  @override
  List<Object?> get props => [status, user, loading, error, errorCode, pendingEmail];
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repo) : super(const AuthState());
  final AuthRepository _repo;

  /// On app start: if a session is stored in secure storage we restore it.
  Future<void> restore() async {
    final u = await _repo.restoreSession();
    if (u != null) emit(AuthState(status: AuthStatus.authenticated, user: u));
  }

  Future<void> login(String email, String password) async {
    emit(const AuthState(loading: true));
    final r = await _repo.login(email, password);
    emit(r.when(
      ok: (u) => AuthState(status: AuthStatus.authenticated, user: u),
      err: (f) => AuthState(error: f.message, errorCode: f.code),
    ));
  }

  /// Sign-up sends a code to the email, so the account stays pending until it is confirmed.
  Future<void> register(RegisterData data) async {
    emit(const AuthState(loading: true));
    final r = await _repo.register(data);
    emit(r.when(
      ok: (o) => o.needsVerification
          ? AuthState(pendingEmail: o.email)
          : AuthState(status: AuthStatus.authenticated, user: o.user),
      err: (f) => AuthState(error: f.message, errorCode: f.code),
    ));
  }

  /// Confirms the sign-up code. On success this is a normal signed-in session.
  Future<void> confirmRegistration(String email, String code) async {
    emit(AuthState(loading: true, pendingEmail: email));
    final r = await _repo.confirmRegistration(email: email, code: code);
    emit(r.when(
      ok: (u) => AuthState(status: AuthStatus.authenticated, user: u),
      err: (f) => AuthState(pendingEmail: email, error: f.message, errorCode: f.code),
    ));
  }

  /// After editing account data: update the user in state so every screen refreshes at once.
  void applyUser(AppUser u) => emit(AuthState(status: AuthStatus.authenticated, user: u));

  Future<void> logout() async {
    await _repo.logout();
    emit(const AuthState());
  }
}
