// Illustrations vectorielles et ruban tricolore.

import 'package:material_ui/material_ui.dart';

import '../theme/lucide.dart';
import '../theme/theme.dart';
import 'avatar.dart';
import '../../data/models/models.dart';

/// Ruban vert-or-rouge, clin d'œil discret au logo (sans le reproduire).
class Ribbon extends StatelessWidget {
  const Ribbon({super.key, this.width = 56});
  final double width;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        height: 4,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: const Row(children: [
            Expanded(flex: 5, child: ColoredBox(color: Brand.green)),
            Expanded(flex: 3, child: ColoredBox(color: Brand.gold)),
            Expanded(flex: 1, child: ColoredBox(color: Brand.red)),
          ]),
        ),
      );
}

/// Symbole « CT » (assets/logo/icon.png), affiché tel quel sur sa tuile blanche.
class AppIcon extends StatelessWidget {
  const AppIcon({super.key, this.size = 32});
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Logo CongoTalent',
        image: true,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size * .24),
          // Fond transparent : la tuile blanche garde le bleu lisible sur fond sombre.
          child: ColoredBox(
            color: Colors.white,
            child: Image.asset('assets/logo/icon.png',
                width: size, height: size, fit: BoxFit.contain, filterQuality: FilterQuality.medium),
          ),
        ),
      );
}

/// Le logo officiel complet, affiché tel quel. Son fond clair est conservé : en mode
/// sombre il est simplement posé sur une plaque claire.
class OfficialLogo extends StatelessWidget {
  const OfficialLogo({super.key, this.size = 220});
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Logo CongoTalent',
        image: true,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size * .14),
          child: Image.asset('assets/logo/congotalent_logo.jpg',
              width: size, height: size, fit: BoxFit.contain, filterQuality: FilterQuality.medium),
        ),
      );
}

/// Nom de l'application en typographie de l'interface.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.size = 20, this.onDark = false});
  final double size;
  final bool onDark;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        AppIcon(size: size * 2),
        SizedBox(width: size * .45),
        Text.rich(
        TextSpan(children: [
          TextSpan(text: 'Congo', style: TextStyle(color: onDark ? Colors.white : context.c.ink)),
          TextSpan(
              text: 'Talent',
              style: TextStyle(color: onDark ? const Color(0xFF4FD488) : context.c.accent)),
        ]),
        style: TextStyle(
            fontFamily: 'Manrope',
            fontSize: size,
            fontWeight: FontWeight.w800,
            letterSpacing: -.5),
      ),
      ]);
}

AppUser _face(String id) => AppUser(
    id: id,
    firstName: '',
    lastName: '',
    email: '',
    phone: '',
    city: '',
    passwordDigest: '',
    createdAt: DateTime(2026));

/// Composition de cartes flottantes pour l'onboarding (page 0, 1 ou 2).
class OnboardingArt extends StatelessWidget {
  const OnboardingArt(this.page, {super.key});
  final int page;

  Widget _chip(BuildContext context, IconData icon, String label, String sub, Color color) =>
      Container(
        width: 214,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: context.c.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: context.c.line),
          boxShadow: [
            BoxShadow(
                color: Brand.navy.withValues(alpha: .10),
                blurRadius: 22,
                offset: const Offset(0, 10))
          ],
        ),
        child: Row(children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, size: 19, color: color == Brand.gold ? Brand.navy : Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: context.t.titleSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(sub, style: context.t.labelSmall, maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final cards = [
      [
        (Lx.zap, 'Maintenance', 'Pointe-Noire · CDI', Brand.navy),
        (Lx.monitor, 'Développement mobile', 'Brazzaville · CDI', Brand.green),
        (Lx.bookOpen, 'Cours particuliers', 'Oyo · Temps partiel', Brand.gold),
      ],
      [
        (Lx.megaphone, 'Je recrute', 'Publier une offre', Brand.green),
        (Lx.briefcase, 'Je cherche', 'Publier une demande', Brand.navy),
        (Lx.circleCheck, 'Annonce publiée', 'Visible dans le fil', Brand.gold),
      ],
      [
        (Lx.send, 'Candidature envoyée', 'CV joint', Brand.navy),
        (Lx.calendarCheck, 'Entretien planifié', 'Lundi, 9 h', Brand.gold),
        (Lx.messageCircle, 'Nouveau commentaire', 'Il y a 2 min', Brand.green),
      ],
    ][page];
    return ExcludeSemantics(
      child: FittedBox(
        child: SizedBox(
          width: 320,
          height: 300,
          child: Stack(children: [
            Positioned(
              left: 40,
              top: 30,
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(color: context.c.soft, shape: BoxShape.circle),
              ),
            ),
            Positioned(left: 8, top: 28, child: _chip(context, cards[0].$1, cards[0].$2, cards[0].$3, cards[0].$4)),
            Positioned(right: 0, top: 112, child: _chip(context, cards[1].$1, cards[1].$2, cards[1].$3, cards[1].$4)),
            Positioned(left: 32, top: 198, child: _chip(context, cards[2].$1, cards[2].$2, cards[2].$3, cards[2].$4)),
            Positioned(right: 18, top: 22, child: Avatar(_face('art$page-a'), size: 62)),
            Positioned(left: 6, top: 124, child: Avatar(_face('art$page-b'), size: 50)),
            Positioned(right: 16, top: 214, child: Avatar(_face('art$page-c'), size: 56)),
          ]),
        ),
      ),
    );
  }
}
