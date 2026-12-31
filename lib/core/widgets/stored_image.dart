import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../../app/config.dart';
import '../../data/repositories/api_repositories.dart' show isRemoteFile;

/// Image enregistrée sur le serveur, ou image tout juste choisie (base64).
class StoredImage extends StatelessWidget {
  const StoredImage(this.value,
      {super.key, this.fit = BoxFit.cover, this.width, this.height, this.fallback});
  final String value;
  final BoxFit fit;
  final double? width, height;

  /// Affiché pendant le chargement ou si l'image est indisponible.
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    Widget placeholder() => SizedBox(width: width, height: height, child: fallback);
    if (!isRemoteFile(value)) {
      return Image.memory(base64Decode(value),
          fit: fit, width: width, height: height, gaplessPlayback: true);
    }
    return Image.network('$apiUrl$value',
        fit: fit,
        width: width,
        height: height,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => placeholder(),
        frameBuilder: (_, child, frame, sync) => sync || frame != null ? child : placeholder());
  }
}
