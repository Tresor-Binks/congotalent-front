import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/constants.dart';
import '../../core/theme/lucide.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/validators.dart' as v;
import '../../core/widgets/illustrations.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/models.dart';
import '../../shared/providers/providers.dart';
import '../authentication/auth_screens.dart';
import '../../app/device_web.dart' if (dart.library.io) '../../app/device_io.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dataProvider);
    final me = data.me;
    final local = ref.read(databaseProvider);

    void save(void Function(AppUser u) change) {
      change(me!);
      guard(context, () => ref.read(profilesProvider).saveUser(me));
    }

    Widget toggle(String label, bool value, ValueChanged<bool> onChanged, [String? sub]) =>
        SwitchListTile.adaptive(
          value: value,
          onChanged: onChanged,
          activeTrackColor: context.c.accent,
          title: Text(label, style: context.t.titleSmall),
          subtitle: sub == null ? null : Text(sub, style: context.t.bodySmall),
        );

    final company = me?.isCompany ?? false;
    final notif = {
      NotificationType.application: 'Candidatures reçues',
      if (!company) NotificationType.status: 'Suivi de mes candidatures',
      if (!company) NotificationType.offer: 'Nouvelles offres près de moi',
      NotificationType.verification: 'Compte et vérification',
      NotificationType.moderation: 'Modération',
      NotificationType.interaction: 'Interactions',
      NotificationType.comment: 'Commentaires',
      NotificationType.info: 'Informations générales',
    };

    return CtPage(title: 'Paramètres', children: [
      if (me != null) ...[
        const SectionTitle('Compte'),
        MenuGroup(children: [
          if (company) ...[
            MenuTile(Lx.building2, 'Informations, logo et couverture',
                onTap: () => context.push('/pro/edit')),
            MenuTile(Lx.shieldCheck, 'Vérification et documents',
                onTap: () => context.push('/pro/verification')),
          ] else if (!me.isAdmin)
            MenuTile(Lx.user, 'Modifier mon profil', onTap: () => context.push('/profile/edit')),
          MenuTile(Lx.keyRound, 'Modifier mon mot de passe',
              onTap: () => context.push('/settings/password')),
        ]),
      ],
      const SectionTitle('Apparence'),
      MenuGroup(children: [
        toggle('Mode sombre', data.db.themeMode == 'dark', (x) {
          local.db.themeMode = x ? 'dark' : 'light';
          local.commit();
        }),
      ]),
      if (me != null) ...[
        const SectionTitle('Notifications'),
        MenuGroup(children: [
          for (final e in notif.entries)
            toggle(e.value, me.wants(e.key),
                (x) => save((u) => u.notificationPrefs[e.key.name] = x)),
        ]),
        if (me.isPersonal) const SectionTitle('Confidentialité'),
        if (me.isPersonal) MenuGroup(children: [
          toggle('Numéro de téléphone visible', me.phonePublic,
              (x) => save((u) => u.phonePublic = x),
              'Les recruteurs auxquels vous postulez le voient toujours.'),
          toggle('Adresse e-mail visible', me.emailPublic, (x) => save((u) => u.emailPublic = x)),
          toggle('Parcours visible sur mon profil', me.profileSearchable,
              (x) => save((u) => u.profileSearchable = x)),
        ]),
      ],
      if (kIsWeb) ...[
        const SectionTitle('Application'),
        MenuGroup(children: [
          if (canInstall)
            MenuTile(Lx.download, 'Installer l’application', onTap: showInstall),
          if (me != null)
            MenuTile(Lx.bell, 'Notifications sur cet appareil', onTap: showPushSettings),
        ]),
      ],
      const SectionTitle('Informations'),
      MenuGroup(children: [
        MenuTile(Lx.fileText, 'Conditions d’utilisation',
            onTap: () => context.push('/legal/terms')),
        MenuTile(Lx.shield, 'Politique de confidentialité',
            onTap: () => context.push('/legal/privacy')),
        MenuTile(Lx.info, 'À propos de CongoTalent', onTap: () => context.push('/legal/about')),
        MenuTile(Lx.smartphone, 'Version',
            trailing: Text(appVersion, style: context.t.bodySmall),
            onTap: () => toast(context, 'CongoTalent $appVersion')),
      ]),
      if (me != null) ...[
        const SectionTitle('Session'),
        MenuGroup(children: [
          MenuTile(Lx.logOut, 'Se déconnecter', danger: true, onTap: () async {
            final ok = await confirm(context,
                title: 'Se déconnecter ?',
                message: 'Vous pourrez vous reconnecter avec votre e-mail.',
                action: 'Déconnexion');
            if (!ok || !context.mounted) return;
            final router = GoRouter.of(context);
            await ref.read(authProvider).signOut();
            router.go('/welcome');
          }),
          if (!me.isAdmin)
            MenuTile(Lx.trash2, 'Supprimer mon compte', danger: true, onTap: () async {
              final router = GoRouter.of(context);
              final done =
                  await showCtSheet<bool>(context, (_) => const _DeleteAccountSheet());
              if (done ?? false) router.go('/welcome');
            }),
        ]),
      ],
      if (me == null) ...[
        const SizedBox(height: 16),
        CtButton('Se connecter', expand: true, onPressed: () => context.push('/login')),
      ],
    ]);
  }
}

