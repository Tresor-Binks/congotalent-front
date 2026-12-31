// Espace administrateur : coquille (menu latéral) et tableau de bord.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/lucide.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/stats.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/illustrations.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/models.dart';
import '../../shared/providers/providers.dart';
import '../company_space/pro_screens.dart';

const _sections = [
  ('/admin', 'Tableau de bord', Lx.house),
  ('/admin/users', 'Particuliers', Lx.users),
  ('/admin/companies', 'Entreprises', Lx.building2),
  ('/admin/moderation', 'Modération', Lx.shieldCheck),
  ('/admin/journal', 'Journal d’activité', Lx.clock),
  ('/admin/settings', 'Paramètres', Lx.settings),
];

/// Page d'administration avec menu latéral.
class AdminScaffold extends ConsumerWidget {
  const AdminScaffold({super.key, required this.path, required this.children});
  final String path;
  final List<Widget> children;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = _sections.firstWhere((s) => s.$1 == path).$2;
    return PopScope(
      canPop: path == '/admin',
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go('/admin');
      },
      child: Scaffold(
        appBar: AppBar(title: Text(title), actions: const [NotificationBell(), SizedBox(width: 8)]),
        drawer: Drawer(
          backgroundColor: context.c.surface,
          child: SafeArea(
            child: ListView(padding: const EdgeInsets.fromLTRB(12, 16, 12, bottomGap), children: [
              const Wordmark(size: 18),
              const SizedBox(height: 4),
              Text('Administration', style: context.t.bodySmall),
              const SizedBox(height: 18),
              for (final (route, label, icon) in _sections)
                ListTile(
                  selected: route == path,
                  selectedTileColor: context.c.accentSoft,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  leading: Icon(icon, size: 20),
                  title: Text(label, style: context.t.titleSmall),
                  onTap: () {
                    Navigator.pop(context);
                    context.go(route);
                  },
                ),
              const Divider(height: 24),
              ListTile(
                leading: Icon(Lx.logOut, size: 20, color: context.c.danger),
                title: Text('Se déconnecter',
                    style: context.t.titleSmall!.copyWith(color: context.c.danger)),
                onTap: () async {
                  final router = GoRouter.of(context);
                  await ref.read(authProvider).signOut();
                  router.go('/welcome');
                },
              ),
            ]),
          ),
        ),
        body: SafeArea(
          top: false,
          child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, bottomGap), children: children),
        ),
      ),
    );
  }
}

class AdminDashboard extends ConsumerStatefulWidget {
  const AdminDashboard({super.key});
  @override
  ConsumerState<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends ConsumerState<AdminDashboard> {
  int _period = 1;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    final db = data.db;
    final days = periods.values.elementAt(_period);
    final since = days == null ? DateTime(2000) : DateTime.now().subtract(Duration(days: days));
    bool recent(DateTime d) => d.isAfter(since);

    final people = db.users.where((u) => u.isPersonal).toList();
    final companies = db.companies;
    final posts = db.posts.where((p) => p.status != PostStatus.draft).toList();
    final offers = posts.where((p) => p.isOffer).toList();
    final apps = db.applications;
    final log = [...db.activity]..sort((a, b) => b.at.compareTo(a.at));
    final activeIds = log.where((e) => recent(e.at)).map((e) => e.userId).toSet();
    int verification(Verification v) => companies.where((c) => c.verification == v).length;
    int status(ApplicationStatus s) => apps.where((a) => a.status == s).length;
    final pending = verification(Verification.unverified);
    final reported = posts.where((p) => p.reports.isNotEmpty).length;

    Widget todo(String label, int n, IconData icon, String route) => ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(icon, color: n > 0 ? context.c.goldInk : context.c.muted),
          title: Text(label, style: context.t.titleSmall),
          trailing: Text('$n', style: context.t.titleLarge),
          onTap: () => context.go(route),
        );

