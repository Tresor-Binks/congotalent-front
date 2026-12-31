import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/device_services.dart';
import '../../core/theme/lucide.dart';
import '../../core/theme/theme.dart';
import '../../core/constants/constants.dart';
import '../../core/utils/format.dart';
import '../../core/utils/permissions.dart';
import '../../core/widgets/forms.dart';
import '../../core/widgets/avatar.dart';
import '../../core/widgets/illustrations.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/models.dart';
import '../../shared/providers/providers.dart';
import '../../shared/widgets/comments.dart';
import '../../shared/widgets/post_card.dart';
import '../../shared/widgets/status.dart';
import '../administration/moderation.dart';

class PostDetailScreen extends ConsumerStatefulWidget {
  const PostDetailScreen(this.id, {super.key});
  final String id;
  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailState();
}

class _PostDetailState extends ConsumerState<PostDetailScreen> {
  @override
  void initState() {
    super.initState();
    // Une vue par ouverture.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && ref.read(dataProvider).post(widget.id) != null) {
        ref.read(postsProvider).addView(widget.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    final post = data.post(widget.id);
    final me = data.me;
    if (post == null) return const Missing();
    final mine = me?.id == post.authorId;
    final admin = me?.isAdmin ?? false;
    final public = (post.status == PostStatus.active || post.status == PostStatus.closed) &&
        data.online(post.authorId);
    if (!public && !mine && !admin) return const Missing();
    final company = data.company(post.companyId);
    final author = data.user(post.authorId)!;
    final salary = salaryLabel(post.salaryMin, post.salaryMax);
    final comments = data.comments(post.id);

    Widget section(String title, String text) => text.trim().isEmpty
        ? const SizedBox.shrink()
        : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SectionTitle(title),
            Text(text, style: context.t.bodyLarge),
          ]);

