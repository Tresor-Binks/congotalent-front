// Modèles métier. Dart pur (aucune dépendance Flutter) : réutilisables tels quels
// avec une future API FastAPI.

typedef Json = Map<String, dynamic>;

List<String> _strings(dynamic v) => v == null ? <String>[] : List<String>.from(v as List);
/// Le serveur envoie des dates UTC ; l'application affiche l'heure du téléphone.
DateTime _date(dynamic v) => DateTime.parse(v as String).toLocal();

enum PostType { offer, request }

enum PostStatus { draft, active, closed, hidden }

enum Role { personal, company, admin }

enum Verification { unverified, verified, rejected }

enum ApplicationStatus { pending, review, interview, rejected, accepted }

enum NotificationType {
  application, status, interaction, comment, info, offer, verification, moderation, admin
}

enum NotificationCategory { application, offer, activity, account }

extension PostStatusLabel on PostStatus {
  String get label => const [
        'Brouillon', 'Active', 'Clôturée', 'Masquée'
      ][index];
}

extension RoleLabel on Role {
  String get label => const ['Particulier', 'Entreprise', 'Administrateur'][index];
}

extension VerificationLabel on Verification {
  String get label =>
      const ['Non vérifiée', 'Entreprise vérifiée', 'Vérification refusée'][index];
}

extension ApplicationStatusLabel on ApplicationStatus {
  String get label => const [
        'En attente de traitement',
        'Étude du dossier',
        'Entretien planifié',
        'Candidature rejetée',
        "Offre d'emploi acceptée",
      ][index];
}

class CvFile {
  CvFile({required this.name, required this.size, this.path});
  final String name;
  final int size;

  /// Adresse du fichier sur le serveur (`/api/…`) ou chemin local avant envoi.
  final String? path;

  Json toJson() => {'name': name, 'size': size, 'path': path};
  static CvFile? fromJson(dynamic j) =>
      j == null ? null : CvFile(name: j['name'], size: j['size'], path: j['path']);
}

/// Une expérience professionnelle ou une formation.
class Entry {
  Entry({required this.title, required this.place, required this.period, this.details = ''});
  final String title;
  final String place;
  final String period;
  final String details;

  Json toJson() => {'title': title, 'place': place, 'period': period, 'details': details};
  static Entry fromJson(dynamic j) => Entry(
      title: j['title'], place: j['place'], period: j['period'], details: j['details'] ?? '');
}

List<Entry> _entries(dynamic v) => v == null ? <Entry>[] : (v as List).map(Entry.fromJson).toList();

/// Sexe déclaré par un particulier ; sert notamment à dessiner son avatar.
enum Gender {
  male,
  female;

  String get label => const ['Homme', 'Femme'][index];
  static Gender? fromLabel(String? label) =>
      values.where((g) => g.label == label).firstOrNull;
}

class AppUser {
  AppUser({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.city,
    required this.passwordDigest,
    required this.createdAt,
    this.headline = '',
    this.bio = '',
    List<String>? skills,
    List<Entry>? experiences,
    List<Entry>? educations,
    List<String>? certifications,
    this.gender,
    this.photo,
    this.cv,
    this.phonePublic = false,
    this.emailPublic = false,
    this.profileSearchable = true,
    this.verified = false,
    this.role = Role.personal,
    this.blocked = false,
    Map<String, bool>? notificationPrefs,
  })  : skills = skills ?? [],
        experiences = experiences ?? [],
        educations = educations ?? [],
        certifications = certifications ?? [],
        notificationPrefs = notificationPrefs ?? {};

  final String id;
  String firstName, lastName, email, phone, city, passwordDigest, headline, bio;
  List<String> skills, certifications;
  List<Entry> experiences, educations;

  /// Adresse sur le serveur, ou image en base64 avant envoi. Sinon avatar illustré.
  String? photo;
  CvFile? cv;
  Gender? gender;
  bool phonePublic, emailPublic, profileSearchable, verified, blocked;
  final Role role;
  bool get isAdmin => role == Role.admin;
  bool get isCompany => role == Role.company;
  bool get isPersonal => role == Role.personal;
  Map<String, bool> notificationPrefs;
  final DateTime createdAt;

  String get fullName => '$firstName $lastName';
  bool wants(NotificationType t) => notificationPrefs[t.name] ?? true;