    Widget feed(String title, Iterable<ActivityEvent> events) {
      final list = events.take(4).toList();
      return ChartCard(title,
          child: Column(children: [
            if (list.isEmpty) Text('Rien sur cette période.', style: context.t.bodySmall),
            for (final e in list)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(children: [
                  Expanded(child: Text(e.description, style: context.t.bodyMedium)),
                  const SizedBox(width: 8),
                  Text(timeAgo(e.at), style: context.t.labelSmall),
                ]),
              ),
          ]));
    }

    return AdminScaffold(path: '/admin', children: [
      Segmented(
          labels: periods.keys.toList(),
          index: _period,
          onChanged: (i) => setState(() => _period = i)),
      const SizedBox(height: 14),
      HeroPanel(label: 'Comptes inscrits', value: people.length + companies.length, stats: [
        ('Particuliers', people.length),
        ('Entreprises', companies.length),
        ('Nouveaux', db.users.where((u) => !u.isAdmin && recent(u.createdAt)).length),
      ]),
      ChartCard('À traiter',
          child: Column(children: [
            todo('Entreprises non vérifiées', pending, Lx.building2, '/admin/companies'),
            todo('Publications signalées', reported, Lx.flag, '/admin/moderation'),
          ])),
      MetricList('Utilisateurs personnels', [
        ('Total', people.length),
        ('Actifs sur la période', people.where((u) => activeIds.contains(u.id)).length),
        ('Nouveaux inscrits', people.where((u) => recent(u.createdAt)).length),
        ('Bloqués', people.where((u) => u.blocked).length),
      ]),
      MetricList('Entreprises', [
        ('Total', companies.length),
        ('Vérifiées', verification(Verification.verified)),
        ('Non vérifiées', pending),
        ('Refusées', verification(Verification.rejected)),
      ]),
      MetricList('Publications', [
        ('Offres', offers.length),
        ('Offres personnelles', offers.where((p) => p.companyId == null).length),
        ('Offres entreprises', offers.where((p) => p.companyId != null).length),
        ('Demandes d’emploi', posts.where((p) => !p.isOffer).length),
        ('Actives', posts.where((p) => p.status == PostStatus.active).length),
        ('Clôturées', posts.where((p) => p.status == PostStatus.closed).length),
        ('Signalées', reported),
      ]),
      MetricList('Candidatures', [
        ('Total', apps.length),
        ('En attente', status(ApplicationStatus.pending)),
        ('Étudiées', status(ApplicationStatus.review)),
        ('Entretiens', status(ApplicationStatus.interview)),
        ('Acceptées', status(ApplicationStatus.accepted)),
        ('Refusées', status(ApplicationStatus.rejected)),
      ]),
      ChartCard('Évolution des inscriptions',
          child: ColumnChart(
              series(db.users.where((u) => !u.isAdmin).map((u) => u.createdAt), days),
              color: const Color(0xFF3D6FB6))),
      ChartCard('Évolution des publications',
          child: ColumnChart(series(posts.map((p) => p.createdAt), days))),
      ChartCard('Évolution des candidatures',
          child: ColumnChart(series(apps.map((a) => a.createdAt), days), color: Brand.gold)),
      ChartCard('Activité générale',
          subtitle: 'Événements du journal',
          child: ColumnChart(series(log.map((e) => e.at), days), color: const Color(0xFF7C5CBF))),
      ChartCard('Particuliers et entreprises',
          child:
              DonutChart([('Particuliers', people.length), ('Entreprises', companies.length)])),
      ChartCard('Offres et demandes',
          child: DonutChart(
              [('Offres', offers.length), ('Demandes', posts.length - offers.length)])),
      ChartCard('Statuts des candidatures',
          child: DonutChart([for (final s in ApplicationStatus.values) (s.label, status(s))])),
      ChartCard('Utilisateurs par ville',
          child: RankBars(ranked(countBy(db.users.where((u) => !u.isAdmin), (u) => u.city)))),
      ChartCard('Offres par secteur',
          child: RankBars(ranked(countBy(offers, (p) => p.sector)))),
      feed('Inscriptions récentes', log.where((e) => e.type == 'Inscription' && recent(e.at))),
      feed('Nouvelles entreprises',
          log.where((e) => e.type == 'Inscription' && data.companyOf(e.userId) != null)),
      feed('Publications récentes', log.where((e) => e.type == 'Publication' && recent(e.at))),
      feed('Dernières candidatures', log.where((e) => e.type == 'Candidature' && recent(e.at))),
      feed('Connexions récentes', log.where((e) => e.type == 'Connexion' && recent(e.at))),
      feed('Modération', log.where((e) => e.category == 'Modération' && recent(e.at))),
    ]);
  }
}
