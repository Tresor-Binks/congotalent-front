import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/device_services.dart';
import '../../core/theme/lucide.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/forms.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/avatar.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/models.dart';
import '../../shared/providers/providers.dart';
import '../../shared/widgets/status.dart';

/// Couleur et icône de chacun des cinq statuts.
(Color, IconData) statusStyle(BuildContext context, ApplicationStatus s) => switch (s) {
      ApplicationStatus.pending => (context.c.muted, Lx.hourglass),
      ApplicationStatus.review => (context.c.ink, Lx.fileText),
      ApplicationStatus.interview => (context.c.goldInk, Lx.calendarCheck),
      ApplicationStatus.rejected => (context.c.danger, Lx.x),
      ApplicationStatus.accepted => (context.c.accent, Lx.award),
    };

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key});
  final ApplicationStatus status;
  @override
  Widget build(BuildContext context) {
    final (color, icon) = statusStyle(context, status);
    return Tag(status.label, icon: icon, color: color, background: color.withValues(alpha: .12));
  }
}

class MyApplicationsScreen extends ConsumerWidget {
  const MyApplicationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dataProvider);
    final list = data.myApplications;
    return CtPage(title: 'Mes candidatures', children: [
      if (list.isEmpty)
        EmptyState(
            icon: Lx.send,
            title: 'Aucune candidature',
            message: 'Vos candidatures et leur suivi apparaîtront ici.',
            action: 'Voir les offres',
            onAction: () => context.go('/')),
      for (final a in list)
        if (data.post(a.postId) case final post?)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: CtCard(
              onTap: () => context.push('/application/${a.id}'),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(post.title, style: context.t.titleMedium),
                Text('${data.authorName(post)} · ${dateLabel(a.createdAt)}',
                    style: context.t.bodySmall),
                const SizedBox(height: 10),
                StatusBadge(a.status),
              ]),
            ),
          ),
    ]);
  }
}

/// Carte d'un candidat : photo, poste, date, compétences et statut.
class CandidateCard extends ConsumerWidget {
  const CandidateCard(this.a, {super.key});
  final JobApplication a;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dataProvider);
    final user = data.user(a.applicantId);
    return CtCard(
      padding: const EdgeInsets.all(14),
      onTap: () => context.push('/application/${a.id}'),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Avatar(user, size: 46),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(user?.fullName ?? '', style: context.t.titleMedium),
            Text(data.post(a.postId)?.title ?? '',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: context.t.titleSmall),
            Text(
                [dateLabel(a.createdAt), ...?user?.skills.take(2)].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.t.bodySmall),
            const SizedBox(height: 8),
            StatusBadge(a.status),
          ]),
        ),
      ]),
    );
  }
}

/// Candidatures reçues (particulier employeur ou entreprise).
class ReceivedScreen extends ConsumerStatefulWidget {
  const ReceivedScreen({super.key, this.postId, this.tab = false});
  final String? postId;

  /// Affiché comme onglet, au-dessus de la barre de navigation.
  final bool tab;
  @override
  ConsumerState<ReceivedScreen> createState() => _ReceivedState();
}

class _ReceivedState extends ConsumerState<ReceivedScreen> {
  late String? _postId = widget.postId;
  int _status = 0;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    final offers =
        data.postsBy(data.db.sessionUserId ?? '').where((p) => p.isOffer).toList();
    final status = _status == 0 ? null : ApplicationStatus.values[_status - 1];
    final shown = data
        .received(data.db.sessionUserId)
        .where((a) => (_postId == null || a.postId == _postId) &&
            (status == null || a.status == status))
        .toList();

