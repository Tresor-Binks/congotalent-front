import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/lucide.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/validators.dart' as v;
import '../../core/widgets/forms.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/models.dart';
import '../../shared/providers/providers.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});
  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileState();
}

class _EditProfileState extends ConsumerState<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final AppUser _me = ref.read(dataProvider).me!;
  // Copie de travail : rien n'est modifié tant qu'on n'enregistre pas.
  late final AppUser _draft = AppUser.fromJson(_me.toJson());
  late final _first = TextEditingController(text: _draft.firstName);
  late final _last = TextEditingController(text: _draft.lastName);
  late final _phone = TextEditingController(text: _draft.phone);
  late final _headline = TextEditingController(text: _draft.headline);
  late final _bio = TextEditingController(text: _draft.bio);
  late final _skills = TextEditingController(text: _draft.skills.join(', '));
  late final _certs = TextEditingController(text: _draft.certifications.join(', '));

  @override
  void dispose() {
    for (final c in [_first, _last, _phone, _headline, _bio, _skills, _certs]) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> _split(String s) =>
      s.split(',').map((x) => x.trim()).where((x) => x.isNotEmpty).toList();

  Future<void> _save() async {
    if (!_form.currentState!.validate()) {
      toast(context, 'Vérifiez les champs signalés.', kind: ToastKind.error);
      return;
    }
    _draft
      ..firstName = _first.text.trim()
      ..lastName = _last.text.trim()
      ..phone = _phone.text.trim()
      ..headline = _headline.text.trim()
      ..bio = _bio.text.trim()
      ..skills = _split(_skills.text)
      ..certifications = _split(_certs.text);
    final ok = await guard(context, () => ref.read(profilesProvider).saveUser(_draft),
        success: 'Profil mis à jour.');
    if (ok && mounted) context.pop();
  }

  List<Widget> _entries(String title, List<Entry> list, String titleLabel, String placeLabel) => [
        SectionTitle(title, action: 'Ajouter', onAction: () async {
          final e = await showCtSheet<Entry>(
              context, (_) => _EntrySheet(titleLabel, placeLabel, null));
          if (e != null) setState(() => list.add(e));
        }),
        for (var i = 0; i < list.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: CtCard(
              padding: const EdgeInsets.fromLTRB(16, 10, 6, 10),
              onTap: () async {
                final e = await showCtSheet<Entry>(
                    context, (_) => _EntrySheet(titleLabel, placeLabel, list[i]));
                if (e != null) setState(() => list[i] = e);
              },
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(list[i].title, style: context.t.titleSmall),
                    Text('${list[i].place} · ${list[i].period}', style: context.t.bodySmall),
                  ]),
                ),
                CtIconButton(Lx.trash2,
                    label: 'Retirer', onTap: () => setState(() => list.removeAt(i))),
              ]),
            ),
          ),
      ];

  @override
  Widget build(BuildContext context) {
    final cities = ref.watch(dataProvider).db.cities;
    return CtPage(
      title: 'Modifier mon profil',
      bottom: CtButton('Enregistrer', icon: Lx.check, expand: true, onPressed: _save),
      children: [
        Form(
          key: _form,
          child: Column(children: [
            FormSection('Photo', icon: Lx.camera, children: [
              ImageDrop(
                  label: 'Photo de profil',
                  value: _draft.photo,
                  onChanged: (x) => setState(() => _draft.photo = x)),
            ]),
            FormSection('Identité', icon: Lx.user, children: [
              Field(_last, 'Nom'),
              Field(_first, 'Prénom'),
              Field(_phone, 'Téléphone',
                  icon: Lx.phone, validator: v.phone, type: TextInputType.phone),
              if (_draft.isPersonal)
              ChipField(
                  label: 'Sexe',
                  options: [for (final g in Gender.values) g.label],
                  value: _draft.gender?.label,
                  onChanged: (x) => setState(() => _draft.gender = Gender.fromLabel(x))),
              ChipField(
                  label: 'Ville',
                  options: cities,
                  value: cities.contains(_draft.city) ? _draft.city : null,
                  onChanged: (x) => setState(() => _draft.city = x ?? _draft.city)),
            ]),
            FormSection('Présentation professionnelle', icon: Lx.briefcase, children: [
              Field(_headline, 'Métier ou titre', optional: true, hint: 'Comptable'),
              Field(_bio, 'Description', lines: 3, optional: true),
              Field(_skills, 'Compétences',
                  hint: 'Séparées par des virgules', lines: 2, optional: true),
              Field(_certs, 'Certifications',
                  hint: 'Séparées par des virgules', lines: 2, optional: true),
            ]),
          ]),
        ),
        ..._entries('Expériences', _draft.experiences, 'Poste', 'Employeur'),
        ..._entries('Formations', _draft.educations, 'Diplôme', 'Établissement'),
      ],
    );
  }
}

class _EntrySheet extends StatefulWidget {
  const _EntrySheet(this.titleLabel, this.placeLabel, this.entry);
  final String titleLabel, placeLabel;
  final Entry? entry;
  @override
  State<_EntrySheet> createState() => _EntrySheetState();
}

class _EntrySheetState extends State<_EntrySheet> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.entry?.title);
  late final _place = TextEditingController(text: widget.entry?.place);
  late final _period = TextEditingController(text: widget.entry?.period);
  late final _details = TextEditingController(text: widget.entry?.details);

  @override
  void dispose() {
    for (final c in [_title, _place, _period, _details]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Widget field(TextEditingController c, String label, {bool required = true}) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: TextFormField(
              controller: c,
              validator: required ? v.required_ : null,
              decoration: InputDecoration(labelText: label)),
        );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Form(
        key: _form,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          field(_title, widget.titleLabel),
          field(_place, widget.placeLabel),
          field(_period, 'Période (ex. 2022 – 2025)'),
          field(_details, 'Détails (facultatif)', required: false),
          CtButton('Valider', expand: true, onPressed: () {
            if (!_form.currentState!.validate()) return;
            Navigator.pop(
                context,
                Entry(
                    title: _title.text.trim(),
                    place: _place.text.trim(),
                    period: _period.text.trim(),
                    details: _details.text.trim()));
          }),
        ]),
      ),
    );
  }
}
