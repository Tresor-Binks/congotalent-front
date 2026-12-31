// Version installée depuis un fichier APK ou Xcode : ni installation de PWA,
// ni notifications push (celles-ci passent par le navigateur).
import '../data/repositories/api_repositories.dart';

bool get canInstall => false;
void showInstall() {}
void showPushSettings() {}

class PushService {
  PushService(Remote remote,
      {required void Function(String? title) onReceived,
      required void Function(String route) onOpened});

  Future<void> accountChanged() async {}
}
