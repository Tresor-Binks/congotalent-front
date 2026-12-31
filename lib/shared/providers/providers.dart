import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/local_storage/local_database.dart';
import '../../data/models/models.dart';
import '../../data/repositories/api_repositories.dart';
import '../../data/repositories/repositories.dart';

/// Liaison avec le serveur, fournie au démarrage par `bootstrap()`.
final remoteProvider = Provider<Remote>((ref) => throw UnimplementedError());
final databaseProvider = Provider<LocalDatabase>((ref) => ref.watch(remoteProvider).local);

final authProvider = Provider<AuthRepository>((r) => ApiAuthRepository(r.watch(remoteProvider)));
final postsProvider = Provider<PostRepository>((r) => ApiPostRepository(r.watch(remoteProvider)));
final profilesProvider =
    Provider<ProfileRepository>((r) => ApiProfileRepository(r.watch(remoteProvider)));
final applicationsProvider =
    Provider<ApplicationRepository>((r) => ApiApplicationRepository(r.watch(remoteProvider)));
final notificationsProvider =
    Provider<NotificationRepository>((r) => ApiNotificationRepository(r.watch(remoteProvider)));
final adminProvider =
    Provider<AdminRepository>((r) => ApiAdminRepository(r.watch(remoteProvider)));

/// Vue en lecture des données. Une nouvelle instance est émise à chaque
/// modification, ce qui reconstruit les écrans qui l'observent.
class Snapshot {
  Snapshot(this.db);
  final Database db;

  AppUser? get me => user(db.sessionUserId);
  AppUser? user(String? id) => db.users.where((u) => u.id == id).firstOrNull;
  Post? post(String? id) => db.posts.where((p) => p.id == id).firstOrNull;
  Company? company(String? id) => db.companies.where((c) => c.id == id).firstOrNull;
  Company? companyOf(String? userId) =>
      db.companies.where((c) => c.ownerId == userId).firstOrNull;
  Company? get myCompany => companyOf(db.sessionUserId);

  /// Nom affiché d'un compte : entreprise ou personne.
  String nameOf(String? userId) =>
      companyOf(userId)?.name ?? user(userId)?.fullName ?? 'Compte supprimé';

  /// L'auteur est visible publiquement (ni bloqué, ni suspendu).
  bool online(String userId) =>
      !(user(userId)?.blocked ?? true) && (companyOf(userId)?.isActive ?? true);

  /// Candidatures reçues sur les publications du compte.
  List<JobApplication> received(String? userId) =>
      db.applications.where((a) => post(a.postId)?.authorId == userId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  JobApplication? application(String? id) => db.applications.where((a) => a.id == id).firstOrNull;

  /// Publications visibles publiquement, les plus récentes en premier.
  List<Post> feed([PostType? type]) => db.posts
      .where((p) =>
          p.status == PostStatus.active &&
          (type == null || p.type == type) &&
          online(p.authorId))
      .toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<Post> postsBy(String userId) => db.posts.where((p) => p.authorId == userId).toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  int likes(String postId) => db.likes.where((k) => k.endsWith('|$postId')).length;
  bool liked(String postId) => db.likes.contains('${db.sessionUserId}|$postId');
  bool favorite(String postId) => db.favorites.contains('${db.sessionUserId}|$postId');

  List<Comment> comments(String postId) => db.comments.where((c) => c.postId == postId).toList()
    ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

  List<AppNotification> get myNotifications =>
      db.notifications.where((n) => n.userId == db.sessionUserId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  int get unread => myNotifications.where((n) => !n.read).length;

  List<JobApplication> get myApplications => db.applications
      .where((a) => a.applicantId == db.sessionUserId)
      .toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  List<JobApplication> applicationsFor(String postId) =>
      db.applications.where((a) => a.postId == postId).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  bool hasApplied(String postId) => db.applications
      .any((a) => a.postId == postId && a.applicantId == db.sessionUserId);

  String authorName(Post p) =>
      p.isOffer && p.employerName.isNotEmpty ? p.employerName : user(p.authorId)?.fullName ?? '';
}

class SnapshotNotifier extends Notifier<Snapshot> {
  @override
  Snapshot build() {
    final local = ref.watch(databaseProvider);
    final sub = local.changes.listen((_) => state = Snapshot(local.db));
    ref.onDispose(sub.cancel);
    return Snapshot(local.db);
  }
}

final dataProvider = NotifierProvider<SnapshotNotifier, Snapshot>(SnapshotNotifier.new);

final themeModeProvider = Provider<ThemeMode>((ref) =>
    ref.watch(dataProvider).db.themeMode == 'dark' ? ThemeMode.dark : ThemeMode.light);
