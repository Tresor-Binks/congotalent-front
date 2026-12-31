// Particuliers, entreprises, modération, journal et paramètres.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/device_services.dart';
import '../../core/theme/lucide.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/post_search.dart' show fold;
import '../../core/widgets/avatar.dart';
import '../../core/widgets/forms.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/models.dart';
import '../../shared/providers/providers.dart';
import '../../shared/widgets/status.dart';
import '../applications/applications_screens.dart';
import '../company_space/pro_screens.dart';
import 'admin_screen.dart';
import 'moderation.dart';

class _Search extends StatelessWidget {
  const _Search(this.hint, this.onChanged);
  final String hint;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => TextField(
        onChanged: onChanged,
        decoration:
            InputDecoration(hintText: hint, prefixIcon: const Icon(Lx.search, size: 20)),
      );
}

Widget _empty() => const EmptyState(
    icon: Lx.searchX, title: 'Aucun résultat', message: 'Modifiez la recherche ou les filtres.');

/// Ligne compacte de liste : visuel, deux textes et menu.
Widget _row(BuildContext context,
        {required Widget leading,
        required String title,
        required String subtitle,
        required VoidCallback onTap,
        Widget? badge,
        Widget? menu}) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: CtCard(
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
        onTap: onTap,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          leading,
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: context.t.titleSmall),
              Text(subtitle, style: context.t.bodySmall),
              if (badge != null) ...[const SizedBox(height: 8), badge],
            ]),
          ),
          menu ?? const Icon(Lx.chevronRight, size: 18),
        ]),
      ),
    );

Future<void> _deleteUser(BuildContext context, WidgetRef ref, String userId, String name,
    Future<void> Function() action) async {
  final ok = await confirm(context,
      title: 'Supprimer $name ?',
      message: 'Publications, candidatures et messages associés seront effacés.',
      action: 'Supprimer',
      danger: true);
  if (ok && context.mounted) await guard(context, action, success: 'Compte supprimé.');
}

class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});
  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersState();
}

class _AdminUsersState extends ConsumerState<AdminUsersScreen> {
  String _query = '';
  String? _city;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    final q = fold(_query);
    final users = data.db.users
        .where((u) =>
            u.isPersonal &&
            (_city == null || u.city == _city) &&
            fold('${u.fullName} ${u.email} ${u.headline}').contains(q))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return AdminScaffold(path: '/admin/users', children: [
      _Search('Nom, e-mail, métier', (x) => setState(() => _query = x)),
      const SizedBox(height: 10),
      CtDropdown(
          label: 'Ville',
          optional: true,
          options: data.db.cities,
          value: _city,
          onChanged: (x) => setState(() => _city = x)),
      const SizedBox(height: 14),
      Text('${users.length} compte(s)', style: context.t.labelSmall),
      const SizedBox(height: 8),
      if (users.isEmpty) _empty(),
      for (final u in users)
        _row(context,
            leading: Avatar(u, size: 42),
            title: u.fullName,
            subtitle: '${u.city} · inscrit le ${dateLabel(u.createdAt)}',
            badge: u.blocked ? Tag('Bloqué', color: context.c.danger) : null,
            onTap: () => context.push('/admin/user/${u.id}')),
    ]);
  }
}

class AdminUserScreen extends ConsumerWidget {
  const AdminUserScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dataProvider);
    final u = data.user(id);
    if (u == null) return const Missing();
    final company = data.companyOf(id);
    if (company != null) return AdminCompanyScreen(company.id);
    final posts = data.postsBy(id);
    final apps = data.db.applications.where((a) => a.applicantId == id).toList();
    final repo = ref.read(adminProvider);

    return CtPage(
      title: 'Compte personnel',
      bottom: Row(children: [
        Expanded(
            child: CtButton(u.blocked ? 'Débloquer' : 'Bloquer',
                icon: u.blocked ? Lx.circleCheck : Lx.lock,
                kind: ButtonKind.secondary,
                expand: true,
                onPressed: () async {
                  var reason = '';
                  if (!u.blocked) {
                    final given = await askReason(context, 'Bloquer ce compte', 'Bloquer');
                    if (given == null || !context.mounted) return;
                    reason = given;
                  }
                  await guard(context, () => repo.setBlocked(id, !u.blocked, reason: reason),
                      success: u.blocked ? 'Compte débloqué.' : 'Compte bloqué.');
                })),
        const SizedBox(width: 10),
        Expanded(
            child: CtButton('Supprimer',
                icon: Lx.trash2,
                kind: ButtonKind.danger,
                expand: true,
                onPressed: () async {
                  final router = GoRouter.of(context);
                  await _deleteUser(context, ref, id, u.fullName, () => repo.deleteUser(id));
                  if (data.db.users.every((x) => x.id != id) && router.canPop()) router.pop();
                })),
      ]),
      children: [
        Row(children: [
          Avatar(u, size: 64),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(u.fullName, style: context.t.headlineSmall),
              Text('${u.email}\n${u.phone} · ${u.city}', style: context.t.bodySmall),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        CtButton('Voir le profil',
            kind: ButtonKind.ghost, onPressed: () => context.push('/user/$id')),
        SectionTitle('Publications (${posts.length})'),
        for (final p in posts)
          _row(context,
              leading: Icon(p.isOffer ? Lx.megaphone : Lx.briefcase),
              title: p.title,
              subtitle: '${p.isOffer ? 'Offre' : 'Demande'} · ${p.city}',
              badge: PostStatusTag(p.status),
              onTap: () => context.push('/post/${p.id}')),
        SectionTitle('Candidatures (${apps.length})'),
        for (final a in apps)
          _row(context,
              leading: const Icon(Lx.send),
              title: data.post(a.postId)?.title ?? '',
              subtitle: dateLabel(a.createdAt),
              badge: StatusBadge(a.status),
              onTap: () => context.push('/application/${a.id}')),
      ],
    );
  }
}

