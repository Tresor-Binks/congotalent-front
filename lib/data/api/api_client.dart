// Client HTTP de l'API CongoTalent. Dart pur (package:http) : aucune dépendance Flutter.
// Fonctionne sur téléphone comme dans le navigateur.

import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../repositories/repositories.dart';

/// Conservation du jeton de renouvellement. Dans l'application : coffre sécurisé
/// du téléphone (Keychain / Keystore).
abstract interface class TokenStore {
  Future<String?> read();
  Future<void> write(String? refreshToken);
}

class MemoryTokenStore implements TokenStore {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String? refreshToken) async => value = refreshToken;
}

/// Refus ou panne signalé par le serveur ou le réseau.
class ApiException extends DomainException {
  ApiException(this.status, this.code, super.message);

  /// 0 quand le serveur n'a pas pu être joint.
  final int status;
  final String code;

  bool get offline => status == 0;
}

class ApiClient {
  ApiClient(String baseUrl, this._tokens)
      : baseUrl = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;

  static const _prefix = '/api/v1';

  final String baseUrl;
  final TokenStore _tokens;
  final http.Client _http = http.Client();

  String? _access, _refresh;
  bool _persist = true;
  Future<bool>? _renewing;

  /// Appelé quand le serveur met fin à la session (expiration, suspension).
  void Function(String message)? onSessionLost;

  bool get hasSession => _access != null || _refresh != null;

  /// Relit la session conservée sur l'appareil.
  Future<void> restore() async => _refresh = await _tokens.read();

  Future<void> openSession(Map<String, dynamic> tokens, {bool? persist}) async {
    _persist = persist ?? _persist;
    _access = tokens['accessToken'] as String;
    _refresh = tokens['refreshToken'] as String;
    await _tokens.write(_persist ? _refresh : null);
  }

  Future<void> closeSession() async {
    _access = null;
    _refresh = null;
    await _tokens.write(null);
  }

  /// Adresse complète d'un fichier renvoyé par le serveur (`/api/v1/files/…`).
  String resolve(String path) => '$baseUrl$path';

  Future<dynamic> get(String path) => _call('GET', path);
  Future<dynamic> post(String path, [Object? body]) => _call('POST', path, body: body);
  Future<dynamic> put(String path, [Object? body]) => _call('PUT', path, body: body);
  Future<dynamic> patch(String path, Object body) => _call('PATCH', path, body: body);
  Future<dynamic> delete(String path) => _call('DELETE', path);

  /// Ferme la session côté serveur puis sur l'appareil.
  Future<void> logout() async {
    final token = _refresh;
    try {
      if (token != null) {
        await _send('POST', '$_prefix/auth/logout', json: {'refreshToken': token}, auth: false);
      }
    } on DomainException {
      // Hors ligne : la session est tout de même effacée de l'appareil.
    } finally {
      await closeSession();
    }
  }

  /// Envoie un fichier et renvoie sa fiche (`id`, `url`, …).
  Future<Map<String, dynamic>> upload(String kind, String name, List<int> bytes) async {
    final boundary = 'ct-${Random.secure().nextInt(0x7fffffff)}-${DateTime.now().microsecondsSinceEpoch}';
    final safe = name.replaceAll(RegExp(r'["\r\n\\]'), '_');
    final body = BytesBuilder()
      ..add(utf8.encode('--$boundary\r\n'
          'Content-Disposition: form-data; name="kind"\r\n\r\n$kind\r\n'
          '--$boundary\r\n'
          'Content-Disposition: form-data; name="file"; filename="$safe"\r\n'
          'Content-Type: application/octet-stream\r\n\r\n'))
      ..add(bytes)
      ..add(utf8.encode('\r\n--$boundary--\r\n'));
    final result = await _call('POST', '/files',
        raw: body.takeBytes(), contentType: 'multipart/form-data; boundary=$boundary');
    return result as Map<String, dynamic>;
  }

