import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/constants.dart';
import '../../core/utils/permissions.dart';
import '../../core/widgets/forms.dart';
import '../../core/theme/lucide.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/validators.dart' as v;
import '../../core/widgets/ui.dart';
import '../../data/models/models.dart';
import '../../shared/providers/providers.dart';
import '../../shared/widgets/post_card.dart';
import '../authentication/auth_screens.dart';

/// Les deux grandes cartes « offre » / « demande ».
class PublishChoices extends ConsumerWidget {
  const PublishChoices({super.key, required this.onChoose});
  final ValueChanged<PostType> onChoose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(dataProvider).me;
    Widget card(PostType type, IconData icon, String title, String text, Color color, Color fg) =>
        Material(
          color: color,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onChoose(type),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(children: [
                Icon(icon, size: 30, color: fg),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: context.t.titleLarge!.copyWith(color: fg)),
                    const SizedBox(height: 2),
                    Text(text,
                        style: context.t.bodySmall!.copyWith(color: fg.withValues(alpha: .85))),
                  ]),
                ),
                Icon(Lx.arrowRight, size: 20, color: fg),
              ]),
            ),
          ),
        );
    return Column(children: [
      card(
          PostType.offer,
          Lx.megaphone,
          me?.isCompany ?? false ? 'Publier une offre' : 'Publier une offre personnelle',
          me?.isCompany ?? false
              ? 'Offre professionnelle au nom de l’entreprise.'
              : 'Pour un besoin personnel, en tant que particulier.',
          Brand.navy,
          Colors.white),
      const SizedBox(height: 12),
      card(PostType.request, Lx.briefcaseBusiness, 'Publier une demande d’emploi',
          'Vous recherchez un emploi ou un stage.', Brand.greenDeep, Colors.white),
    ]);
  }
}

class PublishScreen extends ConsumerStatefulWidget {
  const PublishScreen({super.key, required this.type, this.editId});
  final PostType type;
  final String? editId;
  @override
  ConsumerState<PublishScreen> createState() => _PublishState();
}

class _PublishState extends ConsumerState<PublishScreen> {
  final _form = GlobalKey<FormState>();
  final _fields = <String, TextEditingController>{};
  String? _sector, _city, _contract, _experience, _availability, _study;
  DateTime? _deadline;
  CvFile? _cv;
  Post? _original;

  bool get _offer => widget.type == PostType.offer;
  TextEditingController _c(String key) => _fields.putIfAbsent(key, TextEditingController.new);

  @override
  void initState() {
    super.initState();
    final data = ref.read(dataProvider);
    final me = data.me;
    final p = data.post(widget.editId);
    if (p != null && p.authorId == me?.id) {
      _original = p;
      final values = {
        'title': p.title,
        'description': p.description,
        'positions': p.positions.toString(),
        'presentation': data.companyOf(p.authorId)?.presentation ?? '',
        'location': p.location,
        'min': p.salaryMin?.toString() ?? '',
        'max': p.salaryMax?.toString() ?? '',
        'skills': p.skills.join(', '),
        'qualifications': p.qualifications,
        'responsibilities': p.responsibilities,
        'benefits': p.benefits,
        'contact': p.contact,
        'background': p.background,
        'education': p.education,
        'mobility': p.mobility,
      };
      values.forEach((k, value) => _c(k).text = value);
      _sector = p.sector;
      _city = p.city;
      _contract = p.contract;
      _experience = p.experience;
      _availability = p.availability.isEmpty ? null : p.availability;
      _study = p.studyLevel.isEmpty ? null : p.studyLevel;
      _deadline = p.deadline;
      _cv = p.cv;
    } else if (me != null) {
      _city = me.city;
      _c('positions').text = '1';
      _c('presentation').text = data.myCompany?.presentation ?? '';
      if (me.isCompany) _sector = data.myCompany?.sector;
      if (!_offer) {
        _c('title').text = me.headline;
        _c('skills').text = me.skills.join(', ');
        _c('background').text =
            me.experiences.map((e) => '${e.title}, ${e.place} (${e.period})').join('\n');
        _c('education').text =
            me.educations.map((e) => '${e.title}, ${e.place} (${e.period})').join('\n');
        _cv = me.cv;
      }
    }
  }

  @override
  void dispose() {
    for (final c in _fields.values) {
      c.dispose();
    }
    super.dispose();
  }