  Json toJson() => {
        'id': id,
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'phone': phone,
        'city': city,
        'passwordDigest': passwordDigest,
        'createdAt': createdAt.toIso8601String(),
        'headline': headline,
        'bio': bio,
        'skills': skills,
        'experiences': experiences.map((e) => e.toJson()).toList(),
        'educations': educations.map((e) => e.toJson()).toList(),
        'certifications': certifications,
        'gender': gender?.name,
        'photo': photo,
        'cv': cv?.toJson(),
        'phonePublic': phonePublic,
        'emailPublic': emailPublic,
        'profileSearchable': profileSearchable,
        'verified': verified,
        'role': role.name,
        'blocked': blocked,
        'notificationPrefs': notificationPrefs,
      };

  static AppUser fromJson(dynamic j) => AppUser(
        id: j['id'],
        firstName: j['firstName'],
        lastName: j['lastName'],
        email: j['email'],
        phone: j['phone'],
        city: j['city'],
        passwordDigest: j['passwordDigest'],
        createdAt: _date(j['createdAt']),
        headline: j['headline'] ?? '',
        bio: j['bio'] ?? '',
        skills: _strings(j['skills']),
        experiences: _entries(j['experiences']),
        educations: _entries(j['educations']),
        certifications: _strings(j['certifications']),
        gender: Gender.values.asNameMap()[j['gender']],
        photo: j['photo'],
        cv: CvFile.fromJson(j['cv']),
        phonePublic: j['phonePublic'] ?? false,
        emailPublic: j['emailPublic'] ?? false,
        profileSearchable: j['profileSearchable'] ?? true,
        verified: j['verified'] ?? false,
        role: Role.values.byName(j['role'] ?? 'personal'),
        blocked: j['blocked'] ?? false,
        notificationPrefs: Map<String, bool>.from(j['notificationPrefs'] ?? {}),
      );
}

class Company {
  Company({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.sector,
    required this.city,
    required this.createdAt,
    this.legalName = '',
    this.email = '',
    this.phone = '',
    this.address = '',
    this.legalForm = '',
    this.rccm = '',
    this.niu = '',
    this.representative = '',
    this.representativeRole = '',
    this.description = '',
    this.presentation = '',
    this.missions = '',
    this.size = '1 à 10 employés',
    this.website = '',
    this.socials = '',
    this.logo,
    this.cover,
    this.verification = Verification.unverified,
    this.rejectionReason = '',
    this.isActive = true,
    List<CvFile>? documents,
  }) : documents = documents ?? [];

  final String id;
  final String ownerId;

  /// Nom commercial.
  String name;
  String legalName, email, phone, sector, city, address, legalForm, rccm, niu;
  String representative, representativeRole, description, presentation, missions;
  String size, website, socials, rejectionReason;
  String? logo, cover;
  Verification verification;
  bool isActive;

  /// Justificatifs du dossier de vérification.
  List<CvFile> documents;
  final DateTime createdAt;

  bool get verified => verification == Verification.verified;

  Json toJson() => {
        'id': id, 'ownerId': ownerId, 'name': name, 'legalName': legalName, 'email': email,
        'phone': phone, 'sector': sector, 'city': city, 'address': address,
        'legalForm': legalForm, 'rccm': rccm, 'niu': niu, 'representative': representative,
        'representativeRole': representativeRole, 'description': description,
        'presentation': presentation, 'missions': missions, 'size': size, 'website': website,
        'socials': socials, 'logo': logo, 'cover': cover, 'verification': verification.name,
        'rejectionReason': rejectionReason, 'isActive': isActive,
        'documents': documents.map((d) => d.toJson()).toList(),
        'createdAt': createdAt.toIso8601String(),
      };

  static Company fromJson(dynamic j) => Company(
        id: j['id'], ownerId: j['ownerId'], name: j['name'], legalName: j['legalName'],
        email: j['email'], phone: j['phone'], sector: j['sector'], city: j['city'],
        address: j['address'], legalForm: j['legalForm'], rccm: j['rccm'], niu: j['niu'],
        representative: j['representative'], representativeRole: j['representativeRole'],
        description: j['description'], presentation: j['presentation'],
        missions: j['missions'], size: j['size'], website: j['website'], socials: j['socials'],
        logo: j['logo'], cover: j['cover'],
        verification: Verification.values.byName(j['verification']),
        rejectionReason: j['rejectionReason'], isActive: j['isActive'],
        documents: (j['documents'] as List).map((d) => CvFile.fromJson(d)!).toList(),
        createdAt: _date(j['createdAt']),
      );
}

