import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/utils/permissions.dart';
import '../data/models/models.dart';
import '../features/administration/admin_pages.dart';
import '../features/administration/admin_screen.dart';
import '../features/applications/applications_screens.dart';
import '../features/applications/apply_screen.dart';
import '../features/authentication/auth_screens.dart';
import '../features/companies/company_form.dart';
import '../features/companies/company_screens.dart';
import '../features/company_space/pro_screens.dart';
import '../features/explore/explore_screen.dart';
import '../features/explore/search_screen.dart';
import '../features/favorites/favorites_screen.dart';
import '../features/home/home_screen.dart';
import '../features/home/shell.dart';
import '../features/notifications/notifications_screen.dart';
import '../features/onboarding/onboarding_screens.dart';
import '../features/posts/post_detail_screen.dart';
import '../features/profile/edit_profile_screen.dart';
import '../features/profile/profile_screens.dart';
import '../features/publication/my_posts_screen.dart';
import '../features/publication/publish_screen.dart';
import '../features/settings/settings_screens.dart';
import '../shared/providers/providers.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(dataProvider, (_, _) => refresh.value++);

  GoRoute route(String path, Widget Function(GoRouterState s) build) =>
      GoRoute(path: path, builder: (_, s) => build(s));
  StatefulShellBranch branch(String path, Widget screen) =>
      StatefulShellBranch(routes: [route(path, (_) => screen)]);

  final router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    errorBuilder: (_, _) => const HomeScreen(),
    redirect: (_, state) => guardRoute(ref.read(dataProvider).me, state.uri.path),
    routes: [
      route('/splash', (_) => const SplashScreen()),
      route('/onboarding', (_) => const OnboardingScreen()),
      route('/welcome', (_) => const WelcomeScreen()),
      route('/login', (_) => const LoginScreen()),
      route('/register', (_) => const RegisterScreen()),
      route('/register/personal', (_) => const RegisterPersonalScreen()),
      route('/register/company', (_) => const RegisterCompanyScreen()),
      route('/registered', (_) => const RegisteredScreen()),
      route('/forgot', (_) => const ForgotScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => Shell(shell),
        branches: [
          branch('/', const HomeScreen()),
          branch('/explore', const ExploreScreen()),
          branch('/favorites', const FavoritesScreen()),
          branch('/profile', const ProfileScreen()),
        ],
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => Shell(shell, company: true),
        branches: [
          branch('/pro', const ProDashboard()),
          branch('/pro/offers', const ProOffersScreen()),
          branch('/pro/candidates', const ReceivedScreen(tab: true)),
          branch('/pro/profile', const ProProfileScreen()),
        ],
      ),
      route('/pro/edit', (_) => const CompanyEditScreen()),
      route('/pro/verification', (_) => const VerificationScreen()),
      route('/search', (s) {
        final q = s.uri.queryParameters;
        return SearchScreen(
          query: q['q'] ?? '',
          sector: q['sector'],
          type: q['type'] == null ? null : PostType.values.byName(q['type']!),
          openFilters: q['filters'] == '1',
        );
      }),
      route('/post/:id', (s) => PostDetailScreen(s.pathParameters['id']!)),
      route('/publish/:type', (s) => PublishScreen(
          type: PostType.values.byName(s.pathParameters['type']!),
          editId: s.uri.queryParameters['edit'])),
      route('/published/:id', (s) => PublishedScreen(s.pathParameters['id']!)),
      route('/my-posts', (_) => const MyPostsScreen()),
      route('/user/:id', (s) => PublicProfileScreen(s.pathParameters['id']!)),
      route('/profile/edit', (_) => const EditProfileScreen()),
      route('/cv', (_) => const CvScreen()),
      route('/company/:id', (s) => CompanyScreen(s.pathParameters['id']!)),
      route('/apply/:postId', (s) => ApplyScreen(s.pathParameters['postId']!)),
      route('/applications', (_) => const MyApplicationsScreen()),
      route('/application/:id', (s) => ApplicationDetailScreen(s.pathParameters['id']!)),
      route('/received', (s) => ReceivedScreen(postId: s.uri.queryParameters['post'])),
      route('/notifications', (_) => const NotificationsScreen()),
      route('/settings', (_) => const SettingsScreen()),
      route('/settings/password', (_) => const PasswordScreen()),
      route('/legal/:page', (s) => LegalScreen(s.pathParameters['page']!)),
      route('/admin', (_) => const AdminDashboard()),
      route('/admin/users', (_) => const AdminUsersScreen()),
      route('/admin/user/:id', (s) => AdminUserScreen(s.pathParameters['id']!)),
      route('/admin/companies', (_) => const AdminCompaniesScreen()),
      route('/admin/company/:id', (s) => AdminCompanyScreen(s.pathParameters['id']!)),
      route('/admin/moderation', (_) => const ModerationScreen()),
      route('/admin/journal', (_) => const JournalScreen()),
      route('/admin/settings', (_) => const AdminSettingsScreen()),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
