// Centre de notifications : catégories par rôle, regroupement par date et
// présentation propre à chaque événement.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/lucide.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/avatar.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/models.dart';
import '../../shared/providers/providers.dart';
import '../../shared/widgets/status.dart';
import '../applications/applications_screens.dart';

typedef _Filter = (String, bool Function(AppNotification));

List<_Filter> _filtersFor(Role role) {
  bool category(AppNotification n, NotificationCategory c) => n.category == c;
  if (role == Role.admin) {
    return [
      ('Toutes', (_) => true),
      ('Vérifications', (n) => n.route?.startsWith('/admin/company') ?? false),
      ('Modération', (n) => n.route?.startsWith('/post') ?? false),
      ('Inscriptions', (n) => n.route?.startsWith('/admin/user') ?? false),
    ];
  }
  return [
    ('Toutes', (_) => true),
    ('Candidatures', (n) => category(n, NotificationCategory.application)),
    ('Offres', (n) => category(n, NotificationCategory.offer)),
    ('Activité', (n) => category(n, NotificationCategory.activity)),
    ('Compte', (n) => category(n, NotificationCategory.account)),
  ];
}

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});
  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsState();
}

class _NotificationsState extends ConsumerState<NotificationsScreen> {
  int _tab = 0;

  String _group(DateTime d) {
    final now = DateTime.now();
    final days = DateTime(now.year, now.month, now.day)
        .difference(DateTime(d.year, d.month, d.day))
        .inDays;
    return days <= 0 ? 'Aujourd’hui' : (days < 7 ? 'Cette semaine' : 'Plus tôt');
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    final me = data.me;
    if (me == null) return const Missing();
    final repo = ref.read(notificationsProvider);
    final all = data.myNotifications;
    final filters = _filtersFor(me.role);
    final list = all.where(filters[_tab].$2).toList();

    final items = <Widget>[];
    String? group;
    for (var i = 0; i < list.length; i++) {
      final n = list[i];
      if (_group(n.createdAt) != group) {
        group = _group(n.createdAt);
        items.add(SectionTitle(group));
      }
      items.add(Padding(
        key: ValueKey(n.id),
        padding: const EdgeInsets.only(bottom: 12),
        child: Reveal(
          index: i,
          child: Dismissible(
            key: ValueKey('swipe-${n.id}'),
            direction: DismissDirection.endToStart,
            onDismissed: (_) => guard(context, () => repo.remove(n.id)),
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 22),
              decoration: BoxDecoration(
                  color: context.c.danger.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(22)),
              child: Icon(Lx.trash2, color: context.c.danger),
            ),
            child: _NotificationCard(n),
          ),
        ),
      ));
    }

    return CtPage(
      title: 'Notifications',
      children: [
        Row(children: [
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Align(
                key: ValueKey(data.unread),
                alignment: Alignment.centerLeft,
                child: Text(
                    data.unread == 0 ? 'Vous êtes à jour' : '${data.unread} non lue(s)',
                    style: context.t.titleLarge),
              ),
            ),
          ),
          if (data.unread > 0)
            TextButton.icon(
              onPressed: () => guard(context, repo.markAllRead),
              icon: const Icon(Lx.check, size: 16),
              label: const Text('Tout lire'),
            ),
        ]),
        const SizedBox(height: 8),
        FilterBar(
            labels: [
              for (final (label, test) in filters)
                () {
                  final unread = all.where((n) => !n.read && test(n)).length;
                  return unread == 0 ? label : '$label · $unread';
                }(),
            ],
            index: _tab,
            onChanged: (i) => setState(() => _tab = i)),
        if (list.isEmpty)
          const EmptyState(
              icon: Lx.bell,
              title: 'Aucune notification',
              message: 'Les nouveautés de cette catégorie apparaîtront ici.'),
        ...items,
      ],
    );
  }
}

