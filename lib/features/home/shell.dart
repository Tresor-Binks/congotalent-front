import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/lucide.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/ui.dart';
import '../publication/publish_screen.dart';

/// Coquille principale avec la barre de navigation flottante en capsule.
class Shell extends StatelessWidget {
  const Shell(this.shell, {super.key, this.company = false});
  final StatefulNavigationShell shell;

  /// Espace entreprise : mêmes visuels, destinations professionnelles.
  final bool company;

  void _go(int i) {
    HapticFeedback.selectionClick();
    shell.goBranch(i, initialLocation: i == shell.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final items = company
        ? const [
            (Lx.house, 'Accueil'),
            (Lx.briefcase, 'Offres'),
            (Lx.plus, 'Publier'),
            (Lx.users, 'Candidats'),
            (Lx.building2, 'Profil'),
          ]
        : const [
            (Lx.house, 'Accueil'),
            (Lx.compass, 'Explorer'),
            (Lx.plus, 'Publier'),
            (Lx.heart, 'Favoris'),
            (Lx.user, 'Profil'),
          ];
    // Position visuelle (0..4) ↔ branche (0..3), le centre étant « Publier ».
    final selected = shell.currentIndex < 2 ? shell.currentIndex : shell.currentIndex + 1;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom > 0;

    return PopScope(
      // Bouton retour Android : revenir d'abord à l'accueil.
      canPop: shell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) shell.goBranch(0);
      },
      child: Scaffold(
        extendBody: true,
        resizeToAvoidBottomInset: false,
        body: shell,
        bottomNavigationBar: keyboard
            ? null
            : SafeArea(
                minimum: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(34),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.black.withValues(alpha: dark ? .4 : .12),
                              blurRadius: 24,
                              offset: const Offset(0, 8))
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(34),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                          child: Container(
                            height: 68,
                            decoration: BoxDecoration(
                              color: context.c.surface.withValues(alpha: .86),
                              borderRadius: BorderRadius.circular(34),
                              border: Border.all(color: context.c.line),
                            ),
                            child: Stack(children: [
                              AnimatedAlign(
                                duration: const Duration(milliseconds: 320),
                                curve: Curves.easeOutCubic,
                                alignment: Alignment(-1 + selected / 2, 0),
                                child: FractionallySizedBox(
                                  widthFactor: .2,
                                  heightFactor: 1,
                                  child: Padding(
                                    padding: const EdgeInsets.all(6),
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                          color: context.c.accentSoft,
                                          borderRadius: BorderRadius.circular(28)),
                                    ),
                                  ),
                                ),
                              ),
                              Row(children: [
                                for (var i = 0; i < items.length; i++)
                                  Expanded(
                                    child: i == 2
                                        ? _PublishButton(company: company)
                                        : _NavItem(
                                            icon: items[i].$1,
                                            label: items[i].$2,
                                            selected: i == selected,
                                            onTap: () => _go(i < 2 ? i : i - 1),
                                          ),
                                  ),
                              ]),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem(
      {required this.icon, required this.label, required this.selected, required this.onTap});
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? context.c.accent : context.c.muted;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        radius: 34,
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          AnimatedScale(
              scale: selected ? 1.08 : 1,
              duration: const Duration(milliseconds: 200),
              child: Icon(icon, size: 22, color: color)),
          const SizedBox(height: 3),
          Text(label,
              textScaler: TextScaler.noScaling,
              style: context.t.labelSmall!.copyWith(color: color, fontSize: 10.5)),
        ]),
      ),
    );
  }
}

class _PublishButton extends StatefulWidget {
  const _PublishButton({required this.company});
  final bool company;
  @override
  State<_PublishButton> createState() => _PublishButtonState();
}

class _PublishButtonState extends State<_PublishButton> {
  bool _open = false;

  Future<void> _tap() async {
    HapticFeedback.mediumImpact();
    final router = GoRouter.of(context);
    // Une entreprise ne publie que des offres : pas de choix.
    if (widget.company) {
      router.push('/publish/offer');
      return;
    }
    setState(() => _open = true);
    final type = await showCtSheet<String>(
      context,
      (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Que souhaitez-vous publier ?', style: ctx.t.headlineSmall),
          const SizedBox(height: 16),
          PublishChoices(onChoose: (t) => Navigator.pop(ctx, t.name)),
        ]),
      ),
    );
    if (mounted) setState(() => _open = false);
    if (type != null) router.push('/publish/$type');
  }

  @override
  Widget build(BuildContext context) => Center(
        child: Semantics(
          button: true,
          label: 'Publier',
          child: GestureDetector(
            onTap: _tap,
            child: Container(
              width: 54,
              height: 54,
              decoration: const BoxDecoration(
                color: Brand.greenDeep,
                shape: BoxShape.circle,
              ),
              child: AnimatedRotation(
                turns: _open ? .125 : 0,
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutBack,
                child: const Icon(Lx.plus, color: Colors.white, size: 28),
              ),
            ),
          ),
        ),
      );
}
