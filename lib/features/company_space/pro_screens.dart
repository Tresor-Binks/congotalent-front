// Espace entreprise : tableau de bord, offres, profil et vérification.


import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/lucide.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/stats.dart';
import '../../core/widgets/avatar.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/forms.dart';
import '../../core/widgets/stored_image.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/models.dart';
import '../../shared/providers/providers.dart';
import '../../shared/widgets/status.dart';
import '../applications/applications_screens.dart';

/// Page d'onglet : défilement qui dégage la barre flottante.
class TabPage extends StatelessWidget {
  const TabPage({super.key, required this.title, required this.children, this.action});
  final String title;
  final List<Widget> children;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          bottom: false,
          child: ListView(
            padding: EdgeInsets.fromLTRB(
                16, 8, 16, navClearance + MediaQuery.paddingOf(context).bottom),
            children: [
              Row(children: [
                Expanded(child: Text(title, style: context.t.headlineSmall)),
                ?action,
              ]),
              const SizedBox(height: 14),
              ...children,
            ],
          ),
        ),
      );
}

class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => CtIconButton(Lx.bell,
      label: 'Notifications',
      filled: true,
      badge: ref.watch(dataProvider).unread,
      onTap: () => context.push('/notifications'));
}

class ProDashboard extends ConsumerStatefulWidget {
  const ProDashboard({super.key});
  @override
  ConsumerState<ProDashboard> createState() => _ProDashboardState();
}

class _ProDashboardState extends ConsumerState<ProDashboard> {
  int _period = 1;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    final company = data.myCompany;
    final me = data.me;
    if (company == null || me == null) return const Scaffold();
    final offers = data.postsBy(me.id);
    final apps = data.received(me.id);
    int count(ApplicationStatus s) => apps.where((a) => a.status == s).length;
    int offerCount(PostStatus s) => offers.where((p) => p.status == s).length;
    final days = periods.values.elementAt(_period);

    return TabPage(
      title: company.name,
      action: const NotificationBell(),
      children: [
        Align(alignment: Alignment.centerLeft, child: VerificationTag(company)),
        const SizedBox(height: 14),
        if (!company.verified)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: CtCard(
              onTap: () => context.push('/pro/verification'),
              child: Row(children: [
                Icon(Lx.shield, color: context.c.goldInk),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(
                        company.verification == Verification.rejected
                            ? 'Dossier refusé : consultez le motif et corrigez-le.'
                            : 'Entreprise non vérifiée : vos offres sont en ligne. Ajoutez vos justificatifs pour obtenir le badge.',
                        style: context.t.titleSmall)),
                const Icon(Lx.chevronRight, size: 18),
              ]),
            ),
          ),
        HeroPanel(label: 'Candidatures reçues', value: apps.length, stats: [
          ('Offres', offers.length),
          ('Actives', offerCount(PostStatus.active)),
          ('Clôturées', offerCount(PostStatus.closed)),
        ]),
        MetricList('Suivi du recrutement', [
          ('En attente', count(ApplicationStatus.pending)),
          ('Dossiers à l’étude', count(ApplicationStatus.review)),
          ('Entretiens', count(ApplicationStatus.interview)),
          ('Acceptées', count(ApplicationStatus.accepted)),
          ('Refusées', count(ApplicationStatus.rejected)),
        ]),
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Segmented(
              labels: periods.keys.toList(),
              index: _period,
              onChanged: (i) => setState(() => _period = i)),
        ),
        ChartCard('Évolution des candidatures',
            child: ColumnChart(series(apps.map((a) => a.createdAt), days))),
        ChartCard('Candidatures par offre',
            child: RankBars(ranked({
              for (final p in offers)
                if (data.applicationsFor(p.id).isNotEmpty)
                  p.title: data.applicationsFor(p.id).length
            }))),
        ChartCard('Répartition par statut',
            child: DonutChart(
                [for (final s in ApplicationStatus.values) (s.label, count(s))])),
        ChartCard('Performance des publications',
            subtitle: 'Vues par offre',
            child: RankBars(ranked({for (final p in offers) if (p.views > 0) p.title: p.views}))),
        SectionTitle('Dernières candidatures',
            action: 'Tout voir', onAction: () => context.go('/pro/candidates')),
        if (apps.isEmpty) Text('Aucune candidature pour le moment.', style: context.t.bodySmall),
        for (final a in apps.take(4))
          Padding(
              padding: const EdgeInsets.only(bottom: 10), child: CandidateCard(a)),
      ],
    );
  }
}

