import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/lucide.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/avatar.dart';
import '../../core/widgets/illustrations.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/models.dart';
import '../../shared/providers/providers.dart';
import '../../shared/widgets/post_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeState();
}

class _HomeState extends ConsumerState<HomeScreen> {
  int _tab = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Court squelette, comme lors d'un futur appel réseau.
  Future<void> _load() async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _refresh() async {
    setState(() => _loading = true);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    final me = data.me;
    final type = _tab == 0 ? PostType.offer : PostType.request;
    final posts = data.feed(type);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: RefreshIndicator(
          onRefresh: _refresh,
          child: CustomScrollView(slivers: [
            SliverToBoxAdapter(child: _Header(me: me, unread: data.unread)),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              sliver: SliverToBoxAdapter(
                child: Row(children: [
                  Expanded(
                    child: Segmented(
                        labels: const ['Offres', 'Demandes'],
                        index: _tab,
                        onChanged: (i) => setState(() => _tab = i)),
                  ),
                  const SizedBox(width: 10),
                  CtIconButton(Lx.slidersHorizontal,
                      label: 'Filtres',
                      filled: true,
                      onTap: () => context.push('/search?type=${type.name}&filters=1')),
                ]),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                  16, 0, 16, navClearance + MediaQuery.paddingOf(context).bottom),
              sliver: _loading
                  ? SliverList.list(children: const [
                      SkeletonCard(),
                      SizedBox(height: 14),
                      SkeletonCard(),
                    ])
                  : posts.isEmpty
                      ? const SliverToBoxAdapter(
                          child: EmptyState(
                              icon: Lx.inbox,
                              title: 'Rien pour le moment',
                              message: 'Les nouvelles annonces apparaîtront ici.'))
                      : SliverList.separated(
                          itemCount: posts.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 14),
                          itemBuilder: (_, i) => Reveal(
                              key: ValueKey(posts[i].id), index: i, child: PostCard(posts[i])),
                        ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.me, required this.unread});
  final AppUser? me;
  final int unread;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.c.hero,
        borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(36), bottomRight: Radius.circular(12)),
      ),
      padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 10, 16, 22),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Wordmark(size: 19, onDark: true),
          const Spacer(),
          CtIconButton(Lx.bell,
              label: 'Notifications',
              color: Colors.white,
              badge: unread,
              onTap: () => context.push('/notifications')),
          const SizedBox(width: 4),
          Semantics(
            button: true,
            label: 'Mon profil',
            child: GestureDetector(
                onTap: () => context.go('/profile'), child: Avatar(me, size: 40)),
          ),
        ]),
        const SizedBox(height: 18),
        const Ribbon(width: 40),
        const SizedBox(height: 10),
        Text(me == null ? 'Bienvenue' : 'Bonjour ${me!.firstName},',
            style: context.t.bodyMedium!.copyWith(color: Colors.white70)),
        Text('Quelle opportunité aujourd’hui ?',
            style: context.t.headlineMedium!.copyWith(color: Colors.white)),
        const SizedBox(height: 18),
        Semantics(
          button: true,
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => context.push('/search'),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                child: Row(children: [
                  const Icon(Lx.search, size: 20, color: Brand.navy),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('Métier, compétence, ville…',
                        overflow: TextOverflow.ellipsis,
                        style: context.t.bodyMedium!.copyWith(color: Brand.slate)),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
