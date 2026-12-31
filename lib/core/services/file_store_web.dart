// Navigateur : pas de système de fichiers. Les contenus restent en mémoire et
// l'ouverture d'un document le télécharge.
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import '../../data/local_storage/file_bytes_web.dart';

Future<String?> keepFile(String? source, String name, Future<Uint8List> Function() read) async =>
    rememberBytes(name, await read());

Future<bool> fileExists(String path) async => await readLocalFile(path) != null;

Future<String?> writeTemp(String name, List<int> bytes) async =>
    rememberBytes(name, Uint8List.fromList(bytes));

/// Enregistre le fichier sur l'appareil. Renvoie false s'il n'est plus disponible.
Future<bool> saveInBrowser(String path, String name) async {
  final bytes = await readLocalFile(path);
  if (bytes == null) return false;
  final url = web.URL.createObjectURL(web.Blob(
      [bytes.toJS].toJS, web.BlobPropertyBag(type: 'application/octet-stream')));
  final link = web.HTMLAnchorElement()
    ..href = url
    ..download = name;
  web.document.body!.appendChild(link);
  link.click();
  link.remove();
  // Laisse au navigateur le temps de démarrer le téléchargement.
  Future.delayed(const Duration(minutes: 1), () => web.URL.revokeObjectURL(url));
  return true;
}
