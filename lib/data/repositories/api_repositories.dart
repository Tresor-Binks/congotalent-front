// Dépôts reliés à l'API CongoTalent. Toutes les règles (droits, validations,
// notifications) sont appliquées par le serveur.

import 'dart:async';
import 'dart:convert';

import '../api/api_client.dart';
import '../local_storage/file_bytes_web.dart' if (dart.library.io) '../local_storage/file_bytes_io.dart';
import '../local_storage/local_database.dart';
import '../models/models.dart';
import 'repositories.dart';

/// Une valeur d'image ou de fichier qui désigne un fichier déjà sur le serveur.
bool isRemoteFile(String value) => value.startsWith('/api/');

String _fileId(String url) => url.split('/').last;

/// Maintient le cache `Database` à l'image du serveur.
class Remote {
  Remote(this.api, this.local) {
    api.onSessionLost = (message) {
      notice = message;
      _forget();
    };
  }

  final ApiClient api;
  final LocalDatabase local;
  Database get db => local.db;

  Json _snapshot = const {};
  String _fingerprint = '';
  Future<void>? _queued;
  Future<void> _running = Future.value();

  /// Vrai dès qu'un premier chargement a réussi.
  bool loaded = false;

  /// Message à montrer une fois (session expirée, envoi partiel…).
  String? notice;

  String? takeNotice() {
    final message = notice;
    notice = null;
    return message;
  }

  /// Abonnement aux notifications de ce navigateur, une fois connu.
  Map<String, String>? subscription;
  String? _deviceOwner;

  /// Clé publique du serveur pour s'abonner ; chaîne vide si le push n'est pas configuré.
  Future<String?> pushKey() async {
    try {
      return (await api.get('/push/public-key') as Json)['publicKey'] as String;
    } on ApiException catch (e) {
      // Panne passagère : on redemandera.
      return e.code == 'push_unavailable' ? '' : null;
    }
  }

  /// Rattache l'appareil au compte connecté.
  Future<void> registerDevice() async {
    final device = subscription;
    final user = db.sessionUserId;
    final key = '$user|${device?['endpoint']}';
    if (device == null || user == null || _deviceOwner == key) return;
    try {
      await api.post('/devices', device);
      _deviceOwner = key;
    } on DomainException {
      // Nouvel essai à la prochaine actualisation.
    }
  }

  Future<void> unregisterDevice() async {
    final endpoint = subscription?['endpoint'];
    _deviceOwner = null;
    if (endpoint == null) return;
    try {
      await api.post('/devices/remove', {'endpoint': endpoint});
    } on DomainException {
      // L'abonnement est aussi détruit dans le navigateur.
    }
  }

  /// Recharge les données. Les demandes simultanées sont regroupées.
  Future<void> sync() => _queued ??= () {
        final next = _running.then((_) {
          _queued = null;
          return _fetch();
        });
        _running = next.then((_) {}, onError: (_) {});
        return next;
      }();

  Future<void> _fetch() async {
    Json data;
    try {
      data = await api.get('/sync') as Json;
    } on ApiException {
      // Session fermée par le serveur : on recharge en visiteur.
      if (api.hasSession || db.sessionUserId != null || notice == null) rethrow;
      data = await api.get('/sync') as Json;
    }
    loaded = true;
    final fingerprint = jsonEncode(data);
    if (fingerprint == _fingerprint) return;
    db.load(data);
    _snapshot = data;
    _fingerprint = fingerprint;
    await local.commit();
  }

  /// Actualisation en arrière-plan : une panne passagère est ignorée.
  Future<void> refresh() async {
    try {
      await sync();
    } catch (_) {}
  }

  void _forget() {
    db.clear();
    _snapshot = const {};
    _fingerprint = '';
    local.commit();
  }

  /// Annule les modifications faites localement et pas acceptées par le serveur.
  void _rollback() {
    if (_snapshot.isNotEmpty) db.load(_snapshot);
    _fingerprint = '';
    local.commit();
  }

