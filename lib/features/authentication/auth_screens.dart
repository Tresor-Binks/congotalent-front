import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/config.dart';
import '../../core/theme/lucide.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/permissions.dart';
import '../../core/utils/validators.dart' as v;
import '../../core/widgets/forms.dart';
import '../../core/widgets/illustrations.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/models.dart';
import '../../shared/providers/providers.dart';
import '../companies/company_form.dart';

/// Délai purement cosmétique : il n'y a aucun serveur.

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight - 48),
                child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  const SizedBox(height: 8),
                  Column(children: [
                    AppIcon(size: (box.maxHeight * .24).clamp(120, 200).toDouble()),
                    const SizedBox(height: 12),
                    Text('CongoTalent', style: context.t.displaySmall),
                  ]),
                  Column(children: [
                    Text('Votre prochain emploi, ou votre prochain talent.',
                        textAlign: TextAlign.center, style: context.t.headlineSmall),
                    const SizedBox(height: 24),
                    CtButton('Créer un compte',
                        expand: true, onPressed: () => context.push('/register')),
                    const SizedBox(height: 12),
                    CtButton('Se connecter',
                        kind: ButtonKind.secondary,
                        expand: true,
                        onPressed: () => context.push('/login')),
                    const SizedBox(height: 4),
                    CtButton('Explorer sans compte',
                        kind: ButtonKind.ghost, onPressed: () => context.go('/')),
                  ]),
                ]),
              ),
            ),
          ),
        ),
      );
}

class _AuthPage extends StatelessWidget {
  const _AuthPage({required this.title, required this.subtitle, required this.children});
  final String title, subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => CtPage(title: '', children: [
        const Align(alignment: Alignment.centerLeft, child: Ribbon()),
        const SizedBox(height: 16),
        Text(title, style: context.t.headlineMedium),
        const SizedBox(height: 6),
        Text(subtitle, style: context.t.bodyMedium!.copyWith(color: context.c.muted)),
        const SizedBox(height: 24),
        ...children,
      ]);
}

class PasswordField extends StatefulWidget {
  const PasswordField(
      {super.key, required this.controller, this.label = 'Mot de passe', this.validator, this.onSubmitted});
  final TextEditingController controller;
  final String label;
  final String? Function(String?)? validator;
  final ValueChanged<String>? onSubmitted;
  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;
  @override
  Widget build(BuildContext context) => TextFormField(
        controller: widget.controller,
        obscureText: _hidden,
        validator: widget.validator ?? v.required_,
        onFieldSubmitted: widget.onSubmitted,
        decoration: InputDecoration(
          labelText: widget.label,
          prefixIcon: const Icon(Lx.lock, size: 19),
          suffixIcon: IconButton(
            tooltip: _hidden ? 'Afficher le mot de passe' : 'Masquer le mot de passe',
            icon: Icon(_hidden ? Lx.eye : Lx.eyeOff, size: 19),
            onPressed: () => setState(() => _hidden = !_hidden),
          ),
        ),
      );
}

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});
  @override
  ConsumerState<LoginScreen> createState() => _LoginState();
}

class _LoginState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _remember = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final ok = await guard(
        context,
        () => ref
            .read(authProvider)
            .signIn(_email.text, _password.text, remember: _remember));
    if (ok && mounted) context.go(Perm.home(ref.read(dataProvider).me));
  }

  @override
  Widget build(BuildContext context) => _AuthPage(
        title: 'Bon retour',
        subtitle: 'Connectez-vous à votre espace CongoTalent.',
        children: [
          Form(
            key: _form,
            child: Column(children: [
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                textInputAction: TextInputAction.next,
                validator: v.email,
                decoration: const InputDecoration(
                    labelText: 'Adresse e-mail', prefixIcon: Icon(Lx.mail, size: 19)),
              ),
              const SizedBox(height: 14),
              PasswordField(controller: _password, onSubmitted: (_) => _submit()),
            ]),
          ),
          Row(children: [
            Expanded(
              child: CheckboxListTile(
                value: _remember,
                onChanged: (x) => setState(() => _remember = x!),
                title: Text('Se souvenir de moi', style: context.t.titleSmall),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
              ),
            ),
            TextButton(
                onPressed: () => context.push('/forgot'), child: const Text('Oublié ?')),
          ]),
          const SizedBox(height: 8),
          CtButton('Se connecter', expand: true, onPressed: _submit),
        ],
      );
}