class AdminCompaniesScreen extends ConsumerStatefulWidget {
  const AdminCompaniesScreen({super.key});
  @override
  ConsumerState<AdminCompaniesScreen> createState() => _AdminCompaniesState();
}

class _AdminCompaniesState extends ConsumerState<AdminCompaniesScreen> {
  String _query = '';
  String? _sector, _city;
  int _status = 0;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    final q = fold(_query);
    final list = data.db.companies
        .where((c) =>
            (_status == 0 || c.verification == Verification.values[_status - 1]) &&
            (_sector == null || c.sector == _sector) &&
            (_city == null || c.city == _city) &&
            fold('${c.name} ${c.legalName} ${c.email} ${c.rccm}').contains(q))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return AdminScaffold(path: '/admin/companies', children: [
      _Search('Nom, e-mail, RCCM', (x) => setState(() => _query = x)),
      const SizedBox(height: 10),
      FilterBar(
          labels: const ['Toutes', 'Non vérifiées', 'Vérifiées', 'Refusées'],
          index: _status,
          onChanged: (i) => setState(() => _status = i)),
      const SizedBox(height: 10),
      CtDropdown(
          label: 'Secteur',
          optional: true,
          options: data.db.sectors,
          value: _sector,
          onChanged: (x) => setState(() => _sector = x)),
      const SizedBox(height: 10),
      CtDropdown(
          label: 'Ville',
          optional: true,
          options: data.db.cities,
          value: _city,
          onChanged: (x) => setState(() => _city = x)),
      const SizedBox(height: 14),
      if (list.isEmpty) _empty(),
      for (final c in list)
        _row(context,
            leading: CompanyMark(c, size: 46),
            title: c.name,
            subtitle: '${c.sector} · ${c.city}',
            badge: VerificationTag(c),
            onTap: () => context.push('/admin/company/${c.id}')),
    ]);
  }
}

