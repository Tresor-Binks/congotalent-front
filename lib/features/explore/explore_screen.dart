import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/lucide.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/models.dart';
import '../../shared/providers/providers.dart';
import '../../shared/widgets/post_card.dart';

const sectorIcons = [
  Lx.monitor, Lx.clipboardList, Lx.shoppingBag, Lx.truck, Lx.hardHat, Lx.factory,
  Lx.heartPulse, Lx.bookOpen, Lx.utensils, Lx.zap, Lx.wrench, Lx.handHelping, Lx.shapes,
];

String searchLocation({String? q, String? sector, PostType? type}) => Uri(
      path: '/search',
      queryParameters: {'q': ?q, 'sector': ?sector, 'type': ?type?.name},
    ).toString();

class ExploreScreen extends ConsumerWidget {
  const ExploreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dataProvider);
    final feed = data.feed();
    final popular = [...feed]
      ..sort((a, b) => (b.views + data.likes(b.id) * 10).compareTo(a.views + data.likes(a.id) * 10));
    final recent = data.db.recentSearches;

    Widget strip(List<Post> posts) => SizedBox(
          height: 156 * MediaQuery.textScalerOf(context).scale(1),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: posts.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, i) => SizedBox(width: 236, child: MiniPost(posts[i])),
          ),
        );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 16, 16, navClearance + MediaQuery.paddingOf(context).bottom),
          children: [
            Text('Explorer', style: context.t.displaySmall),
            const SizedBox(height: 14),
            TextField(
              readOnly: true,
              onTap: () => context.push('/search'),
              decoration: const InputDecoration(
                  hintText: 'Rechercher une opportunité', prefixIcon: Icon(Lx.search, size: 20)),
            ),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 4, children: [
              for (final s in ['Technicien', 'Chauffeur', 'Développeur', 'Comptable', 'Stage'])
                ActionChip(
                  label: Text(s),
                  labelStyle: context.t.labelMedium,
                  backgroundColor: context.c.surface,
                  side: BorderSide(color: context.c.line),
                  onPressed: () => context.push(searchLocation(q: s)),
                ),
            ]),
            if (recent.isNotEmpty) ...[
              SectionTitle('Recherches récentes', action: 'Effacer', onAction: () {
                final local = ref.read(databaseProvider);
                local.db.recentSearches.clear();
                local.commit();
              }),
              for (final q in recent.take(4))
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Lx.history, size: 18, color: context.c.muted),
                  title: Text(q, style: context.t.titleSmall),
                  onTap: () => context.push(searchLocation(q: q)),
                ),
            ],
            const SectionTitle('Catégories'),
            GridView.builder(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 220,
                  mainAxisExtent: 108 * MediaQuery.textScalerOf(context).scale(1),
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10),
              itemCount: data.db.sectors.length,
              itemBuilder: (_, i) {
                final count = feed.where((p) => p.sector == data.db.sectors[i]).length;
                return CtCard(
                  padding: const EdgeInsets.all(12),
                  onTap: () => context.push(searchLocation(sector: data.db.sectors[i])),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Icon(i < sectorIcons.length ? sectorIcons[i] : Lx.shapes, size: 20, color: context.c.accent),
                      const Spacer(),
                      Text('$count', style: context.t.labelSmall),
                    ]),
                    const Spacer(),
                    Text(data.db.sectors[i],
                        maxLines: 2, overflow: TextOverflow.ellipsis, style: context.t.titleSmall),
                  ]),
                );
              },
            ),
            SectionTitle('Offres récentes',
                action: 'Tout voir',
                onAction: () => context.push(searchLocation(type: PostType.offer))),
            strip(data.feed(PostType.offer).take(6).toList()),
            SectionTitle('Demandes récentes',
                action: 'Tout voir',
                onAction: () => context.push(searchLocation(type: PostType.request))),
            strip(data.feed(PostType.request).take(6).toList()),
            const SectionTitle('Annonces populaires'),
            PostList(popular.take(3).toList()),
          ],
        ),
      ),
    );
  }
}

/// Carte compacte pour les carrousels.
class MiniPost extends ConsumerWidget {
  const MiniPost(this.post, {super.key});
  final Post post;

  @override
  Widget build(BuildContext context, WidgetRef ref) => CtCard(
        padding: const EdgeInsets.all(14),
        onTap: () => context.push('/post/${post.id}'),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
              child: Text(ref.watch(dataProvider).authorName(post),
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: context.t.labelSmall),
            ),
            Icon(post.isOffer ? Lx.briefcase : Lx.user, size: 15, color: context.c.accent),
          ]),
          const SizedBox(height: 8),
          Text(post.title,
              maxLines: 2, overflow: TextOverflow.ellipsis, style: context.t.titleMedium),
          const Spacer(),
          Row(children: [
            Flexible(child: Tag(post.city, icon: Lx.mapPin)),
            const SizedBox(width: 6),
            Tag(post.contract),
          ]),
        ]),
      );
}