    final content = <Widget>[
      FilterBar(
          labels: ['Toutes', for (final s in ApplicationStatus.values) s.label],
          index: _status,
          onChanged: (i) => setState(() => _status = i)),
      const SizedBox(height: 12),
      if (offers.isNotEmpty)
        CtDropdown(
          label: 'Offre',
          optional: true,
          options: [for (final p in offers) '${p.title} #${p.id}'],
          value: offers.where((p) => p.id == _postId).map((p) => '${p.title} #${p.id}').firstOrNull,
          onChanged: (x) => setState(() => _postId = x?.split('#').last),
        ),
      const SizedBox(height: 14),
      if (shown.isEmpty)
        const EmptyState(
            icon: Lx.inbox,
            title: 'Aucune candidature',
            message: 'Les candidatures correspondant à ces filtres apparaîtront ici.'),
      for (final a in shown)
        Padding(padding: const EdgeInsets.only(bottom: 10), child: CandidateCard(a)),
    ];
    if (!widget.tab) return CtPage(title: 'Candidatures reçues', children: content);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 8, 16, navClearance + MediaQuery.paddingOf(context).bottom),
          children: [
            Text('Candidats', style: context.t.headlineSmall),
            const SizedBox(height: 14),
            ...content,
          ],
        ),
      ),
    );
  }
}

/// Détail d'une candidature, côté candidat comme côté employeur.
class ApplicationDetailScreen extends ConsumerWidget {
  const ApplicationDetailScreen(this.id, {super.key});
  final String id;

  Future<void> _set(BuildContext context, WidgetRef ref, ApplicationStatus status,
          [String note = '']) =>
      guard(context,
          () => ref.read(applicationsProvider).setStatus(id, status, note: note),
          success: '${status.label} : le candidat est notifié.');

  Future<void> _change(BuildContext context, WidgetRef ref, JobApplication a) async {
    final result = await showCtSheet<(ApplicationStatus, String)>(
        context, (_) => _StatusSheet(a.status));
    if (result != null && context.mounted) await _set(context, ref, result.$1, result.$2);
  }

  /// Planification d’un entretien : date, heure et lieu envoyés au candidat.
  Future<void> _interview(BuildContext context, WidgetRef ref) async {
    final now = DateTime.now();
    final date = await showDatePicker(
        context: context,
        initialDate: now.add(const Duration(days: 3)),
        firstDate: now,
        lastDate: now.add(const Duration(days: 90)));
    if (date == null || !context.mounted) return;
    final time = await showTimePicker(
        context: context, initialTime: const TimeOfDay(hour: 9, minute: 0));
    if (time == null || !context.mounted) return;
    await _set(context, ref, ApplicationStatus.interview,
        'Entretien le ${dateLabel(date)} à ${time.format(context)}, dans nos locaux.');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dataProvider);
    final a = data.application(id);
    final post = data.post(a?.postId);
    final me = data.me;
    if (a == null || post == null || me == null) return const Missing();
    final employer = post.authorId == me.id;
    if (!employer && !me.isAdmin && a.applicantId != me.id) return const Missing();
    final applicant = data.user(a.applicantId)!;