  /// Envoie une modification puis recharge les données.
  Future<T> change<T>(Future<T> Function() action) async {
    try {
      final result = await action();
      _fingerprint = '';
      await refresh();
      return result;
    } catch (_) {
      _rollback();
      await refresh();
      rethrow;
    }
  }

  /// Petite action affichée tout de suite, annulée si le serveur la refuse.
  Future<void> instant(void Function() apply, Future<Object?> Function() action) async {
    apply();
    _fingerprint = '';
    await local.commit();
    try {
      await action();
    } catch (_) {
      _rollback();
      await refresh();
      rethrow;
    }
  }

  Json? _find(String list, String? id) {
    for (final item in (_snapshot[list] as List? ?? const [])) {
      if ((item as Json)['id'] == id) return item;
    }
    return null;
  }

  AppUser get me {
    final user = db.users.where((u) => u.id == db.sessionUserId).firstOrNull;
    if (user == null) throw DomainException('Connectez-vous pour continuer.');
    return user;
  }

  /// Envoie un fichier choisi sur le téléphone et renvoie son identifiant.
  Future<String> sendFile(String kind, CvFile file) async {
    final path = file.path;
    final bytes = path == null ? null : await readLocalFile(path);
    if (bytes == null) {
      throw DomainException('Fichier introuvable sur cet appareil. Importez-le de nouveau.');
    }
    final sent = await api.upload(kind, file.name, bytes);
    return sent['id'] as String;
  }

  /// Envoie, remplace ou retire une image (photo, logo, couverture).
  Future<void> syncImage(String kind, String? before, String? after) async {
    if (before == after) return;
    if (after == null) {
      await api.delete('/files/${_fileId(before!)}');
    } else if (!isRemoteFile(after)) {
      final bytes = base64Decode(after);
      final png = bytes.length > 4 && bytes[0] == 0x89 && bytes[1] == 0x50;
      await api.upload(kind, '$kind.${png ? 'png' : 'jpg'}', bytes);
    }
  }
}

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this.remote);
  final Remote remote;
  ApiClient get api => remote.api;

  Future<AppUser> _enter(Object session, {required bool remember}) async {
    remote.db.rememberMe = remember;
    await api.openSession(session as Json, persist: remember);
    await remote.local.commit();
    remote._fingerprint = '';
    await remote.sync();
    return remote.me;
  }

  @override
  Future<AppUser> signIn(String email, String password, {bool remember = true}) async {
    final session = await api.post('/auth/login', {'email': email.trim(), 'password': password});
    return _enter(session as Object, remember: remember);
  }

  @override
  Future<AppUser> register({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    required String city,
    required Gender gender,
    required String password,
    String? photo,
  }) async {
    final session = await api.post('/auth/register/personal', {
      'firstName': firstName.trim(),
      'lastName': lastName.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'city': city,
      'gender': gender.name,
      'password': password,
    });
    await api.openSession(session as Json, persist: true);
    // Le compte existe désormais : un envoi raté ne doit pas faire croire l'inverse.
    try {
      await remote.syncImage('photo', null, photo);
    } on DomainException {
      remote.notice = 'Compte créé. La photo n’a pas pu être envoyée : ajoutez-la depuis le profil.';
    }
    return _enter(session, remember: true);
  }

  @override
  Future<AppUser> registerCompany(Company profile, String password) async {
    final session = await api.post('/auth/register/company', {
      ..._companyFields(profile.toJson()),
      'password': password,
    });
    await api.openSession(session as Json, persist: true);
    try {
      await remote.syncImage('logo', null, profile.logo);
      await remote.syncImage('cover', null, profile.cover);
      for (final document in profile.documents) {
        await remote.sendFile('verification', document);
      }
    } on DomainException {
      remote.notice =
          'Compte créé. Certains fichiers n’ont pas été envoyés : ajoutez-les depuis votre espace.';
    }
    return _enter(session, remember: true);
  }

  @override
  Future<void> signOut() async {
    await remote.unregisterDevice();
    await api.logout();
    remote._forget();
    await remote.refresh();
  }

  @override
  Future<bool> emailExists(String email) async {
    final result = await api.post('/auth/email-available', {'email': email.trim()}) as Json;
    return result['available'] != true;
  }

  @override
  Future<void> changePassword(String current, String next) async {
    final tokens =
        await api.post('/auth/password', {'currentPassword': current, 'newPassword': next});
    await api.openSession(tokens as Json);
  }

  @override
  Future<void> requestPasswordReset(String email) =>
      api.post('/auth/forgot-password', {'email': email.trim()});

  @override
  Future<void> resetPassword(String email, String code, String password) => api.post(
      '/auth/reset-password',
      {'email': email.trim(), 'code': code.trim(), 'password': password});

  @override
  Future<void> deleteAccount(String password) async {
    await api.post('/auth/delete-account', {'password': password});
    await api.closeSession();
    remote._forget();
    await remote.refresh();
  }
}

