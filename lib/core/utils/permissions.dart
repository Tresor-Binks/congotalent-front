// Matrice des permissions. Appliquée par les dépôts (logique métier), le routeur
// et l’interface. Le serveur vérifie les mêmes droits.

import '../../data/models/models.dart';

abstract final class Perm {
  static bool _ok(AppUser? u) => u != null && !u.blocked;

  /// Particulier : offres et demandes. Entreprise : offres uniquement.
  static bool publish(AppUser? u, PostType type) =>
      _ok(u) && (u!.isPersonal || (u.isCompany && type == PostType.offer));

  static bool apply(AppUser? u) => _ok(u) && u!.isPersonal;
  static bool favorite(AppUser? u) => u == null || u.isPersonal;

  /// J'aime, commentaires, signalements.
  static bool interact(AppUser? u) => u == null || !u.isAdmin;

  static bool administrate(AppUser? u) => _ok(u) && u!.isAdmin;

  static String home(AppUser? u) => switch (u?.role) {
        Role.company => '/pro',
        Role.admin => '/admin',
        _ => '/',
      };
}

const _private = [
  '/publish', '/published', '/my-posts', '/profile/edit', '/cv', '/apply',
  '/applications', '/application/', '/received', '/notifications', '/settings/password',
  '/admin', '/pro',
];

/// Pages réservées aux particuliers.
const _personalOnly = [
  '/explore', '/favorites', '/profile', '/apply', '/applications', '/cv', '/my-posts',
  '/publish/request',
];

/// Pages que l'administrateur peut consulter en dehors de son espace.
const _adminShared = [
  '/admin', '/post/', '/user/', '/company/', '/application/', '/notifications',
  '/settings', '/legal', '/splash', '/welcome', '/login',
];

/// Destination imposée par les permissions, ou `null` si la page est autorisée.
String? guardRoute(AppUser? me, String path) {
  if (me == null) return _private.any(path.startsWith) ? '/welcome' : null;
  final home = Perm.home(me);
  if (path.startsWith('/admin') && !me.isAdmin) return home;
  if ((path == '/pro' || path.startsWith('/pro/')) && !me.isCompany) return home;
  if (me.isCompany && (path == '/' || _personalOnly.any(path.startsWith))) return home;
  if (me.isAdmin && !_adminShared.any(path.startsWith)) return home;
  return null;
}
