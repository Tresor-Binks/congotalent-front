// Parcours de validation du cahier des charges, sur la couche données (Dart pur).
import 'package:congotalent/core/utils/permissions.dart';
import 'package:congotalent/core/utils/post_search.dart';
import 'package:congotalent/core/utils/resume_pdf.dart';
import 'package:congotalent/core/utils/stats.dart';
import 'package:congotalent/data/demo_data/seed.dart';
import 'package:congotalent/data/local_storage/local_database.dart';
import 'package:congotalent/data/models/models.dart';
import 'package:congotalent/data/repositories/local_repositories.dart';
import 'package:congotalent/data/repositories/repositories.dart';

void _check(bool ok, String what) {
  if (!ok) throw StateError('Échec : $what');
}

Future<void> _refused(Future<Object?> Function() action, String what) async {
  try {
    await action();
  } on DomainException {
    return;
  }
  throw StateError('Aurait dû être refusé : $what');
}

Post _post(LocalDatabase local, String authorId, String title,
        {PostType type = PostType.offer}) =>
    Post(
        id: local.newId('o'),
        type: type,
        authorId: authorId,
        title: title,
        description: 'd',
        sector: 'Industrie',
        city: 'Pointe-Noire',
        contract: 'CDI',
        experience: 'Débutant',
        createdAt: DateTime.now());

