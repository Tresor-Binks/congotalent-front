// Champs d'un dossier entreprise, partagés par l'inscription et la modification.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/constants.dart';
import '../../core/theme/lucide.dart';
import '../../core/utils/validators.dart' as v;
import '../../core/widgets/forms.dart';
import '../../core/widgets/ui.dart';
import '../../data/local_storage/local_database.dart';
import '../../data/models/models.dart';
import '../../shared/providers/providers.dart';

class CompanyDraft {
  CompanyDraft([this.original]) {
    final o = original;
    if (o == null) return;
    name.text = o.name;
    legalName.text = o.legalName;
    description.text = o.description;
    presentation.text = o.presentation;
    missions.text = o.missions;
    email.text = o.email;
    phone.text = o.phone;
    address.text = o.address;
    website.text = o.website;
    socials.text = o.socials;
    rccm.text = o.rccm;
    niu.text = o.niu;
    representative.text = o.representative;
    role.text = o.representativeRole;
    sector = o.sector;
    city = o.city;
    legalForm = o.legalForm.isEmpty ? null : o.legalForm;
    size = o.size;
    logo = o.logo;
    cover = o.cover;
    documents.addAll(o.documents);
  }

  final Company? original;
  final name = TextEditingController(), legalName = TextEditingController();
  final description = TextEditingController(), presentation = TextEditingController();
  final missions = TextEditingController(), email = TextEditingController();
  final phone = TextEditingController(), address = TextEditingController();
  final website = TextEditingController(), socials = TextEditingController();
  final rccm = TextEditingController(), niu = TextEditingController();
  final representative = TextEditingController(), role = TextEditingController();
  String? sector, city, legalForm, logo, cover;
  String size = companySizes.first;
  final documents = <CvFile>[];

  void dispose() {
    for (final c in [
      name, legalName, description, presentation, missions, email, phone, address, website,
      socials, rccm, niu, representative, role
    ]) {
      c.dispose();
    }
  }

  Company build() => Company(
        id: original?.id ?? '',
        ownerId: original?.ownerId ?? '',
        name: name.text.trim(),
        legalName: legalName.text.trim(),
        email: email.text.trim().toLowerCase(),
        phone: phone.text.trim(),
        sector: sector ?? sectors.last,
        city: city ?? cities.first,
        address: address.text.trim(),
        legalForm: legalForm ?? '',
        rccm: rccm.text.trim(),
        niu: niu.text.trim(),
        representative: representative.text.trim(),
        representativeRole: role.text.trim(),
        description: description.text.trim(),
        presentation: presentation.text.trim(),
        missions: missions.text.trim(),
        size: size,
        website: website.text.trim(),
        socials: socials.text.trim(),
        logo: logo,
        cover: cover,
        documents: [...documents],
        createdAt: original?.createdAt ?? DateTime.now(),
      );

  List<Widget> general(Database db, void Function(VoidCallback) set) => [
        FormSection('Identité', subtitle: 'Comment les candidats vous voient', icon: Lx.building2,
            children: [
              Field(legalName, 'Dénomination sociale', hint: 'Nom déclaré de la société'),
              Field(name, 'Nom commercial', hint: 'Nom affiché sur CongoTalent'),
              Field(description, 'Description', lines: 3, hint: 'Votre activité en quelques phrases'),
              ChipField(
                  label: 'Secteur d’activité',
                  options: db.sectors,
                  value: sector,
                  onChanged: (x) => set(() => sector = x)),
            ]),
        FormSection('Coordonnées', subtitle: 'Contacts professionnels', icon: Lx.mapPin, children: [
          Field(email, 'E-mail professionnel',
              icon: Lx.mail,
              type: TextInputType.emailAddress,
              validator: v.email,
              hint: 'contact@entreprise.cg'),
          Field(phone, 'Téléphone professionnel',
              icon: Lx.phone, type: TextInputType.phone, validator: v.phone, hint: '+242 06 123 45 67'),
          ChipField(
              label: 'Ville',
              options: db.cities,
              value: city,
              onChanged: (x) => set(() => city = x)),
          Field(address, 'Adresse physique', icon: Lx.mapPin, hint: 'Avenue, quartier, repère'),
          Field(website, 'Site web',
              icon: Lx.globe, type: TextInputType.url, optional: true, hint: 'www.entreprise.cg'),
        ]),
      ];

