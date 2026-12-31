// Lance ou compile CongoTalent avec les réglages du fichier .env.
//   dart tool/build.dart web    version web (PWA), dans build/web
//   dart tool/build.dart apk    version Android
//   dart tool/build.dart run    essai (ajoutez par exemple : -d chrome)
import 'dart:io';

Future<void> main(List<String> args) async {
  if (!File('pubspec.yaml').existsSync()) {
    stderr.writeln('Lancez cette commande depuis la racine du projet.');
    exit(1);
  }
  final env = File('.env');
  if (!env.existsSync()) {
    File('.env.example').copySync('.env');
    stdout.writeln('Fichier .env créé. Complétez-le puis relancez la commande.');
    exit(1);
  }
  const commands = {
    'web': ['build', 'web', '--release', '--no-web-resources-cdn'],
    'apk': ['build', 'apk', '--release'],
    'run': ['run'],
  };
  final command = args.isEmpty ? null : commands[args.first];
  if (command == null) {
    stderr.writeln('Usage : dart tool/build.dart web | apk | run');
    exit(64);
  }
  final hasUrl = env.readAsLinesSync().any((l) => RegExp(r'^\s*API_URL\s*=\s*\S').hasMatch(l));
  if (args.first == 'apk' && !hasUrl) {
    stderr.writeln('Renseignez API_URL dans .env : la version Android en a besoin.');
    exit(1);
  }
  final process = await Process.start(
      'flutter', [...command, '--dart-define-from-file=.env', ...args.skip(1)],
      runInShell: true, mode: ProcessStartMode.inheritStdio);
  exit(await process.exitCode);
}