class ProOffersScreen extends ConsumerStatefulWidget {
  const ProOffersScreen({super.key});
  @override
  ConsumerState<ProOffersScreen> createState() => _ProOffersState();
}

class _ProOffersState extends ConsumerState<ProOffersScreen> {
  static const _filters = [null, ...PostStatus.values];
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    final status = _filters[_filter];
    final offers = data
        .postsBy(data.db.sessionUserId ?? '')
        .where((p) => status == null || p.status == status)
        .toList();
    final repo = ref.read(postsProvider);

    Future<void> act(Post p, String action) async {
      switch (action) {
        case 'view':
          context.push('/post/${p.id}');
        case 'edit':
          context.push('/publish/offer?edit=${p.id}');
        case 'candidates':
          context.push('/received?post=${p.id}');
        case 'close':
          await guard(context, () => repo.setStatus(p.id, PostStatus.closed),
              success: 'Offre clôturée.');
        case 'reopen':
          await guard(context, () => repo.setStatus(p.id, PostStatus.active),
              success: 'Offre réactivée.');
        case 'delete':
          final ok = await confirm(context,
              title: 'Supprimer l’offre ?',
              message: 'Ses candidatures et commentaires seront aussi supprimés.',
              action: 'Supprimer',
              danger: true);
          if (ok && context.mounted) {
            await guard(context, () => repo.delete(p.id), success: 'Offre supprimée.');
          }
      }
    }

    PopupMenuItem<String> item(String value, String label) =>
        PopupMenuItem(value: value, child: Text(label));

    return TabPage(
      title: 'Mes offres',
      action: CtIconButton(Lx.plus,
          label: 'Nouvelle offre', filled: true, onTap: () => context.push('/publish/offer')),
      children: [
        FilterBar(
            labels: ['Toutes', for (final s in PostStatus.values) s.label],
            index: _filter,
            onChanged: (i) => setState(() => _filter = i)),
        const SizedBox(height: 14),
        if (offers.isEmpty)
          EmptyState(
              icon: Lx.megaphone,
              title: 'Aucune offre ici',
              message: 'Publiez une offre professionnelle pour recevoir des candidatures.',
              action: 'Créer une offre',
              onAction: () => context.push('/publish/offer')),
        for (final p in offers)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: CtCard(
              padding: const EdgeInsets.fromLTRB(16, 12, 6, 16),
              onTap: () => context.push('/post/${p.id}'),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  PostStatusTag(p.status),
                  const Spacer(),
                  PopupMenuButton<String>(
                    tooltip: 'Actions',
                    icon: const Icon(Lx.ellipsisVertical, size: 18),
                    onSelected: (a) => act(p, a),
                    itemBuilder: (_) => [
                      item('view', 'Voir'),
                      item('edit', 'Modifier'),
                      item('candidates', 'Candidatures'),
                      if (p.status == PostStatus.active) item('close', 'Clôturer'),
                      if (p.status == PostStatus.closed) item('reopen', 'Réactiver'),
                      item('delete', 'Supprimer'),
                    ],
                  ),
                ]),
                Text(p.title, style: context.t.titleMedium),
                Text('${p.contract} · ${p.city} · ${timeAgo(p.createdAt)}',
                    style: context.t.bodySmall),
                const SizedBox(height: 10),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  Tag('${p.views} vues', icon: Lx.eye),
                  Tag('${data.applicationsFor(p.id).length} candidatures', icon: Lx.users),
                ]),
                if (p.moderationReason.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('Motif : ${p.moderationReason}',
                        style: context.t.bodySmall!.copyWith(color: context.c.danger)),
                  ),
              ]),
            ),
          ),
      ],
    );
  }
}

