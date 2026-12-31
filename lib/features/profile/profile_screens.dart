import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/device_services.dart';
import '../../core/theme/lucide.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/avatar.dart';
import '../../core/widgets/illustrations.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/models.dart';
import '../../shared/providers/providers.dart';
import '../../shared/widgets/post_card.dart';
import '../companies/company_screens.dart';

/// Sections professionnelles communes aux profils privé et public.
List<Widget> careerSections(BuildContext context, AppUser u) {
  Widget entries(String title, IconData icon, List<Entry> list) => list.isEmpty
      ? const SizedBox.shrink()
      : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SectionTitle(title),
          CtCard(
            child: Column(children: [
              for (final e in list)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(icon, size: 19, color: context.c.accent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(e.title, style: context.t.titleSmall),
                        Text('${e.place} · ${e.period}', style: context.t.bodySmall),
                        if (e.details.isNotEmpty) Text(e.details, style: context.t.bodyMedium),
                      ]),
                    ),
                  ]),
                ),
            ]),
          ),
        ]);

  Widget tags(String title, List<String> list) => list.isEmpty
      ? const SizedBox.shrink()
      : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SectionTitle(title),
          Wrap(spacing: 8, runSpacing: 8, children: [for (final s in list) Tag(s)]),
        ]);

  return [
    if (u.bio.isNotEmpty) ...[
      const SectionTitle('À propos'),
      Text(u.bio, style: context.t.bodyLarge),
    ],
    tags('Compétences', u.skills),
    entries('Expériences', Lx.briefcase, u.experiences),
    entries('Formations', Lx.graduationCap, u.educations),
    tags('Certifications', u.certifications),
  ];
}

class ProfileHeader extends StatelessWidget {
  const ProfileHeader(this.user, {super.key});
  final AppUser user;

  @override
  Widget build(BuildContext context) => Row(children: [
        Avatar(user, size: 84),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Ribbon(width: 32),
            const SizedBox(height: 8),
            Row(children: [
              Flexible(child: Text(user.fullName, style: context.t.headlineSmall)),
              if (user.verified) const VerifiedMark(size: 18),
            ]),
            if (user.headline.isNotEmpty) Text(user.headline, style: context.t.titleSmall),
            Text(user.city, style: context.t.bodySmall),
          ]),
        ),
      ]);
}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dataProvider);
    final me = data.me;
    final bottom = navClearance + MediaQuery.paddingOf(context).bottom;
    if (me == null) {
      return Scaffold(
        body: Padding(
          padding: EdgeInsets.only(bottom: bottom),
          child: EmptyState(
              icon: Lx.user,
              title: 'Créez votre profil',
              message: 'Présentez vos compétences, postulez et publiez.',
              action: 'Se connecter',
              onAction: () => context.push('/welcome')),
        ),
      );
    }
    final posts = data.postsBy(me.id);
    final received = data.received(me.id).length;

    Widget stat(String value, String label, String route) => Expanded(
          child: CtCard(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
            onTap: () => context.push(route),
            child: Column(children: [
              Text(value, style: context.t.headlineSmall),
              Text(label, textAlign: TextAlign.center, style: context.t.labelSmall),
            ]),
          ),
        );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, 8, 16, bottom),
          children: [
            Row(children: [
              Text('Mon profil', style: context.t.titleLarge),
              const Spacer(),
              CtIconButton(Lx.settings,
                  label: 'Paramètres', onTap: () => context.push('/settings')),
            ]),
            const SizedBox(height: 8),
            ProfileHeader(me),
            const SizedBox(height: 16),
            CtButton('Modifier le profil',
                icon: Lx.pencil,
                kind: ButtonKind.secondary,
                expand: true,
                onPressed: () => context.push('/profile/edit')),
            const SizedBox(height: 14),
            Row(children: [
              stat('${posts.length}', 'Annonces', '/my-posts'),
              const SizedBox(width: 8),
              stat('${data.myApplications.length}', 'Candidatures', '/applications'),
              const SizedBox(width: 8),
              stat('$received', 'Reçues', '/received'),
            ]),
            const SizedBox(height: 14),
            MenuGroup(children: [
              MenuTile(Lx.fileText, 'Mon CV',
                  subtitle: me.cv?.name ?? 'Aucun CV', onTap: () => context.push('/cv')),
              MenuTile(Lx.megaphone, 'Mes annonces', onTap: () => context.push('/my-posts')),
              MenuTile(Lx.send, 'Mes candidatures', onTap: () => context.push('/applications')),
              MenuTile(Lx.inbox, 'Candidatures reçues', onTap: () => context.push('/received')),
            ]),
            ...careerSections(context, me),
            if (posts.isNotEmpty) ...[
              SectionTitle('Publications',
                  action: 'Gérer', onAction: () => context.push('/my-posts')),
              PostList(posts.take(3).toList()),
            ],
          ],
        ),
      ),
    );
  }
}

