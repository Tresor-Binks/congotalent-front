// Contrats d'accès aux données, mis en œuvre par api_repositories.dart.

import '../models/models.dart';

/// Erreur métier avec un message affichable tel quel.
class DomainException implements Exception {
  DomainException(this.message);
  final String message;
  @override
  String toString() => message;
}

abstract interface class AuthRepository {
  Future<AppUser> signIn(String email, String password, {bool remember = true});
  Future<AppUser> register({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    required String city,
    required Gender gender,
    required String password,
    String? photo,
  });

  /// Crée le compte entreprise et son profil, actif et non vérifié.
  /// [profile] : ses champs `id` et `ownerId` sont attribués par le dépôt.
  Future<AppUser> registerCompany(Company profile, String password);
  Future<void> signOut();
  Future<bool> emailExists(String email);
  Future<void> changePassword(String current, String next);
  Future<void> deleteAccount(String password);
  Future<void> requestPasswordReset(String email);
  Future<void> resetPassword(String email, String code, String password);
}

abstract interface class PostRepository {
  Future<Post> save(Post post, {bool draft = false});
  Future<void> delete(String postId);
  Future<void> setStatus(String postId, PostStatus status);
  Future<void> addView(String postId);
  Future<void> toggleLike(String postId);
  Future<void> toggleFavorite(String postId);
  Future<void> comment(String postId, String text);
  Future<void> deleteComment(String commentId);
  Future<void> report(String postId, String reason, {String details = ''});
}

abstract interface class ProfileRepository {
  Future<void> saveUser(AppUser user);
  Future<void> saveCompany(Company company);
}

abstract interface class ApplicationRepository {
  Future<JobApplication> apply(String postId, {CvFile? cv, String message = ''});
  Future<void> setStatus(String applicationId, ApplicationStatus status, {String note = ''});
}

abstract interface class NotificationRepository {
  Future<void> markRead(String id);
  Future<void> markAllRead();
  Future<void> remove(String id);
}

abstract interface class AdminRepository {
  /// La suspension exige un motif.
  Future<void> setBlocked(String userId, bool blocked, {String reason = ''});
  Future<void> deleteUser(String userId);
  Future<void> moderate(String postId, PostStatus status, {String reason = ''});
  Future<void> dismissReports(String postId);
  Future<void> removePostAsAdmin(String postId);
  Future<void> verifyCompany(String companyId);
  Future<void> rejectCompany(String companyId, String reason);
  Future<void> setCompanyActive(String companyId, bool active, {String reason = ''});
  Future<void> deleteCompany(String companyId);
  Future<void> saveLists({List<String>? sectors, List<String>? cities, List<String>? contracts});
}