/// Couverture et logo d'une entreprise.
class CompanyBanner extends StatelessWidget {
  const CompanyBanner(this.company, {super.key});
  final Company company;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 164,
        child: Stack(children: [
          Container(
            height: 124,
            width: double.infinity,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: LinearGradient(colors: [context.c.hero, Brand.greenDeep]),
            ),
            child: company.cover == null
                ? null
                : StoredImage(company.cover!),
          ),
          Positioned(
            left: 16,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                  color: context.c.surface, borderRadius: BorderRadius.circular(24)),
              child: CompanyMark(company, size: 76),
            ),
          ),
        ]),
      );
}

class ProProfileScreen extends ConsumerWidget {
  const ProProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dataProvider);
    final c = data.myCompany;
    if (c == null) return const Scaffold();
    return TabPage(
      title: 'Mon entreprise',
      action: CtIconButton(Lx.settings,
          label: 'Paramètres', filled: true, onTap: () => context.push('/settings')),
      children: [
        CompanyBanner(c),
        const SizedBox(height: 10),
        Row(children: [
          Flexible(child: Text(c.name, style: context.t.headlineSmall)),
          if (c.verified) const VerifiedMark(size: 18),
        ]),
        Text('${c.sector} · ${c.city}', style: context.t.bodySmall),
        const SizedBox(height: 10),
        Align(alignment: Alignment.centerLeft, child: VerificationTag(c)),
        const SizedBox(height: 16),
        MenuGroup(children: [
          MenuTile(Lx.eye, 'Voir le profil public', onTap: () => context.push('/company/${c.id}')),
          MenuTile(Lx.pencil, 'Informations de l’entreprise',
              subtitle: 'Logo, couverture, coordonnées, administratif',
              onTap: () => context.push('/pro/edit')),
          MenuTile(Lx.shieldCheck, 'Vérification et documents',
              subtitle: c.verification.label, onTap: () => context.push('/pro/verification')),
        ]),
        const SizedBox(height: 14),
        MenuGroup(children: [
          MenuTile(Lx.compass, 'Explorer les annonces', onTap: () => context.push('/search')),
          MenuTile(Lx.settings, 'Paramètres et déconnexion',
              onTap: () => context.push('/settings')),
        ]),
      ],
    );
  }
}

class VerificationScreen extends ConsumerWidget {
  const VerificationScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dataProvider);
    final c = data.myCompany;
    if (c == null) return const Missing();
    final (title, text) = !c.isActive
        ? ('Espace suspendu', 'Vos offres ne sont plus visibles.')
        : switch (c.verification) {
            Verification.unverified => (
                'Entreprise non vérifiée',
                'Vous pouvez publier et recruter dès maintenant. Le badge est accordé après examen de vos justificatifs.'
              ),
            Verification.verified => (
                'Entreprise vérifiée',
                'Le badge officiel apparaît sur votre profil et vos offres.'
              ),
            Verification.rejected => ('Vérification refusée', c.rejectionReason),
          };

    Future<void> add(CvFile? file) async {
      if (file == null) return;
      final next = Company.fromJson(c.toJson())..documents = [...c.documents, file];
      await guard(context, () => ref.read(profilesProvider).saveCompany(next),
          success: 'Document transmis.');
    }

    return CtPage(title: 'Vérification', children: [
      CtCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          VerificationTag(c),
          const SizedBox(height: 12),
          Text(title, style: context.t.titleLarge),
          const SizedBox(height: 4),
          Text(text, style: context.t.bodyMedium),
        ]),
      ),
      const SectionTitle('Documents fournis'),
      for (final d in c.documents)
        Padding(padding: const EdgeInsets.only(bottom: 8), child: FileTile(d)),
      const SizedBox(height: 8),
      if (c.documents.length < 6)
        FileDrop(label: 'Ajouter un justificatif', value: null, onChanged: add),
      const SizedBox(height: 16),
      if (c.verification == Verification.rejected) ...[
        const SizedBox(height: 16),
        CtButton('Corriger mes informations',
            expand: true, onPressed: () => context.push('/pro/edit')),
      ],
    ]);
  }
}