class PublicProfileScreen extends ConsumerWidget {
  const PublicProfileScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dataProvider);
    final u = data.user(id);
    if (u == null) return const Missing();
    final admin = data.me?.isAdmin ?? false;
    if (u.blocked && !admin) return const Missing();
    // Un compte entreprise est représenté par son profil public.
    final company = data.companyOf(u.id);
    if (company != null) return CompanyScreen(company.id);
    // Profil non public : visible seulement par soi, l'admin ou un recruteur
    // auprès de qui la personne a postulé.
    final candidate = data.db.applications
        .any((a) => a.applicantId == u.id && data.post(a.postId)?.authorId == data.db.sessionUserId);
    final full = u.profileSearchable || admin || candidate || data.db.sessionUserId == u.id;
    final posts =
        data.postsBy(u.id).where((p) => p.status == PostStatus.active).toList();

    return CtPage(
      title: 'Profil',
      bottom: u.phonePublic && data.db.sessionUserId != u.id
          ? CtButton('Appeler',
              icon: Lx.phone, expand: true, onPressed: () => call(context, u.phone))
          : null,
      children: [
        ProfileHeader(u),
        const SizedBox(height: 16),
        if (u.phonePublic || u.emailPublic)
          MenuGroup(children: [
            if (u.phonePublic)
              MenuTile(Lx.phone, u.phone, onTap: () => call(context, u.phone)),
            if (u.emailPublic)
              MenuTile(Lx.mail, u.email,
                  onTap: () => openUri(context, Uri(scheme: 'mailto', path: u.email))),
          ])
        else
          Text('Coordonnées non publiques.', style: context.t.bodySmall),
        if (full)
          ...careerSections(context, u)
        else
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: Text('Cette personne limite la visibilité de son parcours.'),
          ),
        const SectionTitle('Publications'),
        if (posts.isEmpty) Text('Aucune annonce active.', style: context.t.bodySmall),
        PostList(posts),
      ],
    );
  }
}

class CvScreen extends ConsumerWidget {
  const CvScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(dataProvider).me;
    if (me == null) return const Missing();
    final cv = me.cv;

    Future<void> set(CvFile? file, String message) {
      me.cv = file;
      return guard(context, () => ref.read(profilesProvider).saveUser(me), success: message);
    }

    Future<void> import() async {
      final file = await pickCv(context);
      if (file != null) await set(file, 'CV enregistré.');
    }

    return CtPage(title: 'Mon CV', children: [
      if (cv == null)
        EmptyState(
            icon: Lx.fileText,
            title: 'Ajoutez votre CV',
            message: 'Format PDF, 8 Mo maximum. Il est enregistré sur votre compte.',
            action: 'Importer un PDF',
            onAction: import)
      else ...[
        CtCard(
          child: Row(children: [
            Container(
              width: 52,
              height: 64,
              decoration: BoxDecoration(
                  color: context.c.accentSoft, borderRadius: BorderRadius.circular(12)),
              child: Icon(Lx.fileText, color: context.c.accent),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(cv.name, style: context.t.titleMedium),
                Text('PDF · ${fileSize(cv.size)}', style: context.t.bodySmall),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        CtButton('Prévisualiser',
            icon: Lx.eye,
            expand: true,
            onPressed: () => openCv(context, cv)),
        const SizedBox(height: 10),
        CtButton('Remplacer',
            icon: Lx.upload, kind: ButtonKind.secondary, expand: true, onPressed: import),
        const SizedBox(height: 10),
        CtButton('Supprimer', icon: Lx.trash2, kind: ButtonKind.danger, expand: true,
            onPressed: () async {
          final ok = await confirm(context,
              title: 'Supprimer le CV ?',
              message: 'Les candidatures déjà envoyées le conservent.',
              action: 'Supprimer',
              danger: true);
          if (ok) await set(null, 'CV supprimé.');
        }),
      ],
    ]);
  }
}
