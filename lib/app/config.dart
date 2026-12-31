import 'package:flutter/foundation.dart' show kIsWeb;

// Valeurs lues dans le fichier .env à la compilation (voir tool/build.dart).

const _apiUrl = String.fromEnvironment('API_URL');

/// Adresse du serveur. Si API_URL est vide : le site lui-même dans un navigateur,
/// sinon l'ordinateur de développement vu depuis l'émulateur Android.
final String apiUrl = _apiUrl.isNotEmpty ? _apiUrl : (kIsWeb ? Uri.base.origin : 'http://10.0.2.2:8000');

/// Autorise HTTP dans une version « release », pour un essai en réseau local seulement.
const allowHttp = bool.fromEnvironment('ALLOW_HTTP');

/// Adresse de contact affichée pour un mot de passe oublié.
const supportEmail = String.fromEnvironment('SUPPORT_EMAIL');