/// Trois espaces : permissions, synchronisation, vérification et notifications.
Future<void> runRolesScenario() async {
  final store = MemoryStore();
  var local = await LocalDatabase.open(store, seedDatabase);
  var db = local.db;
  final auth = LocalAuthRepository(local);
  final posts = LocalPostRepository(local);
  final apps = LocalApplicationRepository(local);
  final admin = LocalAdminRepository(local);
  final notes = LocalNotificationRepository(local);
  Post byId(String id) => db.posts.firstWhere((p) => p.id == id);

  // Données de départ cohérentes avec les rôles.
  for (final p in db.posts) {
    final author = db.users.firstWhere((u) => u.id == p.authorId);
    _check(!author.isAdmin, 'aucune annonce d’administrateur');
    _check(!author.isCompany || (p.isOffer && p.companyId != null), 'entreprise : offres seules');
    _check(author.isCompany || p.companyId == null, 'particulier : jamais une entreprise');
  }
  _check(
      db.applications.every((a) => db.users.firstWhere((u) => u.id == a.applicantId).isPersonal),
      'seuls des particuliers postulent');
  _check(db.applications.every((a) => !a.createdAt.isBefore(byId(a.postId).createdAt)),
      'candidature après publication');
  for (final email in [
    'demo@congotalent.demo',
    'employeur@congotalent.demo',
    'entreprise@congotalent.demo',
    'attente@congotalent.demo',
    'refusee@congotalent.demo',
  ]) {
    await auth.signIn(email, demoPassword);
    await auth.signOut();
  }

  // Entreprise : offres uniquement, jamais de candidature.
  final boss = await auth.signIn('entreprise@congotalent.demo', demoPassword);
  await _refused(
      () => posts.save(_post(local, boss.id, 'Demande', type: PostType.request)),
      'demande par une entreprise');
  await _refused(() => apps.apply('o2'), 'candidature d’une entreprise');
  await _refused(() => posts.toggleFavorite('o2'), 'favori entreprise');
  await _refused(() => admin.verifyCompany('e7'), 'vérification par une entreprise');
  final draft = await posts.save(_post(local, boss.id, 'Brouillon'), draft: true);
  _check(draft.status == PostStatus.draft, 'brouillon');
  final offer = await posts.save(_post(local, boss.id, 'Technicien de maintenance'));
  _check(offer.status == PostStatus.active && offer.companyId == 'e1', 'offre publiée');
  await auth.signOut();

  // Le particulier postule ; l'entreprise change le statut ; il le voit.
  final me = await auth.signIn('demo@congotalent.demo', demoPassword);
  await _refused(() => apps.apply(draft.id), 'postuler à un brouillon');
  final sent = await apps.apply(offer.id, cv: me.cv, message: 'Disponible');
  await auth.signOut();
  await auth.signIn('entreprise@congotalent.demo', demoPassword);
  final received = db.notifications.firstWhere(
      (n) => n.userId == boss.id && n.route == '/application/${sent.id}');
  _check(received.role == Role.company && received.postId == offer.id, 'destinataire');
  await notes.markRead(received.id);
  _check(received.read, 'notification lue');
  await apps.setStatus(sent.id, ApplicationStatus.review);
  await auth.signOut();
  await auth.signIn('demo@congotalent.demo', demoPassword);
  _check(
      db.notifications.any((n) =>
          n.userId == me.id && n.status == ApplicationStatus.review && n.postId == offer.id),
      'statut « Étude du dossier » reçu');
  _check(db.activity.any((e) => e.type == 'Changement de statut'), 'journal');
  await auth.signOut();

  // Offre personnelle : un autre particulier postule, l'auteur traite.
  final employer = await auth.signIn('employeur@congotalent.demo', demoPassword);
  final guard = await posts.save(_post(local, employer.id, 'Gardien'));
  _check(guard.companyId == null && guard.employerName == employer.fullName, 'offre personnelle');
  await auth.signOut();
  await auth.signIn('demo@congotalent.demo', demoPassword);
  final other = await apps.apply(guard.id);
  await auth.signOut();
  await auth.signIn('employeur@congotalent.demo', demoPassword);
  await apps.setStatus(other.id, ApplicationStatus.accepted);
  await auth.signOut();

  // Nouvelle entreprise : en attente, validée, badge et offres en ligne.
  final created = await auth.registerCompany(
      Company(
          id: '',
          ownerId: '',
          name: 'Test SARL',
          email: 'rh@test.cg',
          phone: '+242 06 111 11 11',
          sector: 'Industrie',
          city: 'Oyo',
          representative: 'Awa Test',
          createdAt: DateTime.now()),
      'Essai123!');
  final company = db.companies.firstWhere((c) => c.ownerId == created.id);
  _check(created.isCompany && company.verification == Verification.pending, 'en attente');
  final waiting = await posts.save(_post(local, created.id, 'Soudeur'));
  _check(waiting.status == PostStatus.pending, 'offre en attente de validation');
  await auth.signOut();
  await auth.signIn('admin@congotalent.demo', adminPassword);
  _check(
      db.notifications
          .any((n) => n.role == Role.admin && n.route == '/admin/company/${company.id}'),
      'administrateur prévenu');
  await _refused(() => posts.save(_post(local, 'u2', 'x')), 'publication par l’administrateur');
  await _refused(() => apps.apply('o1'), 'candidature de l’administrateur');
  await admin.verifyCompany(company.id);
  _check(company.verified && byId(waiting.id).status == PostStatus.active, 'validation');

  // Refus avec motif, suspension, modération et suppression.
  await _refused(() async => admin.rejectCompany('e7', ' '), 'refus sans motif');
  await admin.rejectCompany('e7', 'Document illisible');
  await admin.setCompanyActive('e1', false);
  await auth.signOut();
  await _refused(
      () => auth.signIn('entreprise@congotalent.demo', demoPassword), 'entreprise suspendue');
  await auth.signIn('demo@congotalent.demo', demoPassword);
  await _refused(() => apps.apply('o17'), 'offre d’une entreprise suspendue');
  await posts.report(waiting.id, 'Offre suspecte', details: 'À vérifier');
  await _refused(() => posts.report(waiting.id, 'Autre motif'), 'double signalement');
  await auth.signOut();
  await auth.signIn('admin@congotalent.demo', adminPassword);
  await admin.moderate(waiting.id, PostStatus.hidden, reason: 'Signalement fondé');
  _check(
      db.notifications.any((n) => n.userId == created.id && n.body.contains('Signalement fondé')),
      'motif transmis');
  await admin.deleteCompany(company.id);
  _check(!db.posts.any((p) => p.authorId == created.id), 'suppression en cascade');
  await admin.setCompanyActive('e1', true);
  await admin.saveLists(cities: [...db.cities, 'Impfondo']);

  // Persistance après redémarrage.
  local = await LocalDatabase.open(store, seedDatabase);
  db = local.db;
  _check(db.cities.contains('Impfondo'), 'villes conservées');
  _check(db.companies.firstWhere((c) => c.id == 'e7').rejectionReason == 'Document illisible',
      'motif conservé');
  _check(db.applications.any((a) => a.id == sent.id), 'candidature conservée');
  _check(db.activity.isNotEmpty, 'journal conservé');

  // Redirections et pages interdites.
  AppUser user(String id) => db.users.firstWhere((u) => u.id == id);
  final adminUser = user('u2'), person = user('u1'), pro = db.users.firstWhere((u) => u.isCompany);
  _check(guardRoute(adminUser, '/') == '/admin', 'accueil administrateur');
  _check(guardRoute(pro, '/') == '/pro', 'accueil entreprise');
  _check(guardRoute(person, '/') == null, 'accueil particulier');
  for (final path in ['/apply/o1', '/publish/request', '/applications', '/admin', '/favorites']) {
    _check(guardRoute(pro, path) == '/pro', 'entreprise bloquée sur $path');
  }
  for (final path in ['/admin', '/admin/users', '/pro', '/pro/edit']) {
    _check(guardRoute(person, path) == '/', 'particulier bloqué sur $path');
    _check(guardRoute(null, path) == '/welcome', 'visiteur bloqué sur $path');
  }
  _check(guardRoute(pro, '/publish/offer') == null, 'offre entreprise');
  _check(guardRoute(pro, '/post/o1') == null, 'consultation');
  _check(guardRoute(adminUser, '/publish/offer') == '/admin', 'administrateur sans publication');

  // Outils.
  _check(series([DateTime.now()], 7).fold(0, (a, b) => a + b.$2) == 1, 'série');
  _check(series(db.users.map((u) => u.createdAt), null).fold(0, (a, b) => a + b.$2) > 20,
      'série complète');
  _check(String.fromCharCodes(buildPdf(resumeLines(person)).take(8)) == '%PDF-1.4', 'PDF');
}

