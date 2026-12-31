import 'dart:async';
import 'dart:convert';

import '../../core/constants/constants.dart' as defaults;
import '../models/models.dart';

/// Stockage clé/valeur minimal. Implémenté avec SharedPreferences dans l'application
/// et en mémoire dans les tests.
abstract interface class KeyValueStore {
  String? read(String key);
  Future<void> write(String key, String value);
}

class MemoryStore implements KeyValueStore {
  final Map<String, String> values = {};
  @override
  String? read(String key) => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

/// Données affichées par l'application : copie en mémoire de ce que le serveur
/// autorise le compte connecté à voir. Rien de tout cela n'est écrit sur
/// l'appareil ; seules les préférences le sont.
class Database {
  Database();

  final List<AppUser> users = [];
  final List<Company> companies = [];
  final List<Post> posts = [];
  final List<Comment> comments = [];
  final List<JobApplication> applications = [];
  final List<AppNotification> notifications = [];

  /// Clés « userId|postId » : un Set garantit un seul like par utilisateur.
  final Set<String> likes = {};
  final Set<String> favorites = {};
  final List<ActivityEvent> activity = [];

  /// Listes modifiables par l'administrateur.
  List<String> sectors = [...defaults.sectors];
  List<String> cities = [...defaults.cities];
  List<String> contracts = [...defaults.contracts];

  String? sessionUserId;

  // Préférences propres à cet appareil.
  final List<String> recentSearches = [];
  bool rememberMe = true;
  bool onboardingDone = false;
  String themeMode = 'light';
  int _sequence = 0;

  /// Remplace les données par l'instantané renvoyé par `GET /sync`.
  void load(Json j) {
    // Tout est décodé avant de remplacer : une réponse illisible ne casse rien.
    final nextUsers = (j['users'] as List).map(AppUser.fromJson).toList();
    final nextCompanies = (j['companies'] as List).map(Company.fromJson).toList();
    final nextPosts = (j['posts'] as List).map(Post.fromJson).toList();
    final nextComments = (j['comments'] as List).map(Comment.fromJson).toList();
    final nextApplications = (j['applications'] as List).map(JobApplication.fromJson).toList();
    final nextNotifications = (j['notifications'] as List).map(AppNotification.fromJson).toList();
    final nextActivity = (j['activity'] as List).map(ActivityEvent.fromJson).toList();
    clear();
    sessionUserId = j['me'] as String?;
    users.addAll(nextUsers);
    companies.addAll(nextCompanies);
    posts.addAll(nextPosts);
    comments.addAll(nextComments);
    applications.addAll(nextApplications);
    notifications.addAll(nextNotifications);
    activity.addAll(nextActivity);
    likes.addAll(List<String>.from(j['likes'] as List));
    favorites.addAll(List<String>.from(j['favorites'] as List));
    sectors = List<String>.from(j['sectors'] as List);
    cities = List<String>.from(j['cities'] as List);
    contracts = List<String>.from(j['contracts'] as List);
  }

  /// Oublie les données du compte (déconnexion).
  void clear() {
    sessionUserId = null;
    users.clear();
    companies.clear();
    posts.clear();
    comments.clear();
    applications.clear();
    notifications.clear();
    activity.clear();
    likes.clear();
    favorites.clear();
  }

  Json preferences() => {
        'recentSearches': recentSearches,
        'rememberMe': rememberMe,
        'onboardingDone': onboardingDone,
        'themeMode': themeMode,
      };

  void restorePreferences(Json j) {
    recentSearches.addAll(List<String>.from(j['recentSearches'] as List? ?? const []));
    rememberMe = j['rememberMe'] as bool? ?? true;
    onboardingDone = j['onboardingDone'] as bool? ?? false;
    themeMode = j['themeMode'] as String? ?? 'light';
  }
}

class LocalDatabase {
  LocalDatabase._(this._store);

  static const _key = 'congotalent.prefs.v3';

  final KeyValueStore _store;
  final Database db = Database();
  final _changes = StreamController<void>.broadcast(sync: true);
  Future<void> _pending = Future.value();

  Stream<void> get changes => _changes.stream;

  static Future<LocalDatabase> open(KeyValueStore store) async {
    final database = LocalDatabase._(store);
    final raw = store.read(_key);
    if (raw != null) {
      try {
        database.db.restorePreferences(jsonDecode(raw) as Json);
      } catch (_) {
        // Préférences illisibles : valeurs par défaut.
      }
    }
    return database;
  }

  /// Identifiant provisoire d'un élément pas encore envoyé au serveur.
  String newId(String prefix) => 'new-$prefix${db._sequence++}';

  /// Notifie l'interface puis enregistre les préférences. Écritures sérialisées.
  Future<void> commit() {
    _changes.add(null);
    final data = jsonEncode(db.preferences());
    return _pending = _pending.then((_) => _store.write(_key, data));
  }
}
