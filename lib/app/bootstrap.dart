import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/api/api_client.dart';
import '../data/local_storage/local_database.dart';
import '../data/repositories/api_repositories.dart';
import '../shared/providers/providers.dart';
import 'app.dart';
import 'config.dart';
import 'secure_token_store.dart';

class PrefsStore implements KeyValueStore {
  PrefsStore(this.prefs);
  final SharedPreferences prefs;
  @override
  String? read(String key) => prefs.getString(key);
  @override
  Future<void> write(String key, String value) async => prefs.setString(key, value);
}

Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  // Une version distribuée ne doit jamais envoyer de mot de passe en clair.
  if (kReleaseMode && !apiUrl.startsWith('https://') && !allowHttp) {
    runApp(const MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Text(
                'Application mal configurée : indiquez l’adresse HTTPS du serveur '
                '(API_URL=https://…) dans le fichier .env puis recompilez.',
                textAlign: TextAlign.center),
          ),
        ),
      ),
    ));
    return;
  }

  final store = PrefsStore(await SharedPreferences.getInstance());
  final database = await LocalDatabase.open(store);
  final api = ApiClient(apiUrl, SecureTokenStore());
  // « Se souvenir de moi » décoché : aucune session n'a été conservée.
  await api.restore();
  runApp(ProviderScope(
    overrides: [remoteProvider.overrideWithValue(Remote(api, database))],
    child: const CongoTalentApp(),
  ));
}
