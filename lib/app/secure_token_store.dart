import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../data/api/api_client.dart';

/// Jeton de renouvellement conservé dans le Keystore (Android) ou le Keychain (iOS).
class SecureTokenStore implements TokenStore {
  static const _key = 'congotalent.refresh';
  final _storage = const FlutterSecureStorage();

  @override
  Future<String?> read() async {
    try {
      return await _storage.read(key: _key);
    } catch (_) {
      // Coffre illisible (restauration sur un autre téléphone) : on repart déconnecté.
      return null;
    }
  }

  @override
  Future<void> write(String? refreshToken) async {
    try {
      refreshToken == null
          ? await _storage.delete(key: _key)
          : await _storage.write(key: _key, value: refreshToken);
    } catch (_) {
      // La session reste valable jusqu'à la fermeture de l'application.
    }
  }
}
