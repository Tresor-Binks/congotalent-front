// Badges de statut des publications et des entreprises.

import 'package:material_ui/material_ui.dart';

import '../../core/theme/lucide.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/ui.dart';
import '../../data/models/models.dart';

class PostStatusTag extends StatelessWidget {
  const PostStatusTag(this.status, {super.key});
  final PostStatus status;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (status) {
      PostStatus.draft => (context.c.muted, Lx.pencil),
      PostStatus.active => (context.c.accent, Lx.circleCheck),
      PostStatus.closed => (context.c.ink, Lx.lock),
      PostStatus.hidden => (context.c.danger, Lx.eyeOff),
    };
    return Tag(status.label, icon: icon, color: color, background: color.withValues(alpha: .12));
  }
}

class VerificationTag extends StatelessWidget {
  const VerificationTag(this.company, {super.key});
  final Company company;

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (company.verification) {
      Verification.unverified => (context.c.goldInk, Lx.hourglass),
      Verification.verified => (context.c.accent, Lx.badgeCheck),
      Verification.rejected => (context.c.danger, Lx.circleAlert),
    };
    return Wrap(spacing: 8, runSpacing: 6, children: [
      Tag(company.verification.label,
          icon: icon, color: color, background: color.withValues(alpha: .12)),
      if (!company.isActive)
        Tag('Suspendue',
            color: context.c.danger, background: context.c.danger.withValues(alpha: .12)),
    ]);
  }
}

/// Liste horizontale de filtres.
class FilterBar extends StatelessWidget {
  const FilterBar({super.key, required this.labels, required this.index, required this.onChanged});
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (var i = 0; i < labels.length; i++)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(labels[i]),
                selected: i == index,
                showCheckmark: false,
                backgroundColor: context.c.surface,
                selectedColor: context.c.accentSoft,
                side: BorderSide(color: i == index ? context.c.accent : context.c.line),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                labelStyle: context.t.labelMedium,
                onSelected: (_) => onChanged(i),
              ),
            ),
        ]),
      );
}
