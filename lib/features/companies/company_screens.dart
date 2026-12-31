import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/device_services.dart';
import '../../core/theme/lucide.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/models.dart';
import '../../shared/providers/providers.dart';
import '../../shared/widgets/post_card.dart';
import '../../shared/widgets/status.dart';
import '../company_space/pro_screens.dart';

/// Profil public d'une entreprise.
class CompanyScreen extends ConsumerWidget {
  const CompanyScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dataProvider);
    final c = data.company(id);
    if (c == null) return const Missing();
    final mine = c.ownerId == data.db.sessionUserId;
    final admin = data.me?.isAdmin ?? false;
    if (!c.isActive && !mine && !admin) return const Missing();
    final offers = data.feed(PostType.offer).where((p) => p.companyId == id).toList();

    Widget section(String title, String text) => text.isEmpty
        ? const SizedBox.shrink()
        : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SectionTitle(title),
            Text(text, style: context.t.bodyLarge),
          ]);

    return CtPage(
      title: 'Entreprise',
      actions: [
        if (mine)
          CtIconButton(Lx.pencil, label: 'Modifier', onTap: () => context.push('/pro/edit')),
        const SizedBox(width: 8),
      ],
      children: [
        CompanyBanner(c),
        const SizedBox(height: 14),
        Row(children: [
          Flexible(child: Text(c.name, style: context.t.headlineMedium)),
          if (c.verified) const VerifiedMark(size: 20),
        ]),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          Tag(c.sector),
          Tag(c.city, icon: Lx.mapPin),
          Tag(c.size, icon: Lx.users),
        ]),
        if (c.verified || mine || admin) ...[const SizedBox(height: 8), VerificationTag(c)],
        section('Description', c.description),
        section('Présentation', c.presentation),
        section('Missions et activités', c.missions),
        const SectionTitle('Informations publiques'),
        MenuGroup(children: [
          MenuTile(Lx.mapPin, c.address.isEmpty ? c.city : c.address,
              trailing: const SizedBox.shrink(), onTap: () {}),
          if (c.email.isNotEmpty)
            MenuTile(Lx.mail, c.email,
                onTap: () => openUri(context, Uri(scheme: 'mailto', path: c.email))),
          if (c.phone.isNotEmpty) MenuTile(Lx.phone, c.phone, onTap: () => call(context, c.phone)),
          if (c.website.isNotEmpty)
            MenuTile(Lx.globe, c.website,
                onTap: () => openUri(
                    context,
                    Uri.parse(c.website.startsWith('http') ? c.website : 'https://${c.website}'))),
          if (c.socials.isNotEmpty)
            MenuTile(Lx.link2, c.socials,
                subtitle: 'Toucher pour partager', onTap: () => shareText(context, c.socials)),
        ]),
        const SectionTitle('Offres actives'),
        if (offers.isEmpty) Text('Aucune offre active.', style: context.t.bodySmall),
        PostList(offers),
      ],
    );
  }
}
