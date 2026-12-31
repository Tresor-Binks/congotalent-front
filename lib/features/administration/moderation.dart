// Actions de modération d'une publication.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/lucide.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/forms.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/models.dart';
import '../../shared/providers/providers.dart';

/// Demande un motif. Renvoie `null` si l'action est abandonnée.
Future<String?> askReason(BuildContext context, String title, String action) =>
    showCtSheet<String>(context, (_) => _ReasonSheet(title, action));

class _ReasonSheet extends StatefulWidget {
  const _ReasonSheet(this.title, this.action);
  final String title, action;
  @override
  State<_ReasonSheet> createState() => _ReasonSheetState();
}

class _ReasonSheetState extends State<_ReasonSheet> {
  final _form = GlobalKey<FormState>();
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, bottomGap),
        child: Form(
          key: _form,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(widget.title, style: context.t.headlineSmall),
            const SizedBox(height: 14),
            Field(_reason, 'Motif', lines: 3),
            const SizedBox(height: 16),
            CtButton(widget.action, expand: true, onPressed: () {
              if (_form.currentState!.validate()) Navigator.pop(context, _reason.text.trim());
            }),
          ]),
        ),
      );
}

/// Masquer, rétablir, supprimer, examiner les signalements.
class ModerationActions extends ConsumerWidget {
  const ModerationActions(this.post, {super.key});
  final Post post;

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    final ok = await confirm(context,
        title: 'Supprimer la publication ?',
        message: 'Cette action est définitive.',
        action: 'Supprimer',
        danger: true);
    if (!ok || !context.mounted) return;
    // Depuis la page de détail, revenir avant que la publication disparaisse.
    final onDetail = GoRouterState.of(context).uri.path == '/post/${post.id}';
    final router = GoRouter.of(context);
    final repo = ref.read(adminProvider);
    final done = await guard(context, () => repo.removePostAsAdmin(post.id),
        success: 'Publication supprimée.');
    if (done && onDetail && router.canPop()) router.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(adminProvider);
    final off = post.status == PostStatus.hidden;

    Widget button(String label, IconData icon, ButtonKind kind, dynamic Function() onTap) =>
        Expanded(
            child: CtButton(label,
                icon: icon, kind: kind, compact: true, expand: true, onPressed: onTap));

    Future<void> withReason(PostStatus status, String title, String action) async {
      final reason = await askReason(context, title, action);
      if (reason != null && context.mounted) {
        await guard(context, () => repo.moderate(post.id, status, reason: reason),
            success: 'L’auteur est notifié.');
      }
    }

    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (post.reports.isNotEmpty) ...[
        CtButton('Examiner ${post.reports.length} signalement(s)',
            icon: Lx.flag,
            kind: ButtonKind.ghost,
            compact: true,
            expand: true,
            onPressed: () => showCtSheet<void>(context, (_) => _ReportsSheet(post.id))),
        const SizedBox(height: 8),
      ],
      Row(children: [
        if (off)
          button('Réactiver', Lx.rotateCcw, ButtonKind.primary,
              () => guard(context, () => repo.moderate(post.id, PostStatus.active),
                  success: 'Publication rétablie.'))
        else
          button('Masquer', Lx.eyeOff, ButtonKind.secondary,
              () => withReason(PostStatus.hidden, 'Masquer la publication', 'Masquer')),
        const SizedBox(width: 8),
        button('Supprimer', Lx.trash2, ButtonKind.danger, () => _remove(context, ref)),
      ]),
    ]);
  }
}

class _ReportsSheet extends ConsumerWidget {
  const _ReportsSheet(this.postId);
  final String postId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(dataProvider);
    final reports = data.post(postId)?.reports ?? const <Report>[];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, bottomGap),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('Signalements', style: context.t.headlineSmall),
        const SizedBox(height: 10),
        for (final r in reports)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Lx.flag, color: context.c.danger),
            title: Text(r.reason, style: context.t.titleSmall),
            subtitle: Text(
                '${data.nameOf(r.userId)} · ${timeAgo(r.at)}'
                '${r.details.isEmpty ? '' : '\n${r.details}'}',
                style: context.t.bodySmall),
          ),
        const SizedBox(height: 10),
        CtButton('Classer sans suite',
            expand: true,
            kind: ButtonKind.secondary,
            onPressed: () async {
              await guard(context, () => ref.read(adminProvider).dismissReports(postId),
                  success: 'Signalements classés.');
              if (context.mounted) Navigator.pop(context);
            }),
      ]),
    );
  }
}