    return CtPage(
      title: 'Candidature',
      bottom: employer
          ? Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Expanded(
                    child: CtButton('Accepter',
                        icon: Lx.check,
                        compact: true,
                        expand: true,
                        onPressed: a.status == ApplicationStatus.accepted
                            ? null
                            : () => _set(context, ref, ApplicationStatus.accepted))),
                const SizedBox(width: 10),
                Expanded(
                    child: CtButton('Refuser',
                        icon: Lx.x,
                        compact: true,
                        expand: true,
                        kind: ButtonKind.danger,
                        onPressed: a.status == ApplicationStatus.rejected
                            ? null
                            : () async {
                                final ok = await confirm(context,
                                    title: 'Refuser la candidature ?',
                                    message: 'Le candidat sera notifié.',
                                    action: 'Refuser',
                                    danger: true);
                                if (ok && context.mounted) {
                                  await _set(context, ref, ApplicationStatus.rejected);
                                }
                              })),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                    child: CtButton('Entretien',
                        icon: Lx.calendarCheck,
                        compact: true,
                        expand: true,
                        kind: ButtonKind.secondary,
                        onPressed: () => _interview(context, ref))),
                const SizedBox(width: 10),
                Expanded(
                    child: CtButton('Autre statut',
                        icon: Lx.pencil,
                        compact: true,
                        expand: true,
                        kind: ButtonKind.secondary,
                        onPressed: () => _change(context, ref, a))),
              ]),
            ])
          : null,
      children: [
        CtCard(
          onTap: () => context.push('/post/${post.id}'),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(post.title, style: context.t.titleLarge),
            Text('${data.authorName(post)} · ${post.city}', style: context.t.bodySmall),
            const SizedBox(height: 10),
            StatusBadge(a.status),
          ]),
        ),
        if (employer || me.isAdmin) ...[
          const SectionTitle('Candidat'),
          MenuGroup(children: [
            ListTile(
              leading: Avatar(applicant, size: 40),
              title: Text(applicant.fullName, style: context.t.titleSmall),
              subtitle: Text(applicant.headline, style: context.t.bodySmall),
              trailing: const Icon(Lx.chevronRight, size: 18),
              onTap: () => context.push('/user/${applicant.id}'),
            ),
            // Le numéro est transmis au recruteur avec la candidature.
            MenuTile(Lx.phone, applicant.phone, onTap: () => call(context, applicant.phone)),
          ]),
        ],
        if (a.cv != null) ...[
          const SectionTitle('CV'),
          FileTile(a.cv!, onTap: () => openCv(context, a.cv!)),
          const SizedBox(height: 8),
          Builder(
              builder: (ctx) => CtButton('Télécharger le CV',
                  icon: Lx.download,
                  kind: ButtonKind.secondary,
                  expand: true,
                  onPressed: () => downloadCv(ctx, a.cv!))),
        ],
        if (applicant.experiences.isNotEmpty) ...[
          const SectionTitle('Expérience'),
          for (final e in applicant.experiences)
            Text('${e.title} · ${e.place} (${e.period})', style: context.t.bodyMedium),
        ],
        if (applicant.skills.isNotEmpty) ...[
          const SectionTitle('Compétences'),
          Wrap(spacing: 8, runSpacing: 8, children: [for (final s in applicant.skills) Tag(s)]),
        ],
        if (a.message.isNotEmpty) ...[
          const SectionTitle('Motivation'),
          Text(a.message, style: context.t.bodyLarge),
        ],
        const SectionTitle('Évolution'),
        for (var i = 0; i < a.history.length; i++)
          _TimelineStep(a.history[i], last: i == a.history.length - 1),
      ],
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep(this.event, {required this.last});
  final StatusEvent event;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = statusStyle(context, event.status);
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Column(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .12),
              shape: BoxShape.circle,
              border: last ? Border.all(color: color, width: 2) : null,
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          if (!last) Expanded(child: Container(width: 2, color: context.c.line)),
        ]),
        const SizedBox(width: 14),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 20, top: 2),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(event.status.label, style: context.t.titleSmall),
              Text('${dateLabel(event.at)} · ${timeAgo(event.at)}', style: context.t.labelSmall),
              if (event.note.isNotEmpty) Text(event.note, style: context.t.bodyMedium),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _StatusSheet extends StatefulWidget {
  const _StatusSheet(this.current);
  final ApplicationStatus current;
  @override
  State<_StatusSheet> createState() => _StatusSheetState();
}

class _StatusSheetState extends State<_StatusSheet> {
  late ApplicationStatus _status = widget.current;
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Nouveau statut', style: context.t.headlineSmall),
          const SizedBox(height: 8),
          for (final s in ApplicationStatus.values)
            ListTile(
              contentPadding: EdgeInsets.zero,
              selected: s == _status,
              leading: Icon(statusStyle(context, s).$2, color: statusStyle(context, s).$1),
              title: Text(s.label, style: context.t.titleSmall),
              trailing: s == _status ? Icon(Lx.check, color: context.c.accent) : null,
              onTap: () => setState(() => _status = s),
            ),
          TextField(
              controller: _note,
              decoration: const InputDecoration(labelText: 'Message au candidat (facultatif)')),
          const SizedBox(height: 14),
          CtButton('Enregistrer',
              expand: true,
              onPressed: _status == widget.current
                  ? null
                  : () => Navigator.pop(context, (_status, _note.text))),
        ]),
      );
}
