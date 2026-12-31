import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/lucide.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/models.dart';
import '../../shared/providers/providers.dart';
import '../../shared/widgets/status.dart';

class MyPostsScreen extends ConsumerStatefulWidget {
  const MyPostsScreen({super.key});
  @override
  ConsumerState<MyPostsScreen> createState() => _MyPostsState();
}

class _MyPostsState extends ConsumerState<MyPostsScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    final me = data.me;
    if (me == null) return const Missing();
    final type = _tab == 0 ? PostType.offer : PostType.request;
    final posts = data.postsBy(me.id).where((p) => p.type == type).toList();
    final repo = ref.read(postsProvider);

    return CtPage(title: 'Mes annonces', children: [
      Segmented(
          labels: const ['Offres', 'Demandes'],
          index: _tab,
          onChanged: (i) => setState(() => _tab = i)),
      const SizedBox(height: 16),
      if (posts.isEmpty)
        EmptyState(
            icon: Lx.megaphone,
            title: 'Aucune annonce',
            message: 'Publiez votre première annonce.',
            action: 'Publier',
            onAction: () => context.push('/publish/${type.name}')),
      for (final p in posts)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: CtCard(
            onTap: () => context.push('/post/${p.id}'),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                PostStatusTag(p.status),
                const Spacer(),
                Text(timeAgo(p.createdAt), style: context.t.labelSmall),
              ]),
              const SizedBox(height: 10),
              Text(p.title, style: context.t.titleMedium),
              const SizedBox(height: 6),
              Text(
                  '${p.views} vues · ${data.likes(p.id)} j’aime · ${data.comments(p.id).length} commentaires'
                  '${p.isOffer ? ' · ${data.applicationsFor(p.id).length} candidatures' : ''}',
                  style: context.t.bodySmall),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                CtButton('Modifier',
                    icon: Lx.pencil,
                    compact: true,
                    kind: ButtonKind.secondary,
                    onPressed: () => context.push('/publish/${p.type.name}?edit=${p.id}')),
                if (p.status == PostStatus.active || p.status == PostStatus.closed)
                  CtButton(
                    p.status == PostStatus.active ? 'Fermer' : 'Réactiver',
                    icon: p.status == PostStatus.active ? Lx.lock : Lx.rotateCcw,
                    compact: true,
                    kind: ButtonKind.secondary,
                    onPressed: () => guard(
                        context,
                        () => repo.setStatus(
                            p.id,
                            p.status == PostStatus.active
                                ? PostStatus.closed
                                : PostStatus.active)),
                  ),
                if (p.isOffer)
                  CtButton('Candidatures',
                      icon: Lx.users,
                      compact: true,
                      kind: ButtonKind.secondary,
                      onPressed: () => context.push('/received?post=${p.id}')),
                CtButton('Supprimer',
                    icon: Lx.trash2, compact: true, kind: ButtonKind.danger, onPressed: () async {
                  final ok = await confirm(context,
                      title: 'Supprimer l’annonce ?',
                      message: 'Ses commentaires et candidatures seront aussi supprimés.',
                      action: 'Supprimer',
                      danger: true);
                  if (ok && context.mounted) {
                    await guard(context, () => repo.delete(p.id), success: 'Annonce supprimée.');
                  }
                }),
              ]),
              if (p.status == PostStatus.hidden)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text('Masquée par la modération.', style: context.t.bodySmall),
                ),
            ]),
          ),
        ),
    ]);
  }
}
