import 'dart:io';
import 'dart:typed_data';

/// Contenu d'un fichier choisi sur le téléphone, ou null s'il n'existe plus.
Future<Uint8List?> readLocalFile(String path) async {
  final file = File(path);
  return await file.exists() ? file.readAsBytes() : null;
}
