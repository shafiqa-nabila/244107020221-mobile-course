import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Abstraksi penyimpanan token agar implementasi produksi dan pengujian terpisah.
abstract interface class TokenStore {
  Future<void> save(String access, String refresh);
  Future<String?> readAccess();
  Future<String?> readRefresh();
  Future<void> clear();
}

/// Implementasi penyimpanan token terenkripsi untuk perangkat produksi.
class SecureTokenStore implements TokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  final FlutterSecureStorage _storage;
  static const _accessKey = 'campus_access_token';
  static const _refreshKey = 'campus_refresh_token';

  @override
  Future<void> save(String access, String refresh) async {
    if (access.trim().isEmpty || refresh.trim().isEmpty) {
      throw ArgumentError('Access dan refresh token tidak boleh kosong');
    }
    await _storage.write(key: _accessKey, value: access);
    await _storage.write(key: _refreshKey, value: refresh);
  }

  @override
  Future<String?> readAccess() => _storage.read(key: _accessKey);

  @override
  Future<String?> readRefresh() => _storage.read(key: _refreshKey);

  @override
  Future<void> clear() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }
}

/// Implementasi palsu in-memory untuk pengujian unit & widget deterministik.
class FakeTokenStore implements TokenStore {
  String? _access;
  String? _refresh;
  bool shouldFailOnRead = false;

  @override
  Future<void> save(String access, String refresh) async {
    if (access.trim().isEmpty || refresh.trim().isEmpty) {
      throw ArgumentError('Access dan refresh token tidak boleh kosong');
    }
    _access = access;
    _refresh = refresh;
  }

  @override
  Future<String?> readAccess() async {
    if (shouldFailOnRead) {
      throw StateError('Secure storage read error');
    }
    return _access;
  }

  @override
  Future<String?> readRefresh() async {
    if (shouldFailOnRead) {
      throw StateError('Secure storage read error');
    }
    return _refresh;
  }

  @override
  Future<void> clear() async {
    _access = null;
    _refresh = null;
  }
}