class _NotificationCard extends ConsumerWidget {
  const _NotificationCard(this.n);
  final AppNotification n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dataProvider);
    final repo = ref.read(notificationsProvider);
    final company = data.companyOf(n.actorId);
    final actor = data.user(n.actorId);
    final post = data.post(n.postId);

    // La vérification est mise en valeur sur fond sombre.
    final highlight = n.type == NotificationType.verification && (company?.verified ?? false);
    final ink = highlight ? Colors.white : context.c.ink;
    final muted = highlight ? Colors.white70 : context.c.muted;

    final (icon, tint, label) = switch (n.type) {
      NotificationType.application => (Lx.userPlus, context.c.accent, 'Candidature reçue'),
      NotificationType.status => (Lx.calendarCheck, context.c.goldInk, 'Suivi'),
      NotificationType.interaction => (Lx.heart, context.c.danger, 'Activité'),
      NotificationType.comment => (Lx.messageCircle, const Color(0xFF3D6FB6), 'Commentaire'),
      NotificationType.offer => (Lx.megaphone, context.c.accent, 'Nouvelle offre'),
      NotificationType.verification => (Lx.badgeCheck, Brand.gold, 'Vérification'),
      NotificationType.moderation => (Lx.shield, context.c.danger, 'Modération'),
      NotificationType.admin => (Lx.shieldCheck, const Color(0xFF7C5CBF), 'Administration'),
      NotificationType.info => (Lx.info, context.c.accent, 'Information'),
    };

    Widget badge(double size) => CircleAvatar(
        radius: size / 2,
        backgroundColor: Color.alphaBlend(tint.withValues(alpha: .14), context.c.surface),
        child: Icon(icon, size: size * .52, color: tint));

    final visual = company == null && actor == null
        ? badge(46)
        : SizedBox(
            width: 50,
            height: 50,
            child: Stack(children: [
              company != null ? CompanyMark(company, size: 44) : Avatar(actor, size: 44),
              Positioned(right: 0, bottom: 0, child: badge(22)),
            ]),
          );

    void open() {
      guard(context, () => repo.markRead(n.id));
      if (n.route != null) context.push(n.route!);
    }

    final extra = switch (n.type) {
      NotificationType.status when n.status != null => StatusBadge(n.status!),
      NotificationType.application || NotificationType.offer when post != null => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration:
              BoxDecoration(color: context.c.soft, borderRadius: BorderRadius.circular(12)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Lx.briefcase, size: 14, color: context.c.ink),
            const SizedBox(width: 8),
            Flexible(
              child: Text(post.title,
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: context.t.labelMedium),
            ),
          ]),
        ),
      NotificationType.moderation when post != null => PostStatusTag(post.status),
      _ => null,
    };

    return CtCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
      color: highlight ? context.c.hero : null,
      onTap: open,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        visual,
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              if (!n.read) ...[
                const CircleAvatar(radius: 4, backgroundColor: Brand.gold),
                const SizedBox(width: 6),
              ],
              Flexible(
                child: Text('$label · ${timeAgo(n.createdAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.t.labelSmall!.copyWith(color: muted)),
              ),
            ]),
            const SizedBox(height: 4),
            Text(n.title,
                style: context.t.titleMedium!
                    .copyWith(color: ink, fontWeight: n.read ? FontWeight.w600 : FontWeight.w800)),
            const SizedBox(height: 2),
            Text(n.body,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: context.t.bodyMedium!.copyWith(color: muted)),
            if (extra != null) ...[const SizedBox(height: 10), extra],
          ]),
        ),
        PopupMenuButton<String>(
          tooltip: 'Actions',
          icon: Icon(Lx.ellipsisVertical, size: 18, color: muted),
          onSelected: (a) {
            if (a == 'open') {
              open();
            } else {
              guard(context, () => a == 'read' ? repo.markRead(n.id) : repo.remove(n.id));
            }
          },
          itemBuilder: (_) => [
            if (n.route != null) const PopupMenuItem(value: 'open', child: Text('Ouvrir')),
            if (!n.read) const PopupMenuItem(value: 'read', child: Text('Marquer comme lue')),
            const PopupMenuItem(value: 'delete', child: Text('Supprimer')),
          ],
        ),
      ]),
    );
  }
}