  Post _build() {
    final data = ref.read(dataProvider);
    String t(String k) => _c(k).text.trim();
    final o = _original;
    return Post(
      id: o?.id ?? ref.read(databaseProvider).newId(_offer ? 'o' : 'd'),
      type: widget.type,
      authorId: data.me!.id,
      // Identité de l'employeur : fixée par le dépôt selon le rôle.
      companyId: data.myCompany?.id,
      employerName: _offer ? data.nameOf(data.me!.id) : '',
      positions: int.tryParse(t('positions')) ?? 1,
      studyLevel: _study ?? '',
      moderationReason: o?.moderationReason ?? '',
      title: t('title'),
      description: t('description'),
      sector: _sector ?? ref.read(dataProvider).db.sectors.last,
      city: _city ?? data.me!.city,
      location: t('location'),
      contract: _contract ?? data.db.contracts.first,
      experience: _experience ?? experienceLevels.first,
      salaryMin: v.parseAmount(t('min')),
      salaryMax: _offer ? v.parseAmount(t('max')) : null,
      skills: t('skills').split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList(),
      qualifications: t('qualifications'),
      responsibilities: t('responsibilities'),
      benefits: t('benefits'),
      contact: t('contact'),
      deadline: _deadline,
      background: t('background'),
      education: t('education'),
      mobility: t('mobility'),
      availability: _availability ?? '',
      cv: _offer ? null : _cv,
      createdAt: o?.createdAt ?? DateTime.now(),
      views: o?.views ?? 0,
      status: o?.status ?? PostStatus.active,
      reports: o?.reports,
    );
  }

  Future<void> _preview() async {
    if (!_form.currentState!.validate()) {
      toast(context, 'Vérifiez les champs signalés.', kind: ToastKind.error);
      return;
    }
    final post = _build();
    final publish = await Navigator.of(context, rootNavigator: true)
        .push<bool>(MaterialPageRoute(builder: (_) => _PreviewScreen(post, _original != null)));
    if (publish != true || !mounted) return;
    var id = post.id;
    final ok = await guard(context, () async {
      await _savePresentation();
      id = (await ref.read(postsProvider).save(post)).id;
      return null;
    });
    if (ok && mounted) context.pushReplacement('/published/$id');
  }

  Future<void> _savePresentation() async {
    final company = ref.read(dataProvider).myCompany;
    final text = _c('presentation').text.trim();
    if (company == null || company.presentation == text) return;
    await ref
        .read(profilesProvider)
        .saveCompany(Company.fromJson(company.toJson())..presentation = text);
  }

  Future<void> _saveDraft() async {
    if (_c('title').text.trim().isEmpty) {
      toast(context, 'Ajoutez au moins un intitulé.', kind: ToastKind.error);
      return;
    }
    final ok = await guard(
        context, () => ref.read(postsProvider).save(_build(), draft: true),
        success: 'Brouillon enregistré.');
    if (ok && mounted) context.pop();
  }

  Widget _text(String key, String label,
          {bool required = false,
          int lines = 1,
          String? hint,
          IconData? icon,
          String? Function(String?)? validator,
          TextInputType? keyboard}) =>
      Field(_c(key), label,
          lines: lines,
          hint: hint,
          icon: icon,
          type: keyboard,
          validator: validator,
          optional: !required && validator == null);

  Widget _chips(String label, List<String> options, String? value, ValueChanged<String?> set,
          {bool optional = false}) =>
      ChipField(
          label: label,
          options: options,
          value: value,
          optional: optional,
          onChanged: (x) => setState(() => set(x)));

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final date = await showDatePicker(
        context: context,
        initialDate: _deadline != null && _deadline!.isAfter(now)
            ? _deadline
            : now.add(const Duration(days: 14)),
        firstDate: now,
        lastDate: now.add(const Duration(days: 365)));
    if (date != null) setState(() => _deadline = date);
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    final me = data.me;
    if (!Perm.publish(me, widget.type)) {
      return CtPage(title: 'Publication', children: [
        EmptyState(
            icon: Lx.shield,
            title: 'Action non autorisée',
            message: me?.isCompany ?? false
                ? 'Une entreprise publie uniquement des offres d’emploi.'
                : 'Ce compte ne peut pas publier.',
            action: 'Retour',
            onAction: () => context.go(Perm.home(me))),
      ]);
    }
    final db = data.db;
    final pro = me!.isCompany;
    final canDraft = pro && (_original == null || _original!.status == PostStatus.draft);

