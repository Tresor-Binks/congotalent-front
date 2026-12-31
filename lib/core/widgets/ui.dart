// Composants du design system.

import 'package:material_ui/material_ui.dart';

import '../../data/repositories/repositories.dart';
import '../theme/lucide.dart';
import '../theme/theme.dart';
import 'toast.dart';

export 'toast.dart';

/// Espace réservé sous les listes pour que la barre flottante ne masque rien.
const navClearance = 28.0;

/// Marge sous le dernier élément interactif d'une page (en plus des zones système).
const bottomGap = 28.0;

/// Carte : surface, liseré discret, ombre très légère.
class CtCard extends StatelessWidget {
  const CtCard(
      {super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(18), this.color});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(22);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
              color: Brand.navy.withValues(alpha: .05),
              blurRadius: 18,
              offset: const Offset(0, 6)),
        ],
      ),
      child: Material(
        color: color ?? context.c.surface,
        shape: RoundedRectangleBorder(
            borderRadius: radius, side: BorderSide(color: context.c.line)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      ),
    );
  }
}

enum ButtonKind { primary, secondary, ghost, danger }

/// Bouton. Si [onPressed] est asynchrone, un indicateur s'affiche et les doubles
/// appuis sont ignorés.
class CtButton extends StatefulWidget {
  const CtButton(this.label,
      {super.key,
      required this.onPressed,
      this.icon,
      this.kind = ButtonKind.primary,
      this.expand = false,
      this.compact = false});
  final String label;
  final dynamic Function()? onPressed;
  final IconData? icon;
  final ButtonKind kind;
  final bool expand, compact;

  @override
  State<CtButton> createState() => _CtButtonState();
}

class _CtButtonState extends State<CtButton> {
  bool _busy = false;

  Future<void> _run() async {
    final result = widget.onPressed!();
    if (result is! Future) return;
    setState(() => _busy = true);
    try {
      await result;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final (bg, fg, side) = switch (widget.kind) {
      ButtonKind.primary => (c.accent, Theme.of(context).colorScheme.onPrimary, Colors.transparent),
      ButtonKind.secondary => (c.surface, c.ink, c.line),
      ButtonKind.ghost => (Colors.transparent, c.accent, Colors.transparent),
      ButtonKind.danger => (c.danger.withValues(alpha: .1), c.danger, Colors.transparent),
    };
    final enabled = widget.onPressed != null;
    final button = Opacity(
      opacity: enabled ? 1 : .5,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(widget.compact ? 12 : 16),
            side: BorderSide(color: side)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled && !_busy ? _run : null,
          child: Container(
            constraints: BoxConstraints(minHeight: widget.compact ? 44 : 52),
            padding: EdgeInsets.symmetric(horizontal: widget.compact ? 14 : 20, vertical: 10),
            child: Row(
              mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_busy)
                  SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2.2, color: fg))
                else if (widget.icon != null)
                  Icon(widget.icon, size: 18, color: fg),
                if (_busy || widget.icon != null) const SizedBox(width: 8),
                Flexible(
                  child: Text(widget.label,
                      textAlign: TextAlign.center,
                      style: context.t.labelLarge!.copyWith(color: fg)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return Semantics(button: true, enabled: enabled, child: button);
  }
}

class CtIconButton extends StatelessWidget {
  const CtIconButton(this.icon,
      {super.key, required this.label, required this.onTap, this.color, this.filled = false, this.badge = 0});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  final bool filled;
  final int badge;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: label,
        onPressed: onTap,
        style: filled
            ? IconButton.styleFrom(
                backgroundColor: context.c.surface,
                side: BorderSide(color: context.c.line),
                minimumSize: const Size(46, 46))
            : null,
        icon: Badge(
          isLabelVisible: badge > 0,
          label: Text('$badge'),
          backgroundColor: Brand.red,
          textColor: Colors.white,
          child: Icon(icon, size: 21, color: color ?? context.c.ink),
        ),
      );
}

/// Petite étiquette d'information.
class Tag extends StatelessWidget {
  const Tag(this.label, {super.key, this.icon, this.color, this.background});
  final String label;
  final IconData? icon;
  final Color? color, background;

  @override
  Widget build(BuildContext context) {
    final fg = color ?? context.c.ink;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
          color: background ?? context.c.soft, borderRadius: BorderRadius.circular(9)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 13, color: fg), const SizedBox(width: 5)],
        Flexible(
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.t.labelSmall!.copyWith(color: fg))),
      ]),
    );
  }
}