    final facts = <(IconData, String, String)>[
      (Lx.mapPin, 'Localisation',
          [post.location, post.city].where((s) => s.isNotEmpty).join(', ')),
      (Lx.briefcase, 'Contrat', post.contract),
      (Lx.trendingUp, 'Expérience', post.experience),
      (Lx.shapes, 'Secteur', post.sector),
      if (company != null) (Lx.users, 'Postes', '${post.positions}'),
      if (post.studyLevel.isNotEmpty) (Lx.graduationCap, 'Études', post.studyLevel),
      if (salary != null) (Lx.wallet, post.isOffer ? 'Salaire mensuel' : 'Salaire souhaité', salary),
      if (post.deadline != null) (Lx.calendar, 'Date limite', dateLabel(post.deadline!)),
      if (post.availability.isNotEmpty) (Lx.clock, 'Disponibilité', post.availability),
      if (post.mobility.isNotEmpty) (Lx.compass, 'Mobilité', post.mobility),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(post.isOffer ? 'Offre d’emploi' : 'Demande d’emploi'),
        actions: [
          FavoriteButton(post.id),
          Builder(
            builder: (ctx) => CtIconButton(Lx.share2,
                label: 'Partager',
                onTap: () => shareText(ctx, shareMessage(post, data.authorName(post)))),
          ),
          if (!mine && Perm.interact(me))
            CtIconButton(Lx.flag, label: 'Signaler', onTap: () async {
              if (!requireAuth(context, ref)) return;
              final report = await showCtSheet<(String, String)>(
                  context, (_) => const _ReportSheet());
              if (report != null && context.mounted) {
                await guard(
                    context,
                    () => ref
                        .read(postsProvider)
                        .report(post.id, report.$1, details: report.$2),
                    success: 'Signalement transmis à la modération.');
              }
            }),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          AuthorRow(post, avatarSize: 52),
          const SizedBox(height: 20),
          const Align(alignment: Alignment.centerLeft, child: Ribbon(width: 40)),
          const SizedBox(height: 10),
          Text(post.title, style: context.t.headlineMedium),
          if (post.status != PostStatus.active) ...[
            const SizedBox(height: 8),
            Align(alignment: Alignment.centerLeft, child: PostStatusTag(post.status)),
          ],
          if (post.isOffer && company == null) ...[
            const SizedBox(height: 8),
            const Align(
                alignment: Alignment.centerLeft,
                child: Tag('Offre d’un particulier', icon: Lx.user)),
          ],
          const SizedBox(height: 8),
          Text('${post.views} vues · publiée ${timeAgo(post.createdAt)}',
              style: context.t.bodySmall),
          const SizedBox(height: 18),
          CtCard(
            child: Column(children: [
              for (final (icon, label, value) in facts)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon(icon, size: 18, color: context.c.accent),
                    const SizedBox(width: 12),
                    Expanded(flex: 2, child: Text(label, style: context.t.bodySmall)),
                    Expanded(flex: 3, child: Text(value, style: context.t.titleSmall)),
                  ]),
                ),
            ]),
          ),
          section(post.isOffer ? 'Le poste' : 'Présentation', post.description),
          section('Responsabilités', post.responsibilities),
          section('Profil recherché', post.qualifications),
          section('L’entreprise', company?.presentation ?? ''),
          section('Expériences', post.background),
          section('Formation', post.education),
          section('Avantages', post.benefits),
          if (post.skills.isNotEmpty) ...[
            const SectionTitle('Compétences'),
            Wrap(spacing: 8, runSpacing: 8, children: [for (final s in post.skills) Tag(s)]),
          ],
          section('Informations complémentaires', post.contact),
          if (post.cv != null) ...[
            const SectionTitle('CV joint'),
            CtCard(
              onTap: () => openCv(context, post.cv!),
              child: Row(children: [
                const Icon(Lx.fileText),
                const SizedBox(width: 12),
                Expanded(child: Text('${post.cv!.name} · ${fileSize(post.cv!.size)}')),
              ]),
            ),
          ],
          SectionTitle(post.isOffer ? 'L’employeur' : 'Le candidat'),
          CtCard(
            onTap: () => context.push(
                company != null ? '/company/${company.id}' : '/user/${author.id}'),
            child: Row(children: [
              if (company != null) CompanyMark(company) else Avatar(author),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(data.nameOf(author.id), style: context.t.titleMedium),
                  Text(
                      company?.sector ??
                          (author.headline.isEmpty ? author.city : author.headline),
                      style: context.t.bodySmall),
                ]),
              ),
              const Icon(Lx.chevronRight, size: 18),
            ]),
          ),
          const SizedBox(height: 14),
          Row(children: [
            LikeButton(post.id),
            const SizedBox(width: 8),
            CountButton(
                label: 'Commentaires',
                count: comments.length,
                icon: Icon(Lx.messageCircle, size: 19, color: context.c.muted),
                onTap: () => showComments(context, post.id)),
          ]),
          SectionTitle('Commentaires',
              action: 'Commenter', onAction: () => showComments(context, post.id)),
          if (comments.isEmpty)
            Text('Aucun commentaire pour l’instant.', style: context.t.bodySmall),
          for (final c in comments.reversed.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Avatar(data.user(c.authorId), size: 34),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${data.nameOf(c.authorId)} · ${timeAgo(c.createdAt)}',
                        style: context.t.labelSmall),
                    Text(c.text, style: context.t.bodyMedium),
                  ]),
                ),
              ]),
            ),
        ],
      ),
      bottomNavigationBar: admin
          ? BottomActions(child: ModerationActions(post))
          : !mine && post.isOffer && !Perm.apply(me) && me != null
              ? null
              : BottomActions(
        child: mine
            ? Row(children: [
                Expanded(
                  child: CtButton('Modifier',
                      icon: Lx.pencil,
                      kind: ButtonKind.secondary,
                      expand: true,
                      onPressed: () =>
                          context.push('/publish/${post.type.name}?edit=${post.id}')),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: post.isOffer
                      ? CtButton('Candidatures (${data.applicationsFor(post.id).length})',
                          expand: true,
                          onPressed: () => context.push('/received?post=${post.id}'))
                      : CtButton('Mes annonces',
                          expand: true, onPressed: () => context.push('/my-posts')),
                ),
              ])
            : post.isOffer
                ? ApplyButton(post)
                : author.phonePublic
                    ? CtButton('Appeler ${author.firstName}',
                        icon: Lx.phone,
                        expand: true,
                        onPressed: () => call(context, author.phone))
                    : CtButton('Voir le profil',
                        expand: true, onPressed: () => context.push('/user/${author.id}')),
      ),
    );
  }
}

/// Motif et précisions d'un signalement.
class _ReportSheet extends StatefulWidget {
  const _ReportSheet();
  @override
  State<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends State<_ReportSheet> {
  String? _reason;
  final _details = TextEditingController();

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, bottomGap),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Signaler cette annonce', style: context.t.headlineSmall),
          const SizedBox(height: 14),
          ChoiceWrap(
              options: reportReasons,
              value: _reason,
              onChanged: (x) => setState(() => _reason = x)),
          const SizedBox(height: 14),
          Field(_details, 'Précisions', lines: 2, optional: true),
          const SizedBox(height: 16),
          CtButton('Envoyer le signalement',
              expand: true,
              onPressed: _reason == null
                  ? null
                  : () => Navigator.pop(context, (_reason!, _details.text))),
        ]),
      );
}