    return CtPage(
      title: _original != null
          ? 'Modifier l’annonce'
          : !_offer
              ? 'Nouvelle demande'
              : pro
                  ? 'Offre professionnelle'
                  : 'Offre personnelle',
      bottom: Row(children: [
        if (canDraft) ...[
          CtButton('Brouillon', kind: ButtonKind.secondary, onPressed: _saveDraft),
          const SizedBox(width: 10),
        ],
        Expanded(
            child: CtButton('Prévisualiser', icon: Lx.eye, expand: true, onPressed: _preview)),
      ]),
      children: [
        if (_offer && !pro)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text('Publiée en votre nom, avec la mention « Particulier ».',
                style: context.t.bodySmall),
          ),
        Form(
          key: _form,
          child: Column(children: [
            FormSection(_offer ? 'Le poste' : 'Votre profil',
                subtitle: _offer ? 'L’essentiel en premier' : 'Ce que vous recherchez',
                icon: _offer ? Lx.briefcase : Lx.user,
                children: [
                  _text('title', _offer ? 'Intitulé du poste' : 'Métier recherché',
                      required: true, hint: _offer ? 'Technicien de maintenance' : null),
                  _text('description', _offer ? 'Description' : 'Présentation personnelle',
                      required: true, lines: 4),
                  _chips(_offer ? 'Secteur d’activité' : 'Secteur recherché', db.sectors, _sector,
                      (x) => _sector = x),
                  if (pro) _text('presentation', 'Présentation de l’entreprise', lines: 3),
                ]),
            FormSection('Lieu et contrat', icon: Lx.mapPin, children: [
              _chips('Ville', db.cities, _city, (x) => _city = x),
              _text('location', 'Quartier ou zone', icon: Lx.mapPin),
              _chips(_offer ? 'Type de contrat' : 'Contrat souhaité', db.contracts, _contract,
                  (x) => _contract = x),
              _chips('Expérience', experienceLevels, _experience, (x) => _experience = x),
              if (pro) ...[
                _chips('Niveau d’études', studyLevels, _study, (x) => _study = x, optional: true),
                _text('positions', 'Nombre de postes',
                    keyboard: TextInputType.number,
                    validator: (s) => (int.tryParse(s?.trim() ?? '') ?? 0) > 0
                        ? null
                        : 'Au moins un poste.'),
              ],
            ]),
            FormSection(_offer ? 'Profil recherché' : 'Votre parcours', icon: Lx.award, children: [
              _text('skills', 'Compétences',
                  hint: 'Séparées par des virgules', required: !_offer),
              if (_offer) ...[
                _text('qualifications', 'Profil recherché', lines: 3, required: true),
                _text('responsibilities', 'Missions et responsabilités', lines: 3, required: true),
              ] else ...[
                _text('background', 'Expériences', lines: 3),
                _text('education', 'Formation', lines: 2),
                _text('mobility', 'Mobilité géographique'),
                _chips('Disponibilité', availabilities, _availability, (x) => _availability = x),
                FileDrop(
                    label: 'Joindre un CV (facultatif)',
                    value: _cv,
                    onChanged: (f) => setState(() => _cv = f)),
              ],
            ]),
            FormSection(_offer ? 'Conditions' : 'Rémunération', icon: Lx.wallet, children: [
              _text('min', _offer ? 'Salaire minimum (FCFA)' : 'Salaire souhaité (FCFA)',
                  validator: v.amount, keyboard: TextInputType.number, hint: '150 000'),
              if (_offer) ...[
                _text('max', 'Salaire maximum (FCFA)', keyboard: TextInputType.number,
                    validator: (s) {
                  final low = v.parseAmount(_c('min').text), high = v.parseAmount(s ?? '');
                  if (low != null && high != null && high < low) return 'Inférieur au minimum.';
                  return v.amount(s);
                }),
                _text('benefits', 'Avantages', lines: 2),
                CtCard(
                  onTap: _pickDeadline,
                  child: Row(children: [
                    const Icon(Lx.calendar, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(_deadline == null
                          ? 'Date limite de candidature'
                          : 'Date limite : ${dateLabel(_deadline!)}'),
                    ),
                    if (_deadline != null)
                      CtIconButton(Lx.x,
                          label: 'Retirer la date',
                          onTap: () => setState(() => _deadline = null)),
                  ]),
                ),
                _text('contact', 'Informations complémentaires', lines: 2),
              ],
            ]),
          ]),
        ),
      ],
    );
  }
}

class _PreviewScreen extends StatelessWidget {
  const _PreviewScreen(this.post, this.editing);
  final Post post;
  final bool editing;

  @override
  Widget build(BuildContext context) => CtPage(
        title: 'Aperçu',
        bottom: CtButton(editing ? 'Enregistrer les modifications' : 'Publier',
            icon: Lx.send, expand: true, onPressed: () => Navigator.pop(context, true)),
        children: [
          Text('Voici l’annonce telle qu’elle apparaîtra dans le fil.',
              style: context.t.bodySmall),
          const SizedBox(height: 14),
          PostCard(post, preview: true),
          const SizedBox(height: 14),
          CtButton('Continuer à modifier',
              kind: ButtonKind.ghost, onPressed: () => Navigator.pop(context, false)),
        ],
      );
}

class PublishedScreen extends ConsumerWidget {
  const PublishedScreen(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dataProvider);
    final home = Perm.home(data.me);
    return SuccessView(
        title: 'C’est en ligne',
        message: 'Votre annonce est enregistrée et visible dans le fil.',
        actions: [
          CtButton('Voir l’annonce',
              expand: true, onPressed: () => context.pushReplacement('/post/$id')),
          CtButton('Gérer mes annonces',
              kind: ButtonKind.secondary,
              expand: true,
              onPressed: () => data.me?.isCompany ?? false
                  ? context.go('/pro/offers')
                  : context.pushReplacement('/my-posts')),
          CtButton('Retour à l’accueil',
              kind: ButtonKind.ghost, onPressed: () => context.go(home)),
        ],
      );
  }
}