class VerifiedMark extends StatelessWidget {
  const VerifiedMark({super.key, this.size = 15});
  final double size;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Icon(Lx.badgeCheck,
            size: size, color: context.c.accent, semanticLabel: 'Profil vérifié'),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 12),
        child: Row(children: [
          Expanded(child: Text(title, style: context.t.titleLarge)),
          if (action != null) TextButton(onPressed: onAction, child: Text(action!)),
        ]),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState(
      {super.key, required this.icon, required this.title, required this.message, this.action, this.onAction});
  final IconData icon;
  final String title, message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(32, 32, 32, 32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Stack(alignment: Alignment.center, children: [
              Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(color: context.c.soft, shape: BoxShape.circle)),
              const Positioned(
                  right: 10, top: 12, child: CircleAvatar(radius: 7, backgroundColor: Brand.gold)),
              Icon(icon, size: 38, color: context.c.ink),
            ]),
            const SizedBox(height: 20),
            Text(title, textAlign: TextAlign.center, style: context.t.headlineSmall),
            const SizedBox(height: 8),
            Text(message,
                textAlign: TextAlign.center,
                style: context.t.bodyMedium!.copyWith(color: context.c.muted)),
            if (action != null) ...[
              const SizedBox(height: 20),
              CtButton(action!, onPressed: onAction),
            ],
          ]),
        ),
      );
}

/// Apparition douce, décalée selon [index].
class Reveal extends StatelessWidget {
  const Reveal({super.key, required this.child, this.index = 0});
  final Widget child;
  final int index;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final delay = index.clamp(0, 5) * 55;
    final total = 280 + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delay / total, 1, curve: Curves.easeOutCubic),
      builder: (_, v, child) => Opacity(
          opacity: v, child: Transform.translate(offset: Offset(0, 14 * (1 - v)), child: child)),
      child: child,
    );
  }
}

class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.height = 16, this.width = double.infinity, this.radius = 8});
  final double height, width, radius;
  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween(begin: .45, end: 1.0).animate(_a),
        child: Container(
          height: widget.height,
          width: widget.width,
          decoration: BoxDecoration(
              color: context.c.soft, borderRadius: BorderRadius.circular(widget.radius)),
        ),
      );
}

class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key});
  @override
  Widget build(BuildContext context) => const CtCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Skeleton(width: 44, height: 44, radius: 15),
            SizedBox(width: 12),
            Skeleton(width: 140),
          ]),
          SizedBox(height: 18),
          Skeleton(height: 20, width: 220),
          SizedBox(height: 10),
          Skeleton(),
          SizedBox(height: 8),
          Skeleton(width: 180),
          SizedBox(height: 16),
          Skeleton(height: 28, width: 260),
        ]),
      );
}

/// Sélecteur à indicateur glissant.
class Segmented extends StatelessWidget {
  const Segmented({super.key, required this.labels, required this.index, required this.onChanged});
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Container(
        height: 48,
        padding: const EdgeInsets.all(4),
        decoration:
            BoxDecoration(color: context.c.soft, borderRadius: BorderRadius.circular(16)),
        child: Stack(children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: Alignment(labels.length == 1 ? 0 : -1 + 2 * index / (labels.length - 1), 0),
            child: FractionallySizedBox(
              widthFactor: 1 / labels.length,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                    color: context.c.surface, borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          Row(children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: i == index,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onChanged(i),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(labels[i],
                              style: context.t.labelLarge!.copyWith(
                                  color: i == index ? context.c.ink : context.c.muted)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ]),
      );
}

/// Choix unique en pastilles. Un second appui désélectionne.
class ChoiceWrap extends StatelessWidget {
  const ChoiceWrap(
      {super.key, required this.options, required this.value, required this.onChanged});
  final List<String> options;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: [
        for (final o in options)
          ChoiceChip(
            label: Text(o),
            selected: o == value,
            showCheckmark: false,
            backgroundColor: context.c.surface,
            selectedColor: context.c.accentSoft,
            side: BorderSide(color: o == value ? context.c.accent : context.c.line),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            labelStyle: context.t.labelMedium,
            onSelected: (s) => onChanged(s ? o : null),
          ),
      ]);
}

/// Liste déroulante de formulaire.
class CtDropdown extends StatelessWidget {
  const CtDropdown(
      {super.key,
      required this.label,
      required this.options,
      required this.value,
      required this.onChanged,
      this.optional = false});
  final String label;
  final List<String> options;
  final String? value;
  final ValueChanged<String?> onChanged;
  final bool optional;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
        key: ValueKey(value),
        initialValue: value,
        isExpanded: true,
        icon: const Icon(Lx.chevronDown, size: 18),
        borderRadius: BorderRadius.circular(14),
        decoration: InputDecoration(labelText: label),
        items: [
          if (optional) const DropdownMenuItem(value: null, child: Text('Indifférent')),
          for (final o in options)
            DropdownMenuItem(value: o, child: Text(o, overflow: TextOverflow.ellipsis)),
        ],
        validator: optional ? null : (v) => v == null ? 'Faites un choix.' : null,
        onChanged: onChanged,
      );
}