/// Choix du type de compte. Aucun compte administrateur ne peut être créé ici.
class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget card(String tag, String text, String action, IconData icon, String route, bool dark) {
      final fg = dark ? Colors.white : context.c.ink;
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: CtCard(
          color: dark ? context.c.hero : null,
          padding: const EdgeInsets.all(22),
          onTap: () => context.push(route),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              CircleAvatar(
                  radius: 22,
                  backgroundColor: dark ? Brand.gold : context.c.accentSoft,
                  child: Icon(icon, color: dark ? Brand.navy : context.c.accent)),
              const SizedBox(width: 12),
              Text(tag,
                  style: context.t.titleMedium!.copyWith(color: fg, letterSpacing: 1.4)),
            ]),
            const SizedBox(height: 14),
            Text(text,
                style: context.t.bodyLarge!.copyWith(color: fg.withValues(alpha: .86))),
            const SizedBox(height: 18),
            CtButton(action, expand: true, onPressed: () => context.push(route)),
          ]),
        ),
      );
    }

    return _AuthPage(
      title: 'Créer un compte',
      subtitle: 'Choisissez l’espace qui vous correspond.',
      children: [
        card(
            'PARTICULIER',
            'Vous recherchez un emploi ou souhaitez publier une offre pour un besoin personnel ?',
            'Créer un compte personnel',
            Lx.user,
            '/register/personal',
            false),
        card(
            'ENTREPRISE',
            'Vous représentez une entreprise et souhaitez recruter de nouveaux talents ?',
            'Créer un compte entreprise',
            Lx.building2,
            '/register/company',
            true),
      ],
    );
  }
}

Widget _terms(BuildContext context, bool value, bool error, ValueChanged<bool> onChanged) =>
    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      CheckboxListTile(
        value: value,
        onChanged: (x) => onChanged(x!),
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: EdgeInsets.zero,
        title: Text("J'accepte les conditions d'utilisation", style: context.t.titleSmall),
        subtitle: error
            ? Text('Acceptation obligatoire.',
                style: context.t.bodySmall!.copyWith(color: context.c.danger))
            : null,
      ),
      TextButton(
          onPressed: () => context.push('/legal/terms'), child: const Text('Lire les conditions')),
    ]);

class RegisterPersonalScreen extends ConsumerStatefulWidget {
  const RegisterPersonalScreen({super.key});
  @override
  ConsumerState<RegisterPersonalScreen> createState() => _RegisterPersonalState();
}

class _RegisterPersonalState extends ConsumerState<RegisterPersonalScreen> {
  final _form = GlobalKey<FormState>();
  final _c = List.generate(6, (_) => TextEditingController());
  String? _city, _photo, _gender;
  bool _accepted = false, _termsError = false;

  @override
  void dispose() {
    for (final c in _c) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final valid = _form.currentState!.validate();
    setState(() => _termsError = !_accepted);
    if (!valid || !_accepted) {
      toast(context, 'Vérifiez les champs signalés.', kind: ToastKind.error);
      return;
    }
    final ok = await guard(
        context,
        () => ref.read(authProvider).register(
            firstName: _c[0].text,
            lastName: _c[1].text,
            email: _c[2].text,
            phone: _c[3].text,
            city: _city!,
            gender: Gender.fromLabel(_gender)!,
            password: _c[4].text,
            photo: _photo));
    if (ok && mounted) context.go('/registered');
  }

  @override
  Widget build(BuildContext context) => CtPage(
        title: 'Compte personnel',
        bottom: CtButton('Créer mon compte', expand: true, onPressed: _submit),
        children: [
          Form(
            key: _form,
            child: Column(children: [
              FormSection('Identité', subtitle: 'Vos informations publiques', icon: Lx.user,
                  children: [
                    ImageDrop(
                        label: 'Photo de profil (facultatif)',
                        value: _photo,
                        onChanged: (x) => setState(() => _photo = x)),
                    Field(_c[1], 'Nom', icon: Lx.user),
                    Field(_c[0], 'Prénom', icon: Lx.user),
                    ChipField(
                        label: 'Sexe',
                        options: [for (final g in Gender.values) g.label],
                        value: _gender,
                        onChanged: (x) => setState(() => _gender = x)),
                  ]),
              FormSection('Contact', icon: Lx.mail, children: [
                Field(_c[2], 'Adresse e-mail',
                    icon: Lx.mail,
                    type: TextInputType.emailAddress,
                    validator: v.email,
                    hint: 'prenom.nom@exemple.com'),
                Field(_c[3], 'Téléphone',
                    icon: Lx.phone,
                    type: TextInputType.phone,
                    validator: v.phone,
                    hint: '+242 06 123 45 67'),
                ChipField(
                    label: 'Ville',
                    options: ref.watch(dataProvider).db.cities,
                    value: _city,
                    onChanged: (x) => setState(() => _city = x)),
              ]),
              FormSection('Sécurité', subtitle: '8 caractères, une majuscule, un chiffre',
                  icon: Lx.lock,
                  children: [
                    PasswordField(controller: _c[4], validator: v.password),
                    PasswordField(
                        controller: _c[5],
                        label: 'Confirmer le mot de passe',
                        validator: (x) =>
                            x != _c[4].text ? 'Les mots de passe ne correspondent pas.' : null),
                  ]),
            ]),
          ),
          _terms(context, _accepted, _termsError, (x) => setState(() {
                _accepted = x;
                _termsError = false;
              })),
        ],
      );
}