  List<Widget> administrative(void Function(VoidCallback) set) => [
        FormSection('Informations légales',
            subtitle: 'Utilisées pour le badge « Entreprise vérifiée »',
            icon: Lx.shieldCheck,
            children: [
              ChipField(
                  label: 'Forme juridique',
                  options: legalForms,
                  value: legalForm,
                  onChanged: (x) => set(() => legalForm = x)),
              Field(rccm, 'Numéro RCCM', hint: 'CG-BZV-01-2026-B12-00001'),
              Field(niu, 'NIU', optional: true, hint: 'Numéro d’identification unique'),
            ]),
        FormSection('Représentant', icon: Lx.user, children: [
          Field(representative, 'Nom du responsable légal', icon: Lx.user),
          Field(role, 'Fonction', icon: Lx.briefcase, hint: 'Gérant, Directrice générale…'),
        ]),
        FormSection('Justificatifs',
            subtitle: 'Facultatifs, visibles par vous et l’administrateur',
            icon: Lx.paperclip,
            children: [
              for (var i = 0; i < documents.length; i++)
                FileDrop(
                    label: 'Justificatif',
                    value: documents[i],
                    onChanged: (f) => set(() => f == null ? documents.removeAt(i) : documents[i] = f)),
              if (documents.length < 3)
                FileDrop(
                    key: ValueKey(documents.length),
                    label: 'Ajouter un justificatif (RCCM, NIU…)',
                    value: null,
                    onChanged: (f) => set(() {
                          if (f != null) documents.add(f);
                        })),
            ]),
      ];

  List<Widget> visual(void Function(VoidCallback) set) => [
        FormSection('Identité visuelle',
            subtitle: 'Facultatif, modifiable à tout moment',
            icon: Lx.image,
            children: [
              ImageDrop(label: 'Logo', value: logo, onChanged: (x) => set(() => logo = x)),
              ImageDrop(
                  label: 'Image de couverture',
                  value: cover,
                  wide: true,
                  onChanged: (x) => set(() => cover = x)),
            ]),
      ];
}

/// Modification du dossier par l'entreprise connectée.
class CompanyEditScreen extends ConsumerStatefulWidget {
  const CompanyEditScreen({super.key});
  @override
  ConsumerState<CompanyEditScreen> createState() => _CompanyEditState();
}

class _CompanyEditState extends ConsumerState<CompanyEditScreen> {
  final _form = GlobalKey<FormState>();
  late final CompanyDraft? _draft = () {
    final data = ref.read(dataProvider);
    final c = data.myCompany;
    return c == null ? null : CompanyDraft(c);
  }();

  @override
  void dispose() {
    _draft?.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) {
      toast(context, 'Vérifiez les champs signalés.', kind: ToastKind.error);
      return;
    }
    final company = _draft!.build();
    final ok = await guard(context, () => ref.read(profilesProvider).saveCompany(company),
        success: 'Profil entreprise enregistré.');
    if (ok && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    if (draft == null) return const Missing();
    final db = ref.watch(dataProvider).db;
    return CtPage(
      title: 'Informations de l’entreprise',
      bottom: CtButton('Enregistrer', icon: Lx.check, expand: true, onPressed: _save),
      children: [
        Form(
          key: _form,
          child: Column(children: [
            ...draft.visual(setState),
            ...draft.general(db, setState),
            ...draft.administrative(setState),
            FormSection('Présentation publique', icon: Lx.fileText, children: [
              Field(draft.presentation, 'Présentation', lines: 3, optional: true),
              Field(draft.missions, 'Missions et activités', lines: 3, optional: true),
              Field(draft.socials, 'Réseaux sociaux', optional: true),
              CtDropdown(
                  label: 'Taille',
                  options: companySizes,
                  value: draft.size,
                  onChanged: (x) => setState(() => draft.size = x ?? draft.size)),
            ]),
          ]),
        ),
      ],
    );
  }
}