  /// Télécharge un fichier protégé.
  Future<Uint8List> download(String path) async =>
      await _withRenewal(() => _send('GET', path, binary: true)) as Uint8List;

  Future<dynamic> _call(String method, String path,
          {Object? body, List<int>? raw, String? contentType}) =>
      _withRenewal(() => _send(method, '$_prefix$path', json: body, raw: raw, contentType: contentType));

  Future<dynamic> _withRenewal(Future<dynamic> Function() request) async {
    // Au redémarrage, seul le jeton de renouvellement est connu.
    if (_access == null && _refresh != null) await _renew();
    final used = _access;
    try {
      return await request();
    } on ApiException catch (e) {
      if (used == null) rethrow;
      if (e.status == 401 && (e.code == 'invalid_token' || e.code == 'not_authenticated')) {
        // Une autre requête a pu renouveler le jeton entre-temps.
        if (_access != used || await _renew()) return request();
        rethrow;
      }
      if (e.code == 'account_suspended') await _lose(e.message);
      rethrow;
    }
  }

  /// Un seul renouvellement à la fois : le jeton ne sert qu'une fois.
  Future<bool> _renew() => _renewing ??= () async {
        try {
          final token = _refresh;
          if (token == null) return false;
          final tokens = await _send('POST', '$_prefix/auth/refresh',
              json: {'refreshToken': token}, auth: false);
          await openSession(tokens as Map<String, dynamic>);
          return true;
        } on ApiException catch (e) {
          // Hors ligne ou panne : on garde la session pour réessayer plus tard.
          if (e.status != 401 && e.status != 403) rethrow;
          await _lose(e.code == 'account_suspended'
              ? e.message
              : 'Votre session a expiré. Reconnectez-vous.');
          return false;
        } finally {
          _renewing = null;
        }
      }();

  Future<void> _lose(String message) async {
    await closeSession();
    onSessionLost?.call(message);
  }

  Future<dynamic> _send(String method, String path,
      {Object? json,
      List<int>? raw,
      String? contentType,
      bool auth = true,
      bool binary = false}) async {
    final bytes = raw ?? (json == null ? null : utf8.encode(jsonEncode(json)));
    final limit = Duration(seconds: raw != null || binary ? 120 : 30);
    final int status;
    final Uint8List data;
    try {
      final request = http.Request(method, Uri.parse('$baseUrl$path'));
      request.followRedirects = false;
      request.headers['accept'] = binary ? '*/*' : 'application/json';
      if (auth && _access != null) request.headers['authorization'] = 'Bearer $_access';
      if (bytes != null) {
        request.headers['content-type'] = contentType ?? 'application/json';
        request.bodyBytes = bytes;
      }
      final response = await _http.send(request).timeout(limit);
      status = response.statusCode;
      data = await response.stream.toBytes().timeout(limit);
    } on TimeoutException {
      throw ApiException(0, 'timeout', 'Le serveur met trop de temps à répondre. Réessayez.');
    } catch (_) {
      throw ApiException(0, 'offline', 'Serveur injoignable. Vérifiez votre connexion Internet.');
    }

    if (status >= 200 && status < 300) {
      if (binary) return data;
      return data.isEmpty ? null : jsonDecode(utf8.decode(data));
    }
    var code = 'http_error';
    var message = 'Le serveur a rencontré une erreur ($status).';
    try {
      final error = (jsonDecode(utf8.decode(data)) as Map)['error'] as Map;
      code = error['code'] as String;
      message = error['message'] as String;
      final fields = error['fields'] as Map?;
      if (fields != null && fields.isNotEmpty && !message.contains('${fields.values.first}')) {
        message = '$message ${fields.keys.first} : ${fields.values.first}';
      }
    } catch (_) {
      // Réponse d'un intermédiaire (proxy, hébergeur) : message générique conservé.
    }
    throw ApiException(status, code, message);
  }
}
