import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/lucide.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/avatar.dart';
import '../../core/widgets/ui.dart';
import '../providers/providers.dart';
import 'post_card.dart';

Future<void> showComments(BuildContext context, String postId) => showCtSheet<void>(
      context,
      (ctx) => SizedBox(
        height: MediaQuery.sizeOf(ctx).height * .72,
        child: CommentsPanel(postId),
      ),
    );

class CommentsPanel extends ConsumerStatefulWidget {
  const CommentsPanel(this.postId, {super.key});
  final String postId;
  @override
  ConsumerState<CommentsPanel> createState() => _CommentsState();
}

class _CommentsState extends ConsumerState<CommentsPanel> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!requireAuth(context, ref)) return;
    final ok = await guard(
        context, () => ref.read(postsProvider).comment(widget.postId, _input.text));
    if (!ok || !mounted) return;
    _input.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(dataProvider);
    final comments = data.comments(widget.postId);
    return Column(children: [
      Text('Commentaires (${comments.length})', style: context.t.titleLarge),
      const SizedBox(height: 8),
      Expanded(
        child: comments.isEmpty
            ? const EmptyState(
                icon: Lx.messageCircle,
                title: 'Aucun commentaire',
                message: 'Lancez la conversation.')
            : ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 4, 8, 8),
                itemCount: comments.length,
                itemBuilder: (context, i) {
                  final c = comments[i];
                  final author = data.user(c.authorId);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      InkWell(
                          onTap: () {
                            final router = GoRouter.of(context);
                            Navigator.pop(context);
                            final company = data.companyOf(c.authorId);
                            router.push(company != null
                                ? '/company/${company.id}'
                                : '/user/${c.authorId}');
                          },
                          child: Avatar(author, size: 36)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                              color: context.c.soft, borderRadius: BorderRadius.circular(16)),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(data.nameOf(c.authorId),
                                style: context.t.titleSmall),
                            Text(timeAgo(c.createdAt), style: context.t.labelSmall),
                            const SizedBox(height: 4),
                            Text(c.text, style: context.t.bodyMedium),
                          ]),
                        ),
                      ),
                      if (c.authorId == data.db.sessionUserId)
                        CtIconButton(Lx.trash2, label: 'Supprimer mon commentaire', onTap: () async {
                          if (await confirm(context,
                              title: 'Supprimer ?',
                              message: 'Ce commentaire sera retiré.',
                              action: 'Supprimer',
                              danger: true)) {
                            if (context.mounted) {
                              guard(context, () => ref.read(postsProvider).deleteComment(c.id));
                            }
                          }
                        })
                      else
                        const SizedBox(width: 8),
                    ]),
                  );
                },
              ),
      ),
      if (!(data.me?.isAdmin ?? false))
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 8, 16),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: _input,
              minLines: 1,
              maxLines: 4,
              maxLength: 500,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Votre commentaire…', counterText: ''),
            ),
          ),
          CtIconButton(Lx.send, label: 'Envoyer', color: context.c.accent, onTap: _send),
        ]),
      ),
    ]);
  }
}