class AdminCompanyScreen extends ConsumerWidget {
  const AdminCompanyScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dataProvider);
    final c = data.company(id);
    if (c == null) return const Missing();
    final repo = ref.read(adminProvider);
    final offers = data.postsBy(c.ownerId);
    final info = [
      ('Dénomination sociale', c.legalName),
      ('Forme juridique', c.legalForm),
      ('RCCM', c.rccm),
      ('NIU', c.niu),
      ('Responsable légal', '${c.representative} · ${c.representativeRole}'),
      ('Adresse', '${c.address}, ${c.city}'),
      ('E-mail', c.email),
      ('Téléphone', c.phone),
      ('Site web', c.website),
      ('Inscription', dateLabel(c.createdAt)),
    ];

    return CtPage(
      title: 'Dossier entreprise',
      actions: [
        PopupMenuButton<String>(
          tooltip: 'Actions',
          icon: const Icon(Lx.ellipsisVertical, size: 20),
          onSelected: (a) async {
            if (a == 'active') {
              var reason = '';
              if (c.isActive) {
                final given = await askReason(context, 'Suspendre l’entreprise', 'Suspendre');
                if (given == null || !context.mounted) return;
                reason = given;
              }
              await guard(context, () => repo.setCompanyActive(id, !c.isActive, reason: reason),
                  success: c.isActive ? 'Entreprise suspendue.' : 'Entreprise réactivée.');
              return;
            }
            final router = GoRouter.of(context);
            await _deleteUser(context, ref, c.ownerId, c.name, () => repo.deleteCompany(id));
            if (data.db.companies.every((x) => x.id != id) && router.canPop()) router.pop();
          },
          itemBuilder: (_) => [
            PopupMenuItem(value: 'active', child: Text(c.isActive ? 'Suspendre' : 'Réactiver')),
            const PopupMenuItem(value: 'delete', child: Text('Supprimer')),
          ],
        ),
      ],
      bottom: Row(children: [
        Expanded(
            child: CtButton('Vérifier',
                icon: Lx.badgeCheck,
                expand: true,
                onPressed: c.verified
                    ? null
                    : () => guard(context, () => repo.verifyCompany(id),
                        success: 'Entreprise vérifiée.'))),
        const SizedBox(width: 10),
        Expanded(
            child: CtButton('Refuser',
                icon: Lx.x,
                kind: ButtonKind.danger,
                expand: true,
                onPressed: c.verification == Verification.rejected
                    ? null
                    : () async {
                        final reason =
                            await askReason(context, 'Refuser la vérification', 'Refuser');
                        if (reason != null && context.mounted) {
                          await guard(context, () => repo.rejectCompany(id, reason),
                              success: 'Refus notifié à l’entreprise.');
                        }
                      })),
      ]),
      children: [
        CompanyBanner(c),
        const SizedBox(height: 10),
        Text(c.name, style: context.t.headlineSmall),
        const SizedBox(height: 8),
        VerificationTag(c),
        if (c.rejectionReason.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('Motif du refus : ${c.rejectionReason}',
                style: context.t.bodySmall!.copyWith(color: context.c.danger)),
          ),
        const SectionTitle('Informations administratives'),
        CtCard(
          child: Column(children: [
            for (final (label, value) in info)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(flex: 2, child: Text(label, style: context.t.bodySmall)),
                  Expanded(
                      flex: 3,
                      child: Text(value.isEmpty ? '—' : value, style: context.t.titleSmall)),
                ]),
              ),
          ]),
        ),
        SectionTitle('Documents (${c.documents.length})'),
        for (final d in c.documents)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Builder(
                builder: (ctx) => FileTile(d,
                    trailing: const Padding(
                        padding: EdgeInsets.all(12), child: Icon(Lx.download, size: 18)),
                    onTap: () => downloadCv(ctx, d))),
          ),
        const SizedBox(height: 8),
        CtButton('Profil public',
            kind: ButtonKind.secondary,
            expand: true,
            onPressed: () => context.push('/company/$id')),
        SectionTitle('Offres (${offers.length})'),
        for (final p in offers)
          _row(context,
              leading: const Icon(Lx.megaphone),
              title: p.title,
              subtitle: '${p.contract} · ${data.applicationsFor(p.id).length} candidature(s)',
              badge: PostStatusTag(p.status),
              onTap: () => context.push('/post/${p.id}')),
      ],
    );
  }
}

class ModerationScreen extends ConsumerStatefulWidget {
  const ModerationScreen({super.key});
  @override
  ConsumerState<ModerationScreen> createState() => _ModerationState();
}

class _ModerationState extends ConsumerState<ModerationScreen> {
  static final _filters = <String, bool Function(Post)>{
    'Toutes': (_) => true,
    'Signalées': (p) => p.reports.isNotEmpty,
    'Masquées': (p) => p.status == PostStatus.hidden,
    'Offres personnelles': (p) => p.isOffer && p.companyId == null,
    'Offres entreprises': (p) => p.companyId != null,
    'Demandes': (p) => !p.isOffer,
  };
  int _filter = 0;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    final test = _filters.values.elementAt(_filter);
    final q = fold(_query);
    final posts = data.db.posts
        .where((p) =>
            p.status != PostStatus.draft &&
            test(p) &&
            fold('${p.title} ${data.nameOf(p.authorId)}').contains(q))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return AdminScaffold(path: '/admin/moderation', children: [
      _Search('Titre ou auteur', (x) => setState(() => _query = x)),
      const SizedBox(height: 10),
      FilterBar(
          labels: _filters.keys.toList(),
          index: _filter,
          onChanged: (i) => setState(() => _filter = i)),
      const SizedBox(height: 14),
      if (posts.isEmpty) _empty(),
      for (final p in posts.take(40))
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: CtCard(
            onTap: () => context.push('/post/${p.id}'),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                PostStatusTag(p.status),
                const Spacer(),
                Text(timeAgo(p.createdAt), style: context.t.labelSmall),
              ]),
              const SizedBox(height: 8),
              Text(p.title, style: context.t.titleMedium),
              InkWell(
                onTap: () => context.push('/admin/user/${p.authorId}'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                      '${data.nameOf(p.authorId)} · ${p.companyId != null ? 'Entreprise' : 'Particulier'}',
                      style: context.t.bodySmall!.copyWith(color: context.c.accent)),
                ),
              ),
              const SizedBox(height: 8),
              ModerationActions(p),
            ]),
          ),
        ),
    ]);
  }
}

