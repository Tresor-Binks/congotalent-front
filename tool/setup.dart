// Génère les dossiers natifs android/ et ios/ avec VOTRE version de Flutter,
// puis applique le nom, les icônes et les autorisations de CongoTalent.
// Usage, depuis la racine du projet :  dart tool/setup.dart
import 'dart:io';

Future<void> main() async {
  if (!File('pubspec.yaml').existsSync()) {
    stderr.writeln('Lancez cette commande depuis la racine du projet.');
    exit(1);
  }
  await run(['create', '--platforms=android,ios', '--org', 'cg.congotalent', '--project-name', 'congotalent', '.']);

  // Test d'exemple ajouté par `flutter create`, sans rapport avec l'application.
  final sample = File('test/widget_test.dart');
  if (sample.existsSync() && sample.readAsStringSync().contains('MyApp')) sample.deleteSync();

  // INTERNET n'est déclaré par défaut que pour le débogage : indispensable en « release ».
  // Pas de sauvegarde automatique : le jeton de connexion reste sur ce téléphone.
  edit('android/app/src/main/AndroidManifest.xml', (s) {
    s = s.replaceFirst('android:label="congotalent"',
        'android:label="CongoTalent" android:allowBackup="false"');
    if (!s.contains('android.permission.INTERNET')) {
      s = s.replaceFirst('<application',
          '<uses-permission android:name="android.permission.INTERNET"/>\n    <application');
    }
    return s;
  });

  edit('ios/Runner/Info.plist', (s) {
    s = s.replaceFirst('<string>Congotalent</string>', '<string>CongoTalent</string>');
    if (!s.contains('NSCameraUsageDescription')) {
      final end = s.lastIndexOf('</dict>');
      s = '${s.substring(0, end)}'
          '\t<key>NSCameraUsageDescription</key>\n'
          '\t<string>Prendre une photo de profil ou un logo.</string>\n'
          '\t<key>NSPhotoLibraryUsageDescription</key>\n'
          '\t<string>Choisir une photo de profil ou un logo.</string>\n'
          '${s.substring(end)}';
    }
    return s;
  });

  copy('tool/icons/android', 'android/app/src/main/res');
  copy('tool/icons/ios', 'ios/Runner/Assets.xcassets/AppIcon.appiconset');

  await run(['pub', 'get']);
  stdout.writeln('\nProjet prêt. Complétez .env puis :\n  dart tool/build.dart web\n  dart tool/build.dart apk');
}

Future<void> run(List<String> args) async {
  final p = await Process.start('flutter', args,
      runInShell: true, mode: ProcessStartMode.inheritStdio);
  final code = await p.exitCode;
  if (code != 0) exit(code);
}

void edit(String path, String Function(String) change) {
  final file = File(path);
  if (file.existsSync()) file.writeAsStringSync(change(file.readAsStringSync()));
}

void copy(String from, String to) {
  for (final file in Directory(from).listSync(recursive: true).whereType<File>()) {
    final target = File('$to${file.path.substring(from.length)}');
    target.parent.createSync(recursive: true);
    file.copySync(target.path);
  }
}