const _companyKeys = [
  'name', 'legalName', 'email', 'phone', 'sector', 'city', 'address', 'legalForm', 'rccm', 'niu',
  'representative', 'representativeRole', 'description', 'presentation', 'missions', 'size',
  'website', 'socials',
];

Json _companyFields(Json company) => {for (final k in _companyKeys) k: company[k]};

const _profileKeys = [
  'gender', 'firstName', 'lastName', 'phone', 'city', 'headline', 'bio', 'skills', 'certifications',
  'experiences', 'educations', 'phonePublic', 'emailPublic', 'profileSearchable',
];

/// Ne garde que les champs modifiés depuis le dernier chargement.
Json _changes(Iterable<String> keys, Json before, Json after) => {
      for (final k in keys)
        if (jsonEncode(before[k]) != jsonEncode(after[k])) k: after[k],
    };

class ApiProfileRepository implements ProfileRepository {
  ApiProfileRepository(this.remote);
  final Remote remote;

  @override
  Future<void> saveUser(AppUser user) {
    final before = remote._find('users', user.id);
    if (before == null) throw DomainException('Connectez-vous pour continuer.');
    final after = user.toJson();
    final cv = user.cv;
    return remote.change(() async {
      if (user.isPersonal) {
        final fields = _changes(_profileKeys, before, after);
        if (fields.isNotEmpty) await remote.api.patch('/users/me', fields);
        await remote.syncImage('photo', before['photo'] as String?, user.photo);
        final oldCv = (before['cv'] as Json?)?['path'] as String?;
        if (cv?.path != oldCv) {
          if (cv == null) {
            await remote.api.delete('/files/${_fileId(oldCv!)}');
          } else if (!isRemoteFile(cv.path ?? '')) {
            await remote.sendFile('cv', cv);
          }
        }
      }
      final prefs = _changes(
          user.notificationPrefs.keys, before['notificationPrefs'] as Json, user.notificationPrefs);
      if (prefs.isNotEmpty && !user.isAdmin) {
        await remote.api.put('/users/me/notification-preferences', {'preferences': prefs});
      }
    });
  }

  @override
  Future<void> saveCompany(Company company) {
    final before = remote._find('companies', company.id);
    if (before == null) throw DomainException('Profil d’entreprise introuvable.');
    return remote.change(() async {
      final fields = _changes(_companyKeys, before, company.toJson());
      if (fields.isNotEmpty) await remote.api.patch('/companies/me', fields);
      await remote.syncImage('logo', before['logo'] as String?, company.logo);
      await remote.syncImage('cover', before['cover'] as String?, company.cover);
      final kept = company.documents.map((d) => d.path).toSet();
      for (final old in before['documents'] as List) {
        final path = (old as Json)['path'] as String;
        if (!kept.contains(path)) await remote.api.delete('/files/${_fileId(path)}');
      }
      for (final document in company.documents) {
        if (!isRemoteFile(document.path ?? '')) {
          await remote.sendFile('verification', document);
        }
      }
    });
  }
}

