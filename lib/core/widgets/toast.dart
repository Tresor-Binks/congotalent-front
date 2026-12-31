// Notifications temporaires de l'application (remplacent les SnackBars).

import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../theme/lucide.dart';
import '../theme/theme.dart';

enum ToastKind { info, success, error }

OverlayEntry? _current;

void toast(BuildContext context, String message, {ToastKind kind = ToastKind.info}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  _current?.remove();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Toast(
      message: message,
      kind: kind,
      onDone: () {
        if (_current == entry) {
          entry.remove();
          _current = null;
        }
      },
    ),
  );
  _current = entry;
  overlay.insert(entry);
}

class _Toast extends StatefulWidget {
  const _Toast({required this.message, required this.kind, required this.onDone});
  final String message;
  final ToastKind kind;
  final VoidCallback onDone;
  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final _a =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 280))..forward();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 2800), _close);
  }

  Future<void> _close() async {
    _timer?.cancel();
    if (!mounted) return;
    await _a.reverse().orCancel.catchError((_) {});
    if (mounted) widget.onDone();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (widget.kind) {
      ToastKind.success => (Lx.check, Brand.green),
      ToastKind.error => (Lx.circleAlert, Brand.red),
      ToastKind.info => (Lx.info, Brand.gold),
    };
    final curve = CurvedAnimation(parent: _a, curve: Curves.easeOutCubic);
    return Positioned(
      top: MediaQuery.paddingOf(context).top + 10,
      left: 16,
      right: 16,
      child: Align(
        alignment: Alignment.topCenter,
        child: FadeTransition(
          opacity: curve,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, -.6), end: Offset.zero).animate(curve),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Semantics(
                liveRegion: true,
                child: GestureDetector(
                  onTap: _close,
                  child: Material(
                    color: Brand.navy,
                    elevation: 8,
                    shadowColor: Brand.navy.withValues(alpha: .35),
                    borderRadius: BorderRadius.circular(18),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 18, 12),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        CircleAvatar(
                            radius: 15,
                            backgroundColor: color,
                            child: Icon(icon, size: 16, color: Colors.white)),
                        const SizedBox(width: 12),
                        Flexible(
                          child: Text(widget.message,
                              style: context.t.titleSmall!.copyWith(color: Colors.white)),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