class Report {
  Report({required this.userId, required this.reason, required this.at, this.details = ''});
  final String userId, reason, details;
  final DateTime at;
  Json toJson() =>
      {'userId': userId, 'reason': reason, 'details': details, 'at': at.toIso8601String()};
  static Report fromJson(dynamic j) => Report(
      userId: j['userId'], reason: j['reason'], details: j['details'], at: _date(j['at']));
}

/// Ligne du journal d'activité.
class ActivityEvent {
  ActivityEvent(
      {required this.id,
      required this.at,
      required this.type,
      required this.userId,
      required this.description,
      required this.category});
  final String id, type, userId, description, category;
  final DateTime at;
  Json toJson() => {
        'id': id, 'at': at.toIso8601String(), 'type': type, 'userId': userId,
        'description': description, 'category': category,
      };
  static ActivityEvent fromJson(dynamic j) => ActivityEvent(
      id: j['id'], at: _date(j['at']), type: j['type'], userId: j['userId'],
      description: j['description'], category: j['category']);
}

/// Offre ou demande d'emploi. Les champs propres à l'un des deux types sont vides
/// pour l'autre.
class Post {
  Post({
    required this.id,
    required this.type,
    required this.authorId,
    required this.title,
    required this.description,
    required this.sector,
    required this.city,
    required this.contract,
    required this.experience,
    required this.createdAt,
    this.companyId,
    this.employerName = '',
    this.location = '',
    this.salaryMin,
    this.salaryMax,
    this.views = 0,
    this.status = PostStatus.active,
    List<String>? skills,
    this.qualifications = '',
    this.responsibilities = '',
    this.benefits = '',
    this.deadline,
    this.contact = '',
    this.background = '',
    this.education = '',
    this.mobility = '',
    this.availability = '',
    this.cv,
    this.positions = 1,
    this.studyLevel = '',
    this.moderationReason = '',
    List<Report>? reports,
  })  : skills = skills ?? [],
        reports = reports ?? [];

  final String id;
  final PostType type;
  final String authorId;
  String? companyId;
  String title, description, sector, city, location, contract, experience, employerName;
  String qualifications, responsibilities, benefits, contact, background, education;
  String mobility, availability;
  int? salaryMin, salaryMax;
  int views;
  PostStatus status;
  List<String> skills;

  List<Report> reports;
  int positions;
  String studyLevel, moderationReason;
  DateTime? deadline;
  CvFile? cv;
  final DateTime createdAt;

  bool get isOffer => type == PostType.offer;

  Json toJson() => {
        'id': id,
        'type': type.name,
        'authorId': authorId,
        'companyId': companyId,
        'employerName': employerName,
        'title': title,
        'description': description,
        'sector': sector,
        'city': city,
        'location': location,
        'contract': contract,
        'experience': experience,
        'salaryMin': salaryMin,
        'salaryMax': salaryMax,
        'views': views,
        'status': status.name,
        'skills': skills,
        'reports': reports.map((r) => r.toJson()).toList(),
        'positions': positions,
        'studyLevel': studyLevel,
        'moderationReason': moderationReason,
        'qualifications': qualifications,
        'responsibilities': responsibilities,
        'benefits': benefits,
        'deadline': deadline?.toIso8601String(),
        'contact': contact,
        'background': background,
        'education': education,
        'mobility': mobility,
        'availability': availability,
        'cv': cv?.toJson(),
        'createdAt': createdAt.toIso8601String(),
      };

