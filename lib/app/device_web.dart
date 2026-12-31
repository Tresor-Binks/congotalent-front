// Version navigateur : installation de la PWA et notifications push (web/pwa.js).
import 'dart:js_interop';

import '../data/repositories/api_repositories.dart';

@JS('ctPwa')
external _Pwa? get _pwa;

extension type _Pwa._(JSObject _) implements JSObject {
  external void connect(JSFunction onSubscription, JSFunction onReceived, JSFunction onOpen);
  external void setSession(bool loggedIn, String key);
  external void showInstall();
  external void showPush();
  external bool isStandalone();
}

bool get canInstall => _pwa != null && !_pwa!.isStandalone();
void showInstall() => _pwa?.showInstall();
void showPushSettings() => _pwa?.showPush();

class PushService {
  PushService(this.remote, {required this.onReceived, required this.onOpened}) {
    _pwa?.connect(
      ((String endpoint, String p256dh, String auth) {
        remote.subscription = {'endpoint': endpoint, 'p256dh': p256dh, 'auth': auth};
        remote.registerDevice();
      }).toJS,
      ((String? title) => onReceived(title)).toJS,
      ((String route) => onOpened(route)).toJS,
    );
  }

  final Remote remote;

  /// Notification arrivée pendant que l'application est ouverte.
  final void Function(String? title) onReceived;

  /// L'utilisateur a touché une notification.
  final void Function(String route) onOpened;

  String? _key, _state;

  /// À appeler quand les données changent : rattache ou détache l'appareil.
  Future<void> accountChanged() async {
    final user = remote.db.sessionUserId;
    _key ??= await remote.pushKey();
    final state = '$user|$_key';
    if (state != _state) {
      _state = state;
      if (user == null) remote.subscription = null;
      _pwa?.setSession(user != null, _key ?? '');
    } else {
      // Nouvel essai si l'enregistrement précédent a échoué.
      await remote.registerDevice();
    }
  }
}
