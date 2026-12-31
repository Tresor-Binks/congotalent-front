import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/device_services.dart';
import '../../core/theme/lucide.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/permissions.dart';
import '../../core/widgets/avatar.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/models.dart';
import '../providers/providers.dart';
import 'comments.dart';

/// Vérifie qu'une session existe, sinon invite à se connecter.
bool requireAuth(BuildContext context, WidgetRef ref) {
  if (ref.read(dataProvider).me != null) return true;
  final router = GoRouter.of(context);
  showCtSheet<void>(
    context,
    (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text('Connectez-vous pour continuer', style: ctx.t.headlineSmall, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        Text('Un compte permet de postuler, commenter et publier.',
            textAlign: TextAlign.center, style: ctx.t.bodyMedium),
        const SizedBox(height: 18),
        CtButton('Se connecter', expand: true, onPressed: () {
          Navigator.pop(ctx);
          router.push('/login');
        }),
        const SizedBox(height: 10),
        CtButton('Créer un compte', kind: ButtonKind.secondary, expand: true, onPressed: () {
          Navigator.pop(ctx);
          router.push('/register');
        }),
      ]),
    ),
  );
  return false;
}

String shareMessage(Post p, String author) => '${p.isOffer ? 'Offre' : 'Demande'} sur CongoTalent\n'
    '${p.title} · ${p.city}\n$author\n\n${p.description}';

class LikeButton extends ConsumerWidget {
  const LikeButton(this.postId, {super.key});
  final String postId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dataProvider);
    final liked = data.liked(postId);
    return CountButton(
      label: liked ? 'Retirer mon j’aime' : 'J’aime',
      count: data.likes(postId),
      color: liked ? context.c.danger : context.c.muted,
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        transitionBuilder: (child, a) => ScaleTransition(
            scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack), child: child),
        // Lucide n'ayant pas de cœur plein, l'état actif utilise l'icône pleine.
        child: Icon(liked ? Icons.favorite_rounded : Lx.heart,
            key: ValueKey(liked), size: 19, color: liked ? context.c.danger : context.c.muted),
      ),
      onTap: !Perm.interact(data.me)
          ? null
          : () {
              if (!requireAuth(context, ref)) return;
              HapticFeedback.lightImpact();
              guard(context, () => ref.read(postsProvider).toggleLike(postId));
            },
    );
  }
}

class CountButton extends StatelessWidget {
  const CountButton(
      {super.key, required this.icon, required this.count, required this.label, this.onTap, this.color});
  final Widget icon;
  final int count;
  final String label;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) => Semantics(
        button: onTap != null,
        label: '$label, $count',
        excludeSemantics: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              icon,
              const SizedBox(width: 5),
              Text('$count',
                  style: context.t.labelMedium!.copyWith(color: color ?? context.c.muted)),
            ]),
          ),
        ),
      );
}

class FavoriteButton extends ConsumerWidget {
  const FavoriteButton(this.postId, {super.key});
  final String postId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dataProvider);
    if (!Perm.favorite(data.me)) return const SizedBox.shrink();
    final saved = data.favorite(postId);
    return IconButton(
      tooltip: saved ? 'Retirer des favoris' : 'Ajouter aux favoris',
      icon: Icon(saved ? Icons.bookmark_rounded : Lx.bookmark,
          size: saved ? 24 : 21, color: saved ? Brand.gold : context.c.muted),
      onPressed: () {
        if (!requireAuth(context, ref)) return;
        HapticFeedback.lightImpact();
        guard(context, () => ref.read(postsProvider).toggleFavorite(postId),
            success: saved ? 'Retiré des favoris' : 'Ajouté aux favoris');
      },
    );
  }
}

/// En-tête auteur : entreprise ou personne.
class AuthorRow extends ConsumerWidget {
  const AuthorRow(this.post, {super.key, this.trailing, this.avatarSize = 44});
  final Post post;
  final Widget? trailing;
  final double avatarSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dataProvider);
    final user = data.user(post.authorId);
    final company = data.company(post.companyId);
    final verified = company?.verified ?? user?.verified ?? false;
    return Row(children: [
      InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => context
            .push(company != null ? '/company/${company.id}' : '/user/${post.authorId}'),
        child: company != null
            ? CompanyMark(company, size: avatarSize)
            : Avatar(user, size: avatarSize),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Flexible(
                child: Text(data.authorName(post),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: context.t.titleSmall)),
            if (verified) const VerifiedMark(),
          ]),
          Text(timeAgo(post.createdAt), style: context.t.labelSmall),
        ]),
      ),
      ?trailing,
    ]);
  }
}