class ApiPostRepository implements PostRepository {
  ApiPostRepository(this.remote);
  final Remote remote;
  ApiClient get api => remote.api;
  Database get db => remote.db;

  static String? _day(DateTime? d) => d == null
      ? null
      : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  Future<Post> save(Post post, {bool draft = false}) {
    final before = remote._find('posts', post.id);
    return remote.change(() async {
      final cv = post.cv;
      String? cvId;
      if (!post.isOffer && cv != null) {
        cvId = isRemoteFile(cv.path ?? '')
            ? _fileId(cv.path!)
            : await remote.sendFile('attachment', cv);
      }
      final json = post.toJson();
      final body = <String, dynamic>{
        for (final k in const [
          'title', 'description', 'sector', 'city', 'location', 'contract', 'experience',
          'salaryMin', 'salaryMax', 'skills', 'qualifications', 'responsibilities', 'benefits',
          'contact', 'positions', 'studyLevel', 'background', 'education', 'mobility',
          'availability',
        ])
          k: json[k],
        'deadline': _day(post.deadline),
        if (cvId != null) 'cvFileId': int.parse(cvId),
      };
      final saved = (before == null
          ? await api.post('/posts', {...body, 'type': post.type.name, 'draft': draft})
          : await api.put('/posts/${post.id}',
              {...body, 'publish': !draft && before['status'] == 'draft'})) as Json;
      final id = saved['id'] as String;
      await remote.refresh();
      return db.posts.where((p) => p.id == id).firstOrNull ??
          Post.fromJson(post.toJson()..['id'] = id);
    });
  }

  @override
  Future<void> delete(String postId) => remote.change(() => api.delete('/posts/$postId'));

  @override
  Future<void> setStatus(String postId, PostStatus status) =>
      remote.change(() => api.patch('/posts/$postId/status', {'status': status.name}));

  @override
  Future<void> addView(String postId) async {
    final post = db.posts.where((p) => p.id == postId).firstOrNull;
    if (post == null || post.authorId == db.sessionUserId) return;
    try {
      await api.post('/posts/$postId/view');
      post.views++;
      await remote.local.commit();
    } on DomainException {
      // Une consultation non comptée n'a pas à déranger le lecteur.
    }
  }

  @override
  Future<void> toggleLike(String postId) {
    final key = '${remote.me.id}|$postId';
    final liked = db.likes.contains(key);
    return remote.instant(
        () => liked ? db.likes.remove(key) : db.likes.add(key),
        () => liked ? api.delete('/posts/$postId/like') : api.put('/posts/$postId/like'));
  }

  @override
  Future<void> toggleFavorite(String postId) {
    final key = '${remote.me.id}|$postId';
    final saved = db.favorites.contains(key);
    return remote.instant(
        () => saved ? db.favorites.remove(key) : db.favorites.add(key),
        () => saved ? api.delete('/posts/$postId/favorite') : api.put('/posts/$postId/favorite'));
  }

  @override
  Future<void> comment(String postId, String text) =>
      remote.change(() => api.post('/posts/$postId/comments', {'text': text.trim()}));

  @override
  Future<void> deleteComment(String commentId) =>
      remote.change(() => api.delete('/comments/$commentId'));

  @override
  Future<void> report(String postId, String reason, {String details = ''}) => remote.change(
      () => api.post('/posts/$postId/reports', {'reason': reason, 'details': details.trim()}));
}

class ApiApplicationRepository implements ApplicationRepository {
  ApiApplicationRepository(this.remote);
  final Remote remote;