class PasswordScreen extends ConsumerStatefulWidget {
  const PasswordScreen({super.key});
  @override
  ConsumerState<PasswordScreen> createState() => _PasswordState();
}

class _PasswordState extends ConsumerState<PasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _again = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _again.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CtPage(title: 'Mot de passe', children: [
        Form(
          key: _form,
          child: Column(children: [
            PasswordField(controller: _current, label: 'Mot de passe actuel'),
            const SizedBox(height: 14),
            PasswordField(controller: _next, label: 'Nouveau mot de passe', validator: v.password),
            const SizedBox(height: 14),
            PasswordField(
                controller: _again,
                label: 'Confirmation',
                validator: (x) =>
                    x != _next.text ? 'Les mots de passe ne correspondent pas.' : null),
          ]),
        ),
        const SizedBox(height: 20),
        CtButton('Enregistrer', expand: true, onPressed: () async {
          if (!_form.currentState!.validate()) return;
          final ok = await guard(context,
              () => ref.read(authProvider).changePassword(_current.text, _next.text),
              success: 'Mot de passe modifié.');
          if (ok && context.mounted) context.pop();
        }),
      ]);
}

class LegalScreen extends StatelessWidget {
  const LegalScreen(this.page, {super.key});
  final String page;

  static const _pages = {
    'terms': (
      'Conditions d’utilisation',
      [
        ('Objet', 'CongoTalent met en relation des personnes qui proposent et recherchent un emploi.'),
        ('Comptes', 'Trois espaces distincts : particulier, entreprise et administration. Une entreprise publie uniquement des offres.'),
        ('Annonces', 'Les annonces doivent être honnêtes, légales et sans discrimination. Aucun paiement ne doit être exigé d’un candidat.'),
        ('Modération', 'Une annonce ou un compte peut être masqué, bloqué ou supprimé.'),
      ]
    ),
    'privacy': (
      'Politique de confidentialité',
      [
        ('Données', 'Votre compte, votre profil (dont le sexe pour un particulier), vos fichiers, vos annonces et vos candidatures sont enregistrés sur les serveurs de CongoTalent.'),
        ('Notifications', 'Si les notifications sont activées, un identifiant de votre appareil est enregistré et les messages passent par le service de notification de votre navigateur (Google, Apple, Mozilla ou Microsoft).'),
        ('Visibilité', 'Vous choisissez dans les paramètres si votre téléphone et votre e-mail sont visibles. Votre CV n’est transmis qu’aux recruteurs à qui vous l’envoyez ou publié avec votre demande.'),
        ('Effacement', 'Vous pouvez supprimer votre compte depuis les paramètres : vos données et fichiers sont alors effacés.'),
        ('Sur ce téléphone', 'Seuls vos préférences et un jeton de connexion sont conservés.'),
      ]
    ),
    'about': (
      'À propos',
      [
        ('Notre ambition', 'Connecter les talents, créer des opportunités en République du Congo.'),
        ('Version', appVersion),
      ]
    ),
  };

  @override
  Widget build(BuildContext context) {
    final (title, sections) = _pages[page] ?? _pages['about']!;
    return CtPage(title: title, children: [
      if (page == 'about') const Center(child: AppIcon(size: 140)),
      for (final (heading, body) in sections) ...[
        SectionTitle(heading),
        Text(body, style: context.t.bodyLarge),
      ],
    ]);
  }
}

/// La suppression est définitive : le mot de passe est redemandé.
class _DeleteAccountSheet extends ConsumerStatefulWidget {
  const _DeleteAccountSheet();
  @override
  ConsumerState<_DeleteAccountSheet> createState() => _DeleteAccountState();
}

class _DeleteAccountState extends ConsumerState<_DeleteAccountSheet> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, bottomGap),
        child: Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Supprimer mon compte', style: context.t.headlineSmall),
            const SizedBox(height: 8),
            Text('Votre profil, vos annonces, vos candidatures et vos fichiers seront effacés. '
                'Cette action est définitive.', style: context.t.bodyMedium),
            const SizedBox(height: 16),
            PasswordField(controller: _password, label: 'Mot de passe'),
            const SizedBox(height: 16),
            CtButton('Supprimer définitivement', kind: ButtonKind.danger, expand: true,
                onPressed: () async {
              if (!_form.currentState!.validate()) return;
              final ok = await guard(
                  context, () => ref.read(authProvider).deleteAccount(_password.text),
                  success: 'Compte supprimé.');
              if (ok && context.mounted) Navigator.pop(context, true);
            }),
          ]),
        ),
      );
}