/// Exécute une action métier et affiche son erreur éventuelle.
Future<bool> guard(BuildContext context, Future<Object?> Function() action, {String? success}) async {
  try {
    await action();
    if (success != null && context.mounted) toast(context, success, kind: ToastKind.success);
    return true;
  } on DomainException catch (e) {
    if (context.mounted) toast(context, e.message, kind: ToastKind.error);
  } catch (_) {
    if (context.mounted) {
      toast(context, 'Une erreur locale est survenue. Réessayez.', kind: ToastKind.error);
    }
  }
  return false;
}

Future<bool> confirm(BuildContext context,
    {required String title, required String message, required String action, bool danger = false}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      actions: [
        CtButton('Annuler',
            kind: ButtonKind.secondary, compact: true, onPressed: () => Navigator.pop(ctx, false)),
        CtButton(action,
            kind: danger ? ButtonKind.danger : ButtonKind.primary,
            compact: true,
            onPressed: () => Navigator.pop(ctx, true)),
      ],
    ),
  );
  return ok ?? false;
}

Future<T?> showCtSheet<T>(BuildContext context, WidgetBuilder builder) => showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: SafeArea(
          top: false,
          child: Padding(padding: const EdgeInsets.only(bottom: 12), child: builder(ctx)),
        ),
      ),
    );

/// Ligne de menu (profil, paramètres…).
class MenuTile extends StatelessWidget {
  const MenuTile(this.icon, this.label,
      {super.key, required this.onTap, this.subtitle, this.trailing, this.danger = false});
  final IconData icon;
  final String label;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? context.c.danger : context.c.ink;
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 40,
        height: 40,
        decoration:
            BoxDecoration(color: context.c.soft, borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, size: 19, color: color),
      ),
      title: Text(label, style: context.t.titleSmall!.copyWith(color: color)),
      subtitle: subtitle == null ? null : Text(subtitle!, style: context.t.bodySmall),
      trailing: trailing ?? Icon(Lx.chevronRight, size: 18, color: context.c.muted),
    );
  }
}

class MenuGroup extends StatelessWidget {
  const MenuGroup({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => CtCard(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(children: children),
      );
}

/// Page standard avec barre de titre et contenu centré sur grand écran.
class CtPage extends StatelessWidget {
  const CtPage({super.key, required this.title, required this.children, this.actions, this.bottom});
  final String title;
  final List<Widget> children;
  final List<Widget>? actions;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title), actions: actions),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, bottomGap),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ),
        bottomNavigationBar: bottom == null ? null : BottomActions(child: bottom!),
      );
}

/// Zone d'actions fixée en bas, au-dessus des barres système et du clavier.
class BottomActions extends StatelessWidget {
  const BottomActions({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return DecoratedBox(
      decoration: BoxDecoration(
          color: context.c.surface, border: Border(top: BorderSide(color: context.c.line))),
      child: Padding(
        padding: EdgeInsets.only(bottom: keyboard),
        child: SafeArea(
          top: false,
          child: Padding(
              padding: EdgeInsets.fromLTRB(20, 14, 20, keyboard > 0 ? 14 : 24), child: child),
        ),
      ),
    );
  }
}

class Missing extends StatelessWidget {
  const Missing({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: const EmptyState(
            icon: Lx.searchX,
            title: 'Contenu indisponible',
            message: 'Il a peut-être été supprimé.'),
      );
}