  @override
  Future<JobApplication> apply(String postId, {CvFile? cv, String message = ''}) =>
      remote.change(() async {
        String? cvId;
        if (cv != null) {
          cvId = isRemoteFile(cv.path ?? '')
              ? _fileId(cv.path!)
              : await remote.sendFile('attachment', cv);
        }
        final sent = await remote.api.post('/posts/$postId/applications', {
          'message': message.trim(),
          if (cvId != null) 'cvFileId': int.parse(cvId),
        }) as Json;
        final id = sent['id'] as String;
        await remote.refresh();
        return remote.db.applications.where((a) => a.id == id).firstOrNull ??
            JobApplication(
                id: id,
                postId: postId,
                applicantId: remote.me.id,
                cv: cv,
                message: message.trim(),
                history: [StatusEvent(ApplicationStatus.pending, DateTime.now())]);
      });

  @override
  Future<void> setStatus(String applicationId, ApplicationStatus status, {String note = ''}) =>
      remote.change(() => remote.api.patch(
          '/applications/$applicationId/status', {'status': status.name, 'note': note.trim()}));
}

class ApiNotificationRepository implements NotificationRepository {
  ApiNotificationRepository(this.remote);
  final Remote remote;

  @override
  Future<void> markRead(String id) => remote.instant(() {
        for (final n in remote.db.notifications.where((n) => n.id == id)) {
          n.read = true;
        }
      }, () => remote.api.post('/notifications/$id/read'));

  @override
  Future<void> markAllRead() => remote.instant(() {
        for (final n in remote.db.notifications) {
          n.read = true;
        }
      }, () => remote.api.post('/notifications/read-all'));

  @override
  Future<void> remove(String id) => remote.instant(
      () => remote.db.notifications.removeWhere((n) => n.id == id),
      () => remote.api.delete('/notifications/$id'));
}

class ApiAdminRepository implements AdminRepository {
  ApiAdminRepository(this.remote);
  final Remote remote;
  ApiClient get api => remote.api;

  Future<void> _post(String path, [Object? body]) =>
      remote.change(() => api.post('/admin$path', body));
  Future<void> _delete(String path) => remote.change(() => api.delete('/admin$path'));

  String _ownerOf(String companyId) =>
      (remote.db.companies.where((c) => c.id == companyId).firstOrNull ??
              (throw DomainException('Entreprise introuvable.')))
          .ownerId;

  @override
  Future<void> setBlocked(String userId, bool blocked, {String reason = ''}) => blocked
      ? _post('/users/$userId/suspend', {'reason': reason.trim()})
      : _post('/users/$userId/reactivate');

  @override
  Future<void> deleteUser(String userId) => _delete('/users/$userId');

  @override
  Future<void> moderate(String postId, PostStatus status, {String reason = ''}) =>
      status == PostStatus.hidden
          ? _post('/posts/$postId/hide', {'reason': reason.trim()})
          : _post('/posts/$postId/restore');

  @override
  Future<void> dismissReports(String postId) => _post('/posts/$postId/dismiss-reports');

  @override
  Future<void> removePostAsAdmin(String postId) => _delete('/posts/$postId');

  @override
  Future<void> verifyCompany(String companyId) => _post('/companies/$companyId/verify');

  @override
  Future<void> rejectCompany(String companyId, String reason) =>
      _post('/companies/$companyId/reject', {'reason': reason.trim()});

  @override
  Future<void> setCompanyActive(String companyId, bool active, {String reason = ''}) =>
      setBlocked(_ownerOf(companyId), !active, reason: reason);

  @override
  Future<void> deleteCompany(String companyId) => deleteUser(_ownerOf(companyId));

  @override
  Future<void> saveLists({List<String>? sectors, List<String>? cities, List<String>? contracts}) =>
      remote.change(() async {
        final lists = {'sector': sectors, 'city': cities, 'contract': contracts};
        for (final MapEntry(:key, :value) in lists.entries) {
          if (value != null) await api.put('/admin/reference/$key', {'values': value});
        }
      });
}
