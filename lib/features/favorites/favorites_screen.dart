import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/lucide.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/models.dart';
import '../../shared/providers/providers.dart';
import '../../shared/widgets/post_card.dart';

class FavoritesScreen extends ConsumerStatefulWidget {
  const FavoritesScreen({super.key});
  @override
  ConsumerState<FavoritesScreen> createState() => _FavoritesState();
}

class _FavoritesState extends ConsumerState<FavoritesScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    final type = _tab == 0 ? PostType.offer : PostType.request;
    final posts = data.db.posts
        .where((p) => p.type == type && data.favorite(p.id) && p.status != PostStatus.hidden)
        .toList();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
              16, 16, 16, navClearance + MediaQuery.paddingOf(context).bottom),
          children: [
            Text('Favoris', style: context.t.displaySmall),
            const SizedBox(height: 14),
            Segmented(
                labels: const ['Offres', 'Demandes'],
                index: _tab,
                onChanged: (i) => setState(() => _tab = i)),
            const SizedBox(height: 14),
            if (data.me == null)
              EmptyState(
                  icon: Lx.bookmark,
                  title: 'Gardez vos annonces',
                  message: 'Connectez-vous pour enregistrer des favoris.',
                  action: 'Se connecter',
                  onAction: () => context.push('/welcome'))
            else if (posts.isEmpty)
              EmptyState(
                  icon: Lx.bookmark,
                  title: 'Aucun favori',
                  message: 'Touchez le marque-page d’une annonce pour la retrouver ici.',
                  action: 'Explorer',
                  onAction: () => context.go('/explore'))
            else
              PostList(posts),
          ],
        ),
      ),
    );
  }
}
