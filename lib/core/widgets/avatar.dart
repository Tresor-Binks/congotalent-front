import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../data/models/models.dart';
import '../theme/theme.dart';
import 'stored_image.dart';

int _hash(String s) => s.codeUnits.fold(7, (h, c) => (h * 31 + c) & 0x3fffffff);

/// Photo importée, sinon portrait illustré dessiné à partir de l'identifiant.
class Avatar extends StatelessWidget {
  const Avatar(this.user, {super.key, this.size = 44});
  final AppUser? user;
  final double size;

  @override
  Widget build(BuildContext context) {
    final photo = user?.photo;
    return Semantics(
      label: user == null ? 'Visiteur' : 'Photo de ${user!.fullName}',
      image: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * .36),
        child: SizedBox.square(
          dimension: size,
          child: photo != null
              ? StoredImage(photo, fallback: _drawing())
              : _drawing(),
        ),
      ),
    );
  }

  Widget _drawing() =>
      CustomPaint(painter: _Portrait(_hash(user?.id ?? '?'), user?.gender));
}

class _Portrait extends CustomPainter {
  _Portrait(this.seed, this.gender);
  final int seed;

  /// Inconnu (visiteur, entreprise, ancien compte) : silhouette neutre.
  final Gender? gender;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Random(seed);
    T pick<T>(List<T> l) => l[r.nextInt(l.length)];
    canvas.scale(size.width / 100);
    final paint = Paint();
    Paint fill(int c) => paint..color = Color(c);

    if (gender == null) {
      canvas.drawRect(const Rect.fromLTWH(0, 0, 100, 100), fill(0xFFE3E8EF));
      canvas.drawCircle(const Offset(50, 40), 19, fill(0xFF8794A8));
      canvas.drawRRect(
          RRect.fromLTRBR(19, 66, 81, 120, const Radius.circular(30)), fill(0xFF8794A8));
      return;
    }
    final man = gender == Gender.male;

    canvas.drawRect(const Rect.fromLTWH(0, 0, 100, 100),
        fill(pick([0xFFDCEBFF, 0xFFDFF3E6, 0xFFFFF0C7, 0xFFFFE0DC, 0xFFE9E3FA, 0xFFD8F0F2])));
    final skin = pick([0xFF8D5A3B, 0xFF6F4329, 0xFFA66E4A, 0xFF5C3721, 0xFFBA8060]);
    final hair = pick([0xFF1B1412, 0xFF2A1D18, 0xFF121212]);
    final shirt = pick([0xFF102B50, 0xFF159447, 0xFFF2B91B, 0xFF2B64A8, 0xFFB8443F, 0xFF475569]);
    // Femme : 0 carré court, 1 chignon, 3 afro, 4 cheveux longs.
    // Homme : 0 cheveux courts, 2 crâne rasé, 3 petit afro.
    final style = pick(man ? const [0, 2, 3] : const [1, 3, 4]);

    if (style == 3) canvas.drawCircle(Offset(50, man ? 36 : 37), man ? 22 : 27, fill(hair));
    if (style == 4) {
      canvas.drawRRect(RRect.fromLTRBR(27, 18, 73, 76, const Radius.circular(22)), fill(hair));
    }
    // Buste et cou.
    canvas.drawRRect(RRect.fromLTRBR(19, 73, 81, 120, const Radius.circular(28)), fill(shirt));
    canvas.drawRRect(RRect.fromLTRBR(42, 58, 58, 80, const Radius.circular(8)), fill(skin));
    canvas.drawCircle(const Offset(31, 47), 4.5, fill(skin));
    canvas.drawCircle(const Offset(69, 47), 4.5, fill(skin));
    canvas.drawOval(const Rect.fromLTRB(31, 21, 69, 68), fill(skin));
    // Coiffure.
    final top = Path()
      ..moveTo(31, 42)
      ..cubicTo(29, 14, 71, 14, 69, 42)
      ..cubicTo(62, 30, 40, 30, 31, 42);
    if (style != 2) canvas.drawPath(top, fill(hair));
    if (style == 1) canvas.drawCircle(const Offset(50, 15), 10, fill(hair)); // chignon
    // Barbe : signe distinctif des portraits masculins.
    if (man) {
      final beard = Path()
        ..moveTo(32, 50)
        ..cubicTo(34, 74, 66, 74, 68, 50)
        ..cubicTo(62, 66, 58, 51, 50, 52)
        ..cubicTo(42, 51, 38, 66, 32, 50);
      canvas.drawPath(beard, fill(hair));
    } else {
      // Boucles d'oreilles.
      canvas.drawCircle(const Offset(31, 54), 2.6, fill(0xFFF2B91B));
      canvas.drawCircle(const Offset(69, 54), 2.6, fill(0xFFF2B91B));
    }
    // Visage.
    canvas.drawCircle(const Offset(43, 45), 2, fill(0xFF140E0C));
    canvas.drawCircle(const Offset(57, 45), 2, fill(0xFF140E0C));
    final smile = Path()
      ..moveTo(43, 56)
      ..quadraticBezierTo(50, 61, 57, 56);
    canvas.drawPath(
        smile,
        Paint()
          ..color = const Color(0xFF2B140E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round);
    if (r.nextInt(4) == 0) {
      final glasses = Paint()
        ..color = const Color(0xFF102B50)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6;
      canvas.drawCircle(const Offset(43, 45), 6.5, glasses);
      canvas.drawCircle(const Offset(57, 45), 6.5, glasses);
      canvas.drawLine(const Offset(49.5, 45), const Offset(50.5, 45), glasses);
    }
  }

  @override
  bool shouldRepaint(_Portrait old) => old.seed != seed || old.gender != gender;
}

/// Logo d'entreprise importé, ou monogramme.
class CompanyMark extends StatelessWidget {
  const CompanyMark(this.company, {super.key, this.size = 44});
  final Company company;
  final double size;

  @override
  Widget build(BuildContext context) {
    final seed = _hash(company.id + company.name);
    final initials = company.name
        .split(RegExp(r'[\s-]+'))
        .where((w) => w.length > 2)
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join();
    final base = const [
      Color(0xFF102B50), Color(0xFF0F6E56), Color(0xFF8A4B10),
      Color(0xFF3B3F8F), Color(0xFF7A2234), Color(0xFF155E75),
    ][seed % 6];
    return Semantics(
      label: 'Logo de ${company.name}',
      image: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * .28),
        child: SizedBox.square(
          dimension: size,
          child: company.logo != null
              ? ColoredBox(
                  color: Colors.white,
                  child: StoredImage(company.logo!, fit: BoxFit.contain))
              : ColoredBox(
                  color: base,
                  child: Stack(children: [
                    Positioned(
                      right: -size * .22,
                      top: -size * .22,
                      child: Container(
                        width: size * .62,
                        height: size * .62,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: (seed.isEven ? Brand.gold : Brand.green).withValues(alpha: .9),
                        ),
                      ),
                    ),
                    Center(
                      child: Text(initials.isEmpty ? '?' : initials,
                          textScaler: TextScaler.noScaling,
                          style: TextStyle(
                              fontFamily: 'Manrope',
                              fontWeight: FontWeight.w800,
                              fontSize: size * .34,
                              color: Colors.white)),
                    ),
                  ]),
                ),
        ),
      ),
    );
  }
}