class JournalScreen extends ConsumerStatefulWidget {
  const JournalScreen({super.key});
  @override
  ConsumerState<JournalScreen> createState() => _JournalState();
}

class _JournalState extends ConsumerState<JournalScreen> {
  static const _categories = [
    'Tout', 'Compte', 'Publication', 'Candidature', 'Vérification', 'Modération', 'Paramètres'
  ];
  int _category = 0;
  int _limit = 30;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    final events = data.db.activity
        .where((e) => _category == 0 || e.category == _categories[_category])
        .toList()
      ..sort((a, b) => b.at.compareTo(a.at));
    const icons = {
      'Compte': Lx.user,
      'Publication': Lx.megaphone,
      'Candidature': Lx.send,
      'Vérification': Lx.badgeCheck,
      'Modération': Lx.shield,
      'Paramètres': Lx.settings,
    };

    return AdminScaffold(path: '/admin/journal', children: [
      FilterBar(
          labels: _categories,
          index: _category,
          onChanged: (i) => setState(() => _category = i)),
      const SizedBox(height: 14),
      if (events.isEmpty) _empty(),
      for (final e in events.take(_limit))
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(
                radius: 18,
                backgroundColor: context.c.soft,
                child: Icon(icons[e.category] ?? Lx.info, size: 16, color: context.c.ink)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e.description, style: context.t.titleSmall),
                Text(
                    '${e.type} · ${e.category} · ${data.nameOf(e.userId)}\n'
                    '${dateLabel(e.at)} à ${e.at.hour}:${e.at.minute.toString().padLeft(2, '0')}',
                    style: context.t.bodySmall),
              ]),
            ),
          ]),
        ),
      if (events.length > _limit)
        CtButton('Afficher plus',
            kind: ButtonKind.secondary,
            expand: true,
            onPressed: () => setState(() => _limit += 30)),
    ]);
  }
}

class AdminSettingsScreen extends ConsumerWidget {
  const AdminSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dataProvider);
    final db = data.db;
    final local = ref.read(databaseProvider);
    final repo = ref.read(adminProvider);

    Widget list(String title, List<String> values, Future<void> Function(List<String>) save) =>
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: CtCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(title, style: context.t.titleMedium)),
                CtIconButton(Lx.plus, label: 'Ajouter', onTap: () async {
                  final value = await showCtSheet<String>(context, (_) => _AddSheet(title));
                  if (value == null || !context.mounted) return;
                  if (values.any((x) => fold(x) == fold(value))) {
                    toast(context, 'Cette valeur existe déjà.', kind: ToastKind.error);
                    return;
                  }
                  await guard(context, () => save([...values, value]), success: 'Ajouté.');
                }),
              ]),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 6, children: [
                for (final x in values)
                  InputChip(
                    label: Text(x),
                    labelStyle: context.t.labelMedium,
                    backgroundColor: context.c.surface,
                    side: BorderSide(color: context.c.line),
                    // Au moins une valeur doit rester disponible.
                    onDeleted: values.length == 1
                        ? null
                        : () => guard(context, () => save([...values]..remove(x))),
                  ),
              ]),
            ]),
          ),
        );

    return AdminScaffold(path: '/admin/settings', children: [
      const SectionTitle('Général'),
      MenuGroup(children: [
        SwitchListTile.adaptive(
          value: db.themeMode == 'dark',
          activeTrackColor: context.c.accent,
          title: Text('Mode sombre', style: context.t.titleSmall),
          onChanged: (x) {
            db.themeMode = x ? 'dark' : 'light';
            local.commit();
          },
        ),
        MenuTile(Lx.keyRound, 'Modifier mon mot de passe',
            onTap: () => context.push('/settings/password')),
      ]),
      const SectionTitle('Listes de référence'),
      list('Secteurs d’activité', db.sectors, (l) => repo.saveLists(sectors: l)),
      list('Villes', db.cities, (l) => repo.saveLists(cities: l)),
      list('Catégories de contrat', db.contracts, (l) => repo.saveLists(contracts: l)),
    ]);
  }
}

class _AddSheet extends StatefulWidget {
  const _AddSheet(this.title);
  final String title;
  @override
  State<_AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends State<_AddSheet> {
  final _value = TextEditingController();

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, bottomGap),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Ajouter · ${widget.title}', style: context.t.titleLarge),
          const SizedBox(height: 14),
          Field(_value, 'Nom', optional: true),
          const SizedBox(height: 16),
          CtButton('Ajouter', expand: true, onPressed: () {
            if (_value.text.trim().isNotEmpty) Navigator.pop(context, _value.text.trim());
          }),
        ]),
      );
}
