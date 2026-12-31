// Accès aux fonctions du téléphone : photos, PDF, partage, appel, liens.

import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:open_file/open_file.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models/models.dart';
import '../../data/repositories/api_repositories.dart' show isRemoteFile;
import '../../data/repositories/repositories.dart';
import '../../shared/providers/providers.dart';
import '../theme/lucide.dart';
import '../widgets/ui.dart';
import 'file_store_web.dart' if (dart.library.io) 'file_store_io.dart';

/// Demande la source puis renvoie l'image réduite, encodée en base64.
Future<String?> pickImage(BuildContext context) async {
  final source = await showCtSheet<ImageSource>(
    context,
    (ctx) => Column(mainAxisSize: MainAxisSize.min, children: [
      MenuTile(Lx.image, 'Choisir dans la galerie',
          onTap: () => Navigator.pop(ctx, ImageSource.gallery)),
      MenuTile(Lx.camera, 'Prendre une photo',
          onTap: () => Navigator.pop(ctx, ImageSource.camera)),
      const SizedBox(height: 12),
    ]),
  );
  if (source == null) return null;
  try {
    final file = await ImagePicker()
        .pickImage(source: source, maxWidth: 640, maxHeight: 640, imageQuality: 80);
    return file == null ? null : base64Encode(await file.readAsBytes());
  } catch (_) {
    if (context.mounted) {
      toast(context, 'Accès refusé ou indisponible. Vérifiez les autorisations.');
    }
    return null;
  }
}

/// Importe un CV au format PDF (8 Mo maximum).
Future<CvFile?> pickCv(BuildContext context) async {
  try {
    final file =
        await FilePicker.pickFile(type: FileType.custom, allowedExtensions: const ['pdf']);
    if (file == null) return null;
    final size = await file.length() ?? 0;
    if (!file.name.toLowerCase().endsWith('.pdf') || size > 8 * 1024 * 1024) {
      if (context.mounted) toast(context, 'Choisissez un PDF de 8 Mo maximum.');
      return null;
    }
    return CvFile(name: file.name, size: size, path: await keepFile(file.path, file.name, file.readAsBytes));
  } catch (_) {
    if (context.mounted) toast(context, "Impossible d'importer ce fichier.");
    return null;
  }
}

/// Chemin local d'un fichier : téléchargé depuis le serveur avec les droits du
/// compte connecté, ou fichier qui vient d'être choisi.
Future<String> _localCopy(BuildContext context, CvFile file) async {
  final path = file.path;
  if (path != null && isRemoteFile(path)) {
    final api = ProviderScope.containerOf(context, listen: false).read(remoteProvider).api;
    // Le nom vient d'un autre utilisateur : aucun séparateur de dossier.
    final safe = file.name.replaceAll(RegExp(r'[^\w. ()-]', unicode: true), '_');
    final saved = await writeTemp('${path.split('/').last}-$safe', await api.download(path));
    if (saved != null) return saved;
  } else if (path != null && await fileExists(path)) {
    return path;
  }
  throw DomainException('Fichier introuvable.');
}

Future<void> _saveFromBrowser(BuildContext context, CvFile cv) async {
  if (!await saveInBrowser(await _localCopy(context, cv), cv.name)) {
    throw DomainException('Fichier introuvable.');
  }
}

/// Ouvre un PDF ou un justificatif avec une application du téléphone.
Future<void> openCv(BuildContext context, CvFile cv) async {
  try {
    if (kIsWeb) return await _saveFromBrowser(context, cv);
    final result = await OpenFile.open(await _localCopy(context, cv));
    if (result.type != ResultType.done && context.mounted) {
      toast(context, 'Aucune application ne peut ouvrir ce fichier.');
    }
  } on DomainException catch (e) {
    if (context.mounted) toast(context, e.message, kind: ToastKind.error);
  } catch (_) {
    if (context.mounted) toast(context, 'Ouverture impossible sur cet appareil.');
  }
}

/// « Télécharger » : ouvre la feuille du système pour enregistrer le fichier.
Future<void> downloadCv(BuildContext context, CvFile cv) async {
  final box = context.findRenderObject() as RenderBox?;
  final origin = box == null ? null : box.localToGlobal(Offset.zero) & box.size;
  try {
    if (kIsWeb) return await _saveFromBrowser(context, cv);
    final path = await _localCopy(context, cv);
    await SharePlus.instance
        .share(ShareParams(files: [XFile(path)], sharePositionOrigin: origin));
  } on DomainException catch (e) {
    if (context.mounted) toast(context, e.message, kind: ToastKind.error);
  } catch (_) {
    if (context.mounted) {
      toast(context, 'Téléchargement indisponible sur cet appareil.', kind: ToastKind.error);
    }
  }
}

Future<void> shareText(BuildContext context, String text) async {
  // Requis sur iPad pour ancrer la fenêtre de partage.
  final box = context.findRenderObject() as RenderBox?;
  try {
    await SharePlus.instance.share(ShareParams(
        text: text,
        sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size));
  } catch (_) {
    if (context.mounted) toast(context, 'Partage indisponible sur cet appareil.');
  }
}

Future<void> openUri(BuildContext context, Uri uri) async {
  var ok = false;
  try {
    ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok && context.mounted) toast(context, 'Action indisponible sur cet appareil.');
}

Future<void> call(BuildContext context, String phone) =>
    openUri(context, Uri(scheme: 'tel', path: phone.replaceAll(' ', '')));
