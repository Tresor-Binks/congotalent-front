import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/lucide.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/permissions.dart';
import '../../core/widgets/forms.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/models.dart';
import '../../shared/providers/providers.dart';
import '../authentication/auth_screens.dart';
import '../profile/profile_screens.dart';

/// Parcours : profil → CV → motivation → récapitulatif → confirmation.
class ApplyScreen extends ConsumerStatefulWidget {
  const ApplyScreen(this.postId, {super.key});
  final String postId;
  @override
  ConsumerState<ApplyScreen> createState() => _ApplyState();
}

class _ApplyState extends ConsumerState<ApplyScreen> {
  static const _titles = ['Votre profil', 'Votre CV', 'Votre motivation', 'Récapitulatif'];
  final _message = TextEditingController();
  int _step = 0;
  CvFile? _imported;
  bool _useProfileCv = true;
  String? _doneId;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    final me = data.me;
    final post = data.post(widget.postId);
    if (me == null || post == null) return const Missing();
    if (!Perm.apply(me)) return const Missing();

    if (_doneId != null) {
      return SuccessView(
        title: 'Candidature envoyée',
        message: '${data.authorName(post)} la retrouvera dans ses candidatures reçues.',
        actions: [
          CtButton('Suivre ma candidature',
              expand: true,
              onPressed: () => context.pushReplacement('/application/$_doneId')),
          CtButton('Retour à l’accueil', kind: ButtonKind.ghost, onPressed: () => context.go('/')),
        ],
      );
    }
    if (data.hasApplied(post.id) || post.authorId == me.id) {
      return CtPage(title: 'Postuler', children: [
        EmptyState(
            icon: Lx.circleCheck,
            title: post.authorId == me.id ? 'C’est votre offre' : 'Déjà postulé',
            message: 'Une seule candidature par offre est possible.',
            action: 'Mes candidatures',
            onAction: () => context.pushReplacement('/applications')),
      ]);
    }

    final cv = _useProfileCv ? me.cv : _imported;

    Widget option(bool selected, String title, String subtitle, VoidCallback onTap) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: CtCard(
            onTap: onTap,
            color: selected ? context.c.accentSoft : null,
            child: Row(children: [
              Icon(selected ? Lx.circleCheck : Lx.fileText, color: context.c.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: context.t.titleSmall),
                  Text(subtitle, style: context.t.bodySmall),
                ]),
              ),
            ]),
          ),
        );

    final content = switch (_step) {
      0 => [
          Text('Vérifiez les informations transmises au recruteur.',
              style: context.t.bodyMedium),
          const SizedBox(height: 14),
          CtCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ProfileHeader(me),
              const SizedBox(height: 14),
              Text('${me.phone}\n${me.email}', style: context.t.bodyMedium),
              if (me.skills.isNotEmpty) Text(me.skills.join(' · '), style: context.t.titleSmall),
            ]),
          ),
          TextButton(
              onPressed: () => context.push('/profile/edit'),
              child: const Text('Modifier mon profil')),
        ],
      1 => [
          if (me.cv != null)
            option(_useProfileCv, me.cv!.name, 'CV du profil · ${fileSize(me.cv!.size)}',
                () => setState(() => _useProfileCv = true)),
          if (_imported != null)
            option(!_useProfileCv, _imported!.name, 'Importé · ${fileSize(_imported!.size)}',
                () => setState(() => _useProfileCv = false)),
          FileDrop(
              label: 'Importer un autre CV',
              value: null,
              onChanged: (file) => setState(() {
                    _imported = file;
                    _useProfileCv = file == null;
                  })),
        ],
      2 => [
          TextField(
            controller: _message,
            minLines: 6,
            maxLines: 12,
            maxLength: 800,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
                labelText: 'Message de motivation (facultatif)', alignLabelWithHint: true),
          ),
        ],
      _ => [
          CtCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final (label, value) in [
                ('Poste', post.title),
                ('Employeur', data.authorName(post)),
                ('Candidat', me.fullName),
                ('CV', cv?.name ?? 'Aucun'),
                ('Motivation', _message.text.trim().isEmpty ? 'Aucune' : _message.text.trim()),
              ]) ...[
                Text(label, style: context.t.labelSmall),
                Text(value, style: context.t.titleSmall),
                const SizedBox(height: 12),
              ],
            ]),
          ),
        ],
    };

    return PopScope(
      // Le retour (geste ou bouton) revient à l'étape précédente.
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _step--);
      },
      child: CtPage(
        title: 'Postuler',
        bottom: CtButton(
          _step == 3 ? 'Envoyer ma candidature' : 'Continuer',
          icon: _step == 3 ? Lx.send : Lx.arrowRight,
          expand: true,
          onPressed: () async {
            if (_step == 1 && cv == null) {
              toast(context, 'Sélectionnez ou importez un CV.');
              return;
            }
            if (_step < 3) {
              FocusScope.of(context).unfocus();
              setState(() => _step++);
              return;
            }
            JobApplication? sent;
            await guard(context, () async {
              sent = await ref
                  .read(applicationsProvider)
                  .apply(post.id, cv: cv, message: _message.text);
              return null;
            });
            if (sent != null && mounted) setState(() => _doneId = sent!.id);
          },
        ),
        children: [
          Text(post.title, style: context.t.bodySmall),
          const SizedBox(height: 10),
          StepHeader(steps: _titles, index: _step),
          ...content,
        ],
      ),
    );
  }
}