/// Inscription entreprise en cinq étapes ; les saisies sont conservées.
class RegisterCompanyScreen extends ConsumerStatefulWidget {
  const RegisterCompanyScreen({super.key});
  @override
  ConsumerState<RegisterCompanyScreen> createState() => _RegisterCompanyState();
}

class _RegisterCompanyState extends ConsumerState<RegisterCompanyScreen> {
  static const _steps = [
    'Informations générales',
    'Informations administratives',
    'Identité visuelle',
    'Connexion',
    'Récapitulatif',
  ];
  final _form = GlobalKey<FormState>();
  final _draft = CompanyDraft();
  final _password = TextEditingController();
  final _again = TextEditingController();
  int _step = 0;
  bool _accepted = false, _termsError = false;

  @override
  void dispose() {
    _draft.dispose();
    _password.dispose();
    _again.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (!_form.currentState!.validate()) {
      toast(context, 'Vérifiez les champs signalés.', kind: ToastKind.error);
      return;
    }
    FocusScope.of(context).unfocus();
    if (_step == 0) {
      var taken = false;
      final reached = await guard(context, () async {
        taken = await ref.read(authProvider).emailExists(_draft.email.text);
        return null;
      });
      if (!reached) return;
      if (taken) {
        if (mounted) toast(context, 'Cet e-mail est déjà utilisé.', kind: ToastKind.error);
        return;
      }
    }
    if (!mounted) return;
    if (_step < 4) {
      setState(() => _step++);
      return;
    }
    if (!_accepted) {
      setState(() => _termsError = true);
      return;
    }
    final ok = await guard(context,
        () => ref.read(authProvider).registerCompany(_draft.build(), _password.text),
        success: 'Compte entreprise créé.');
    if (ok && mounted) context.go('/pro');
  }

  List<Widget> _summary() {
    final c = _draft.build();
    Widget block(int step, String title, List<(String, String)> rows) => FormSection(title,
        icon: Lx.check,
        children: [
          for (final (label, value) in rows)
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: context.t.labelSmall),
              Text(value.isEmpty ? 'Non renseigné' : value, style: context.t.titleSmall),
            ]),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
                onPressed: () => setState(() => _step = step), child: const Text('Modifier')),
          ),
        ]);
    return [
      block(0, 'Général', [
        ('Dénomination sociale', c.legalName),
        ('Nom commercial', c.name),
        ('Secteur', c.sector),
        ('E-mail', c.email),
        ('Téléphone', c.phone),
        ('Adresse', '${c.address}, ${c.city}'),
        ('Site web', c.website),
      ]),
      block(1, 'Administratif', [
        ('Forme juridique', c.legalForm),
        ('RCCM', c.rccm),
        ('NIU', c.niu),
        ('Responsable', '${c.representative} · ${c.representativeRole}'),
        ('Justificatifs', '${c.documents.length} fichier(s)'),
      ]),
      block(2, 'Identité visuelle', [
        ('Logo', c.logo == null ? '' : 'Ajouté'),
        ('Couverture', c.cover == null ? '' : 'Ajoutée'),
      ]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(dataProvider).db;
    final content = switch (_step) {
      0 => _draft.general(db, setState),
      1 => _draft.administrative(setState),
      2 => _draft.visual(setState),
      3 => [
          FormSection('Identifiants',
              subtitle: 'Vous vous connecterez avec ${_draft.email.text.trim()}',
              icon: Lx.lock,
              children: [
                PasswordField(controller: _password, validator: v.password),
                PasswordField(
                    controller: _again,
                    label: 'Confirmer le mot de passe',
                    validator: (x) =>
                        x != _password.text ? 'Les mots de passe ne correspondent pas.' : null),
              ]),
        ],
      _ => [
          ..._summary(),
          _terms(context, _accepted, _termsError, (x) => setState(() {
                _accepted = x;
                _termsError = false;
              })),
        ],
    };

    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _step--);
      },
      child: CtPage(
        // La clé remet le défilement en haut à chaque étape.
        key: ValueKey(_step),
        title: 'Compte entreprise',
        bottom: Row(children: [
          if (_step > 0) ...[
            CtButton('Retour',
                kind: ButtonKind.secondary, onPressed: () => setState(() => _step--)),
            const SizedBox(width: 10),
          ],
          Expanded(
              child: CtButton(_step == 4 ? 'Créer le compte' : 'Continuer',
                  expand: true, onPressed: _next)),
        ]),
        children: [
          StepHeader(steps: _steps, index: _step),
          Form(key: _form, child: Column(children: content)),
        ],
      ),
    );
  }
}

