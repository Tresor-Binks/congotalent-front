import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/theme.dart';
import '../core/widgets/ui.dart';
import '../data/repositories/repositories.dart';
import '../shared/providers/providers.dart';
import 'device_web.dart' if (dart.library.io) 'device_io.dart';
import 'router.dart';

/// Charge les données avant d'afficher l'application, puis les tient à jour :
/// au retour au premier plan et toutes les deux minutes.
class ConnectionGate extends ConsumerStatefulWidget {
  const ConnectionGate({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<ConnectionGate> createState() => _ConnectionGateState();
}

class _ConnectionGateState extends ConsumerState<ConnectionGate> with WidgetsBindingObserver {
  Timer? _timer;
  String? _error;
  String? _notice;
  late final _push = PushService(
    ref.read(remoteProvider),
    onReceived: (title) async {
      await _refresh();
      if (mounted && title != null) setState(() => _notice = title);
    },
    onOpened: (route) => ref.read(routerProvider).push(route),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(minutes: 2), (_) => _refresh());
  }

  Future<void> _load() async {
    setState(() => _error = null);
    final remote = ref.read(remoteProvider);
    try {
      await remote.sync();
    } on DomainException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = 'Le chargement a échoué. Vérifiez que l’application est à jour.';
    }
    if (!mounted) return;
    setState(() => _notice = remote.takeNotice());
    if (remote.loaded) _push.accountChanged();
  }

  Future<void> _refresh() async {
    final remote = ref.read(remoteProvider);
    if (!remote.loaded) return;
    await remote.refresh();
    _push.accountChanged();
    final message = remote.takeNotice();
    if (message != null && mounted) setState(() => _notice = message);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refresh();
      _schedule();
    } else if (state == AppLifecycleState.paused) {
      _timer?.cancel();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(dataProvider);
    // Connexion ou déconnexion : le téléphone suit le compte.
    ref.listen(dataProvider, (_, _) => _push.accountChanged());
    final remote = ref.read(remoteProvider);
    // Un message peut arriver pendant une action (session fermée par le serveur).
    final notice = _notice ?? remote.notice;
    if (!remote.loaded) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Image.asset('assets/logo/icon.png', width: 96, height: 96),
              const SizedBox(height: 24),
              if (_error == null)
                const CircularProgressIndicator()
              else ...[
                Text(_error!, style: context.t.titleSmall, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                CtButton('Réessayer', expand: true, onPressed: _load),
              ],
            ]),
          ),
        ),
      );
    }
    return Stack(children: [
      widget.child,
      if (notice != null)
        Positioned(
          left: 16,
          right: 16,
          top: MediaQuery.paddingOf(context).top + 8,
          child: Material(
            elevation: 6,
            color: context.c.surface,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
              child: Row(children: [
                Expanded(child: Text(notice, style: context.t.titleSmall)),
                TextButton(
                  onPressed: () => setState(() {
                    _notice = null;
                    remote.takeNotice();
                  }),
                  child: const Text('OK'),
                ),
              ]),
            ),
          ),
        ),
    ]);
  }
}
