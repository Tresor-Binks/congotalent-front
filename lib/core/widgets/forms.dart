// Briques des formulaires : sections, étapes, champs, choix et zones d'import.


import 'package:material_ui/material_ui.dart';

import '../../data/models/models.dart';
import '../services/device_services.dart';
import '../theme/lucide.dart';
import '../theme/theme.dart';
import '../utils/format.dart';
import '../utils/validators.dart' as v;
import 'ui.dart';
import 'stored_image.dart';

/// Bloc de formulaire avec titre, sous-titre et champs espacés.
class FormSection extends StatelessWidget {
  const FormSection(this.title, {super.key, this.subtitle, required this.icon, required this.children});
  final String title;
  final String? subtitle;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: CtCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                    color: context.c.accentSoft, borderRadius: BorderRadius.circular(11)),
                child: Icon(icon, size: 17, color: context.c.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: context.t.titleMedium),
                  if (subtitle != null) Text(subtitle!, style: context.t.bodySmall),
                ]),
              ),
            ]),
            for (final child in children) ...[const SizedBox(height: 14), child],
          ]),
        ),
      );
}

/// Champ texte homogène. Obligatoire sauf indication contraire.
class Field extends StatelessWidget {
  const Field(this.controller, this.label,
      {super.key,
      this.icon,
      this.hint,
      this.validator,
      this.type,
      this.lines = 1,
      this.optional = false});
  final TextEditingController controller;
  final String label;
  final String? hint;
  final IconData? icon;
  final String? Function(String?)? validator;
  final TextInputType? type;
  final int lines;
  final bool optional;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        keyboardType: type ?? (lines > 1 ? TextInputType.multiline : null),
        minLines: lines,
        maxLines: lines > 1 ? lines + 3 : 1,
        textCapitalization: type == null ? TextCapitalization.sentences : TextCapitalization.none,
        textInputAction: lines > 1 ? TextInputAction.newline : TextInputAction.next,
        validator: validator ?? (optional ? null : v.required_),
        decoration: InputDecoration(
          labelText: optional ? '$label (facultatif)' : label,
          hintText: hint,
          alignLabelWithHint: lines > 1,
          prefixIcon: icon == null ? null : Icon(icon, size: 19),
        ),
      );
}

/// Choix par pastilles intégré à la validation du formulaire.
class ChipField extends StatelessWidget {
  const ChipField(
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
  Widget build(BuildContext context) => FormField<String>(
        key: ValueKey('$label$value'),
        initialValue: value,
        validator: (x) => optional || x != null ? null : 'Faites un choix.',
        builder: (state) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(optional ? '$label (facultatif)' : label, style: context.t.titleSmall),
          const SizedBox(height: 8),
          ChoiceWrap(
              options: options,
              value: value,
              onChanged: (x) {
                state.didChange(x);
                onChanged(x);
              }),
          if (state.hasError)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(state.errorText!,
                  style: context.t.bodySmall!.copyWith(color: context.c.danger)),
            ),
        ]),
      );
}

/// Progression d'un formulaire long.
class StepHeader extends StatelessWidget {
  const StepHeader({super.key, required this.steps, required this.index});
  final List<String> steps;
  final int index;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            for (var i = 0; i < steps.length; i++)
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  height: 6,
                  margin: EdgeInsets.only(right: i == steps.length - 1 ? 0 : 6),
                  decoration: BoxDecoration(
                    color: i <= index ? context.c.accent : context.c.line,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 12),
          Text('Étape ${index + 1} sur ${steps.length}', style: context.t.labelSmall),
          Text(steps[index], style: context.t.headlineSmall),
        ]),
      );
}

class _Dashed extends CustomPainter {
  _Dashed(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18)));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 11) {
        canvas.drawPath(metric.extractPath(d, d + 6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_Dashed old) => old.color != color;
}

class _Zone extends StatelessWidget {
  const _Zone({required this.icon, required this.label, required this.hint, required this.onTap});
  final IconData icon;
  final String label, hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: CustomPaint(
            painter: _Dashed(context.c.muted.withValues(alpha: .5)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              child: Column(children: [
                CircleAvatar(
                    radius: 22,
                    backgroundColor: context.c.soft,
                    child: Icon(icon, size: 20, color: context.c.ink)),
                const SizedBox(height: 10),
                Text(label, textAlign: TextAlign.center, style: context.t.titleSmall),
                const SizedBox(height: 2),
                Text(hint, textAlign: TextAlign.center, style: context.t.bodySmall),
              ]),
            ),
          ),
        ),
      );
}

class _Actions extends StatelessWidget {
  const _Actions({required this.replace, required this.remove});
  final VoidCallback replace, remove;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        CtIconButton(Lx.pencil, label: 'Remplacer', onTap: replace),
        CtIconButton(Lx.trash2, label: 'Supprimer', color: context.c.danger, onTap: remove),
      ]);
}

/// Import d'une image (photo, logo, couverture) avec aperçu.
class ImageDrop extends StatelessWidget {
  const ImageDrop(
      {super.key,
      required this.label,
      required this.value,
      required this.onChanged,
      this.wide = false});
  final String label;
  final String? value;
  final ValueChanged<String?> onChanged;
  final bool wide;

  Future<void> _pick(BuildContext context) async {
    final image = await pickImage(context);
    if (image == null || !context.mounted) return;
    onChanged(image);
    toast(context, '$label : image ajoutée', kind: ToastKind.success);
  }

  @override
  Widget build(BuildContext context) {
    if (value == null) {
      return _Zone(
          icon: Lx.image,
          label: label,
          hint: 'JPG ou PNG · galerie ou appareil photo',
          onTap: () => _pick(context));
    }
    final image = StoredImage(value!,
        height: wide ? 130 : 76, width: wide ? double.infinity : 76);
    final actions = _Actions(replace: () => _pick(context), remove: () => onChanged(null));
    final preview = ClipRRect(borderRadius: BorderRadius.circular(16), child: image);
    return wide
        ? Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Semantics(label: label, child: preview),
            actions,
          ])
        : Row(children: [
            preview,
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: context.t.titleSmall)),
            actions,
          ]);
  }
}

/// Import d'un PDF (CV, justificatif).
class FileDrop extends StatelessWidget {
  const FileDrop({super.key, required this.label, required this.value, required this.onChanged});
  final String label;
  final CvFile? value;
  final ValueChanged<CvFile?> onChanged;

  Future<void> _pick(BuildContext context) async {
    final file = await pickCv(context);
    if (file == null || !context.mounted) return;
    onChanged(file);
    toast(context, 'Fichier ajouté', kind: ToastKind.success);
  }

  @override
  Widget build(BuildContext context) {
    final file = value;
    if (file == null) {
      return _Zone(
          icon: Lx.upload, label: label, hint: 'PDF · 8 Mo maximum', onTap: () => _pick(context));
    }
    return FileTile(file,
        trailing: _Actions(replace: () => _pick(context), remove: () => onChanged(null)));
  }
}

/// Fichier sélectionné ou joint.
class FileTile extends StatelessWidget {
  const FileTile(this.file, {super.key, this.trailing, this.onTap});
  final CvFile file;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: context.c.soft,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
            child: Row(children: [
              Icon(Lx.fileText, color: context.c.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(file.name,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: context.t.titleSmall),
                  Text(fileSize(file.size), style: context.t.bodySmall),
                ]),
              ),
              trailing ?? const SizedBox(height: 44),
            ]),
          ),
        ),
      );
}