class PostCard extends ConsumerWidget {
  const PostCard(this.post, {super.key, this.preview = false});
  final Post post;

  /// Aperçu avant publication : mêmes visuels, actions désactivées.
  final bool preview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dataProvider);
    final salary = salaryLabel(post.salaryMin, post.salaryMax);
    final offer = post.isOffer;

    final card = CtCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
      onTap: preview ? null : () => context.push('/post/${post.id}'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AuthorRow(post,
            avatarSize: offer ? 44 : 52, trailing: FavoriteButton(post.id)),
        const SizedBox(height: 14),
        if (!offer) ...[
          Text('RECHERCHE UN POSTE',
              style: context.t.labelSmall!
                  .copyWith(color: context.c.goldInk, letterSpacing: 1.1, fontSize: 10.5)),
          const SizedBox(height: 4),
        ],
        Text(post.title, style: context.t.titleLarge),
        const SizedBox(height: 6),
        Text(post.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.t.bodyMedium!.copyWith(color: context.c.muted)),
        const SizedBox(height: 12),
        Wrap(spacing: 6, runSpacing: 6, children: [
          Tag(post.city, icon: Lx.mapPin),
          Tag(post.contract, icon: Lx.briefcase),
          Tag(post.experience, icon: Lx.trendingUp),
          Tag(post.sector),
          if (offer && post.companyId == null)
            Tag('Particulier',
                icon: Lx.user,
                color: context.c.goldInk,
                background: context.c.goldInk.withValues(alpha: .12)),
          if (!offer && post.availability.isNotEmpty)
            Tag('Dispo. ${post.availability.toLowerCase()}',
                color: context.c.accent, background: context.c.accentSoft),
        ]),
        if (!offer && post.skills.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(post.skills.take(4).join('  ·  '), style: context.t.titleSmall),
        ],
        if (salary != null) ...[
          const SizedBox(height: 14),
          Text.rich(TextSpan(children: [
            TextSpan(text: salary, style: context.t.titleMedium),
            TextSpan(text: offer ? '  / mois' : '  souhaités', style: context.t.bodySmall),
          ])),
        ],
        const SizedBox(height: 10),
        const Divider(),
        IgnorePointer(
          ignoring: preview,
          child: Row(children: [
            LikeButton(post.id),
            CountButton(
              label: 'Commentaires',
              count: data.comments(post.id).length,
              icon: Icon(Lx.messageCircle, size: 19, color: context.c.muted),
              onTap: () => showComments(context, post.id),
            ),
            CountButton(
              label: 'Vues',
              count: post.views,
              icon: Icon(Lx.eye, size: 19, color: context.c.muted),
            ),
            const Spacer(),
            Builder(
              builder: (ctx) => CtIconButton(Lx.share2,
                  label: 'Partager',
                  color: context.c.muted,
                  onTap: () => shareText(ctx, shareMessage(post, data.authorName(post)))),
            ),
          ]),
        ),
        if (offer && !preview && post.authorId != data.db.sessionUserId)
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: Row(children: [
              Expanded(
                child: CtButton('Voir les détails',
                    kind: ButtonKind.secondary,
                    compact: true,
                    onPressed: () => context.push('/post/${post.id}')),
              ),
              const SizedBox(width: 10),
              Expanded(child: ApplyButton(post, compact: true)),
            ]),
          ),
      ]),
    );
    return preview ? IgnorePointer(child: card) : card;
  }
}

class ApplyButton extends ConsumerWidget {
  const ApplyButton(this.post, {super.key, this.compact = false});
  final Post post;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dataProvider);
    // Les entreprises et l'administrateur ne postulent pas.
    if (data.me != null && !Perm.apply(data.me)) return const SizedBox.shrink();
    final applied = data.hasApplied(post.id);
    final closed = post.status != PostStatus.active;
    return CtButton(
      applied ? 'Déjà postulé' : (closed ? 'Offre fermée' : 'Postuler'),
      icon: applied ? Lx.check : Lx.send,
      compact: compact,
      expand: true,
      onPressed: applied || closed
          ? null
          : () {
              if (requireAuth(context, ref)) context.push('/apply/${post.id}');
            },
    );
  }
}

/// Liste de publications avec état vide.
class PostList extends StatelessWidget {
  const PostList(this.posts, {super.key});
  final List<Post> posts;
  @override
  Widget build(BuildContext context) => Column(children: [
        for (var i = 0; i < posts.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Reveal(key: ValueKey(posts[i].id), index: i, child: PostCard(posts[i])),
          ),
      ]);
}