/// Écran de réussite réutilisable.
class SuccessView extends StatelessWidget {
  const SuccessView(
      {super.key, required this.title, required this.message, required this.actions});
  final String title, message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: .4, end: 1),
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeOutBack,
                  builder: (_, s, child) => Transform.scale(scale: s, child: child),
                  child: CircleAvatar(
                      radius: 46,
                      backgroundColor: context.c.accentSoft,
                      child: Icon(Lx.check, size: 44, color: context.c.accent)),
                ),
                const SizedBox(height: 24),
                Text(title, textAlign: TextAlign.center, style: context.t.headlineMedium),
                const SizedBox(height: 10),
                Text(message,
                    textAlign: TextAlign.center,
                    style: context.t.bodyLarge!.copyWith(color: context.c.muted)),
                const SizedBox(height: 28),
                for (final a in actions) Padding(padding: const EdgeInsets.only(bottom: 10), child: a),
              ]),
            ),
          ),
        ),
      );
}

class RegisteredScreen extends ConsumerWidget {
  const RegisteredScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SuccessView(
        title: 'Compte créé',
        message:
            'Bienvenue ${ref.watch(dataProvider).me?.firstName ?? ''}. Votre espace est prêt.',
        actions: [
          CtButton('Découvrir les offres', expand: true, onPressed: () => context.go('/')),
          CtButton('Compléter mon profil',
              kind: ButtonKind.secondary,
              expand: true,
              onPressed: () {
                context.go('/profile');
                context.push('/profile/edit');
              }),
        ],
      );
}

/// Mot de passe oublié : un code arrive par e-mail, puis on choisit le nouveau.
class ForgotScreen extends ConsumerStatefulWidget {
  const ForgotScreen({super.key});
  @override
  ConsumerState<ForgotScreen> createState() => _ForgotState();
}

class _ForgotState extends ConsumerState<ForgotScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _sent = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final auth = ref.read(authProvider);
    if (!_sent) {
      final ok = await guard(context, () => auth.requestPasswordReset(_email.text),
          success: 'Si un compte existe, un code vient d’être envoyé.');
      if (ok && mounted) setState(() => _sent = true);
      return;
    }
    final ok = await guard(
        context, () => auth.resetPassword(_email.text, _code.text, _password.text),
        success: 'Mot de passe modifié. Connectez-vous.');
    if (ok && mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) => _AuthPage(
        title: 'Mot de passe oublié',
        subtitle: _sent
            ? 'Saisissez le code reçu par e-mail, valable 15 minutes.'
            : 'Nous vous envoyons un code par e-mail.',
        children: [
          Form(
            key: _form,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Field(_email, 'Adresse e-mail',
                  icon: Lx.mail, type: TextInputType.emailAddress, validator: v.email),
              if (_sent) ...[
                const SizedBox(height: 14),
                Field(_code, 'Code à 6 chiffres',
                    icon: Lx.lock,
                    type: TextInputType.number,
                    validator: (x) => RegExp(r'^\d{6}$').hasMatch(x?.trim() ?? '')
                        ? null
                        : 'Le code comporte 6 chiffres.'),
                const SizedBox(height: 14),
                PasswordField(
                    controller: _password,
                    label: 'Nouveau mot de passe',
                    validator: v.password),
              ],
              const SizedBox(height: 20),
              CtButton(_sent ? 'Changer le mot de passe' : 'Recevoir le code',
                  expand: true, onPressed: _submit),
              if (_sent)
                TextButton(
                    onPressed: () => setState(() => _sent = false),
                    child: const Text('Recevoir un nouveau code')),
              if (supportEmail.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text('Besoin d’aide ? $supportEmail',
                      textAlign: TextAlign.center, style: context.t.bodySmall),
                ),
            ]),
          ),
        ],
      );
}
