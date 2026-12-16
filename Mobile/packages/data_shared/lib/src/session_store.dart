import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Where the session token is kept between runs.
abstract interface class SessionStore {
  Future<String?> read();
  Future<void> save(String token);
  Future<void> clear();
}

/// Secure storage: Keystore/Keychain on mobile, and WebCrypto + localStorage on web.
class SecureSessionStore implements SessionStore {
  const SecureSessionStore();

  static const _key = 'zabbat.session.token';
  // Version 11 uses AES-GCM + RSA key wrapping on Android by default,
  // and WebCrypto + localStorage on web.
  static const _storage = FlutterSecureStorage();

  @override
  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(String token) async {
    try {
      await _storage.write(key: _key, value: token);
    } catch (_) {
      // If secure storage is unavailable, the app continues with an in-memory session.
    }
  }

  @override
  Future<void> clear() async {
    try {
      await _storage.delete(key: _key);
    } catch (_) {}
  }
}

/// In-memory storage - for tests only.
class MemorySessionStore implements SessionStore {
  MemorySessionStore([this._token]);
  String? _token;

  @override
  Future<String?> read() async => _token;

  @override
  Future<void> save(String token) async => _token = token;

  @override
  Future<void> clear() async => _token = null;
}
