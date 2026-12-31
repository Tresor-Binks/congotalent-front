import 'dart:typed_data';

/// Dans le navigateur, les fichiers choisis ou téléchargés restent en mémoire.
final _files = <String, Uint8List>{};

String rememberBytes(String name, Uint8List bytes) {
  final path = 'memoire:${_files.length}/$name';
  _files[path] = bytes;
  return path;
}

Future<Uint8List?> readLocalFile(String path) async => _files[path];
