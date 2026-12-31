import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/lucide.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/illustrations.dart';
import '../../core/widgets/ui.dart';
import '../../shared/providers/providers.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});
  @override
  ConsumerState<SplashScreen> createState() => _SplashState();
}

class _SplashState extends ConsumerState<SplashScreen> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..forward();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2000), () {
      if (!mounted) return;
      final data = ref.read(dataProvider);
      context.go(!data.db.onboardingDone
          ? '/onboarding'
          : data.me == null
              ? '/welcome'
              : '/');
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curve = CurvedAnimation(parent: _a, curve: Curves.easeOutCubic);
    final width = MediaQuery.sizeOf(context).width;
    // Fond blanc dans les deux thèmes pour que le logo s'y fonde sans retouche.
    return Scaffold(
      backgroundColor: const Color(0xFFFEFEFE),
      body: Center(
        child: FadeTransition(
          opacity: curve,
          child: ScaleTransition(
            scale: Tween(begin: .94, end: 1.0).animate(curve),
            child: OfficialLogo(size: width.clamp(240, 420).toDouble()),
          ),
        ),
      ),
    );
  }
}

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingState();
}

class _OnboardingState extends ConsumerState<OnboardingScreen> {
  final _pages = PageController();
  int _page = 0;

  static const _texts = [
    ('Découvrez les opportunités',
        'Des offres à Pointe-Noire, Brazzaville, Dolisie et partout au Congo.'),
    ('Publiez offres et demandes',
        'Un seul compte pour recruter comme pour chercher un emploi.'),
    ('Connectez talents et employeurs',
        'Postulez, suivez vos candidatures et échangez autour des annonces.'),
  ];

  void _finish() {
    final local = ref.read(databaseProvider);
    local.db.onboardingDone = true;
    local.commit();
    context.go('/welcome');
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 12, 0),
              child: Row(children: [
                const Wordmark(),
                const Spacer(),
                TextButton(onPressed: _finish, child: const Text('Ignorer')),
              ]),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                itemCount: 3,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(child: Center(child: OnboardingArt(i))),
                    const Ribbon(),
                    const SizedBox(height: 16),
                    Text(_texts[i].$1, style: context.t.displaySmall),
                    const SizedBox(height: 12),
                    Text(_texts[i].$2,
                        style: context.t.bodyLarge!.copyWith(color: context.c.muted)),
                    const SizedBox(height: 24),
                  ]),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
              child: Row(children: [
                for (var i = 0; i < 3; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.only(right: 6),
                    width: i == _page ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                        color: i == _page ? context.c.accent : context.c.line,
                        borderRadius: BorderRadius.circular(8)),
                  ),
                const Spacer(),
                CtButton(
                  _page == 2 ? 'Commencer' : 'Suivant',
                  icon: Lx.arrowRight,
                  onPressed: _page == 2
                      ? _finish
                      : () {
                          _pages.nextPage(
                              duration: const Duration(milliseconds: 320),
                              curve: Curves.easeOutCubic);
                        },
                ),
              ]),
            ),
          ]),
        ),
      );
}