  static Post fromJson(dynamic j) => Post(
        id: j['id'],
        type: PostType.values.byName(j['type']),
        authorId: j['authorId'],
        companyId: j['companyId'],
        employerName: j['employerName'],
        title: j['title'],
        description: j['description'],
        sector: j['sector'],
        city: j['city'],
        location: j['location'],
        contract: j['contract'],
        experience: j['experience'],
        salaryMin: j['salaryMin'],
        salaryMax: j['salaryMax'],
        views: j['views'],
        status: PostStatus.values.byName(j['status']),
        skills: _strings(j['skills']),
        reports: (j['reports'] as List).map(Report.fromJson).toList(),
        positions: j['positions'],
        studyLevel: j['studyLevel'],
        moderationReason: j['moderationReason'],
        qualifications: j['qualifications'],
        responsibilities: j['responsibilities'],
        benefits: j['benefits'],
        deadline: j['deadline'] == null ? null : _date(j['deadline']),
        contact: j['contact'],
        background: j['background'],
        education: j['education'],
        mobility: j['mobility'],
        availability: j['availability'],
        cv: CvFile.fromJson(j['cv']),
        createdAt: _date(j['createdAt']),
      );
}

class Comment {
  Comment(
      {required this.id,
      required this.postId,
      required this.authorId,
      required this.text,
      required this.createdAt});
  final String id, postId, authorId, text;
  final DateTime createdAt;

  Json toJson() => {
        'id': id,
        'postId': postId,
        'authorId': authorId,
        'text': text,
        'createdAt': createdAt.toIso8601String()
      };
  static Comment fromJson(dynamic j) => Comment(
      id: j['id'],
      postId: j['postId'],
      authorId: j['authorId'],
      text: j['text'],
      createdAt: _date(j['createdAt']));
}

class StatusEvent {
  StatusEvent(this.status, this.at, [this.note = '']);
  final ApplicationStatus status;
  final DateTime at;
  final String note;

  Json toJson() => {'status': status.name, 'at': at.toIso8601String(), 'note': note};
  static StatusEvent fromJson(dynamic j) =>
      StatusEvent(ApplicationStatus.values.byName(j['status']), _date(j['at']), j['note'] ?? '');
}

class JobApplication {
  JobApplication(
      {required this.id,
      required this.postId,
      required this.applicantId,
      required this.history,
      this.message = '',
      this.cv});
  final String id, postId, applicantId, message;
  final CvFile? cv;
  final List<StatusEvent> history;

  ApplicationStatus get status => history.last.status;
  DateTime get createdAt => history.first.at;

  Json toJson() => {
        'id': id,
        'postId': postId,
        'applicantId': applicantId,
        'message': message,
        'cv': cv?.toJson(),
        'history': history.map((e) => e.toJson()).toList(),
      };
  static JobApplication fromJson(dynamic j) => JobApplication(
        id: j['id'],
        postId: j['postId'],
        applicantId: j['applicantId'],
        message: j['message'],
        cv: CvFile.fromJson(j['cv']),
        history: (j['history'] as List).map(StatusEvent.fromJson).toList(),
      );
}

class AppNotification {
  AppNotification(
      {required this.id,
      required this.userId,
      required this.role,
      required this.type,
      required this.title,
      required this.body,
      required this.createdAt,
      this.route,
      this.actorId,
      this.postId,
      this.status,
      this.read = false});
  final String id, userId, title, body;

  /// Élément concerné : page à ouvrir, auteur de l'événement, publication, statut.
  final String? route, actorId, postId;
  final ApplicationStatus? status;
  final Role role;
  final NotificationType type;
  final DateTime createdAt;
  bool read;

  NotificationCategory get category => switch (type) {
        NotificationType.application || NotificationType.status => NotificationCategory.application,
        NotificationType.offer || NotificationType.moderation => NotificationCategory.offer,
        NotificationType.interaction || NotificationType.comment => NotificationCategory.activity,
        NotificationType.info ||
        NotificationType.verification ||
        NotificationType.admin =>
          NotificationCategory.account,
      };

  Json toJson() => {
        'id': id, 'userId': userId, 'role': role.name, 'type': type.name, 'title': title,
        'body': body, 'createdAt': createdAt.toIso8601String(), 'route': route,
        'actorId': actorId, 'postId': postId, 'status': status?.name, 'read': read,
      };

  static AppNotification fromJson(dynamic j) => AppNotification(
        id: j['id'], userId: j['userId'], role: Role.values.byName(j['role']),
        type: NotificationType.values.byName(j['type']), title: j['title'], body: j['body'],
        createdAt: _date(j['createdAt']), route: j['route'], actorId: j['actorId'],
        postId: j['postId'],
        status: j['status'] == null ? null : ApplicationStatus.values.byName(j['status']),
        read: j['read'],
      );
}
