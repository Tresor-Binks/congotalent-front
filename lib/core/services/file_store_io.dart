import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

/// Copie un fichier choisi dans le dossier privé de l'application pour qu'il
/// reste disponible après redémarrage.
Future<String?> keepFile(String? source, String name, Future<Uint8List> Function() read) async {
  if (source == null) return null;
  final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/cv');
  await dir.create(recursive: true);
  final target = '${dir.path}/${DateTime.now().millisecondsSinceEpoch}_$name';
  await File(source).copy(target);
  return target;
}

/// Sur téléphone, les documents passent par les applications du système.
Future<bool> saveInBrowser(String path, String name) async => false;

Future<bool> fileExists(String path) => File(path).exists();

/// Écrit un fichier temporaire et renvoie son chemin.
Future<String?> writeTemp(String name, List<int> bytes) async {
  final file = File('${(await getTemporaryDirectory()).path}/$name');
  await file.writeAsBytes(bytes);
  return file.path;
}