Future<void> runScenario() async {
  final store = MemoryStore();
  var local = await LocalDatabase.open(store, seedDatabase);
  var db = local.db;

  final offers = db.posts.where((p) => p.isOffer).length;
  _check(db.users.length >= 20, '20 utilisateurs');
  _check(db.companies.length >= 8, '8 entreprises');
  _check(offers >= 20, '20 offres');
  _check(db.posts.length - offers >= 15, '15 demandes');
  _check(db.comments.length >= 30, '30 commentaires');
  _check(db.likes.length >= 40, 'likes');
  _check(db.applications.length >= 10, '10 candidatures');
  _check(db.notifications.length >= 10, '10 notifications');
  _check(db.favorites.length >= 5, 'favoris');
  final userIds = db.users.map((u) => u.id).toSet();
  final postIds = db.posts.map((p) => p.id).toSet();
  _check(db.posts.every((p) => userIds.contains(p.authorId)), 'auteurs cohérents');
  _check(db.comments.every((c) => postIds.contains(c.postId)), 'commentaires cohérents');
  _check(
      db.applications.every((a) =>
          userIds.contains(a.applicantId) &&
          db.posts.firstWhere((p) => p.id == a.postId).authorId != a.applicantId),
      'candidatures cohérentes');
  _check(db.companies.every((c) => userIds.contains(c.ownerId)), 'entreprises cohérentes');
  _check(db.users.where((u) => u.isAdmin).length == 1, 'un seul administrateur');

  var auth = LocalAuthRepository(local);
  var posts = LocalPostRepository(local);
  var apps = LocalApplicationRepository(local);

  // 1-4 : inscription puis connexion.
  final me = await auth.register(
      firstName: 'Test',
      lastName: 'Essai',
      email: 'Test@Exemple.cg',
      phone: '+242 06 000 00 00',
      city: 'Pointe-Noire',
      password: 'Essai123!');
  await auth.signOut();
  await _refused(() => auth.signIn('test@exemple.cg', 'faux'), 'mauvais mot de passe');
  await auth.signIn('test@exemple.cg', 'Essai123!');
  await _refused(
      () => auth.register(
          firstName: 'a',
          lastName: 'b',
          email: 'test@exemple.cg',
          phone: '1',
          city: 'Oyo',
          password: 'x'),
      'doublon');

  // 5-8 : recherche et filtres cumulés.
  const filter = PostFilter(
      query: 'maintenance industrielle',
      type: PostType.offer,
      city: 'Pointe-Noire',
      contract: 'CDI',
      salaryMin: 500000,
      maxAgeDays: 7);
  final found = db.posts.where(filter.matches).toList();
  _check(found.length == 1 && found.single.id == 'o1', 'filtres : ${found.map((p) => p.id)}');
  _check(!const PostFilter(salaryMin: 800000).matches(found.single), 'salaire minimum');

  // 9-11 : favori, like unique, commentaire, candidature avec CV.
  await posts.toggleFavorite('o1');
  final before = db.likes.where((k) => k.endsWith('|o1')).length;
  await posts.toggleLike('o1');
  _check(db.likes.where((k) => k.endsWith('|o1')).length == before + 1, 'like');
  await posts.toggleLike('o1');
  _check(db.likes.where((k) => k.endsWith('|o1')).length == before, 'retrait du like');
  await posts.toggleLike('o1');
  await posts.comment('o1', 'Bonjour, je suis intéressé.');
  final mine = db.comments.last;
  final sent = await apps.apply('o1', cv: CvFile(name: 'cv.pdf', size: 1000), message: 'Motivé');
  await _refused(() => apps.apply('o1'), 'double candidature');

  // 12-13.
  _check(db.applications.where((a) => a.applicantId == me.id).length == 1, 'mes candidatures');
  await auth.signOut();
  await _refused(() => posts.toggleLike('o1'), 'action sans session');

  // 14-17 : l'entreprise publie, consulte et change le statut.
  final boss = await auth.signIn('entreprise@congotalent.demo', demoPassword);
  await _refused(() => posts.deleteComment(mine.id), 'supprimer le commentaire d’autrui');
  await posts.save(Post(
      id: local.newId('o'),
      type: PostType.offer,
      authorId: boss.id,
      title: 'Offre de test',
      description: 'd',
      sector: 'Industrie',
      city: 'Oyo',
      contract: 'CDD',
      experience: 'Débutant',
      createdAt: DateTime.now()));
  final offerId = db.posts.last.id;
  _check(db.notifications.any((n) => n.userId == boss.id && n.route == '/application/${sent.id}'),
      'notification de candidature reçue');
  await apps.setStatus(sent.id, ApplicationStatus.interview, note: 'Lundi');
  await posts.setStatus(offerId, PostStatus.closed);
  await posts.setStatus(offerId, PostStatus.active);
  await auth.signOut();

  // 18-19 : le candidat voit le nouveau statut.
  await auth.signIn('test@exemple.cg', 'Essai123!');
  _check(db.applications.firstWhere((a) => a.id == sent.id).status == ApplicationStatus.interview,
      'statut synchronisé');
  _check(db.notifications.any((n) => n.userId == me.id && n.type == NotificationType.status),
      'notification de statut');
  await posts.deleteComment(mine.id);
  final admin = LocalAdminRepository(local);
  await _refused(() => admin.moderate(offerId, PostStatus.hidden), 'modération par un membre');
  await auth.signOut();

  // 20-22 : administration et paramètres.
  await auth.signIn('admin@congotalent.demo', adminPassword);
  await admin.moderate(offerId, PostStatus.hidden);
  await admin.setBlocked(me.id, true);
  await auth.signOut();
  await _refused(() => auth.signIn('test@exemple.cg', 'Essai123!'), 'compte bloqué');
  await auth.signIn('admin@congotalent.demo', adminPassword);
  await admin.setBlocked(me.id, false);
  await admin.removePostAsAdmin('o20');
  await admin.deleteUser('u12');
  _check(!db.posts.any((p) => p.authorId == 'u12'), 'suppression en cascade');
  db.themeMode = 'dark';
  await local.commit();

  // 23-24 : redémarrage.
  local = await LocalDatabase.open(store, seedDatabase);
  db = local.db;
  _check(db.sessionUserId == 'u2', 'session conservée');
  _check(db.themeMode == 'dark', 'thème conservé');
  _check(db.users.any((u) => u.id == me.id), 'compte conservé');
  _check(db.favorites.contains('${me.id}|o1'), 'favori conservé');
  _check(db.likes.contains('${me.id}|o1'), 'like conservé');
  _check(db.applications.any((a) => a.id == sent.id && a.status == ApplicationStatus.interview),
      'candidature conservée');
  _check(db.posts.any((p) => p.id == offerId && p.status == PostStatus.hidden), 'modération');

  // « Se souvenir de moi » décoché.
  await LocalAuthRepository(local).signIn('test@exemple.cg', 'Essai123!', remember: false);
  local = await LocalDatabase.open(store, seedDatabase);
  _check(local.db.sessionUserId == null, 'session non mémorisée');

  await local.reset();
  _check(!local.db.users.any((u) => u.id == me.id), 'réinitialisation');
}
