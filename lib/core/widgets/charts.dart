// Graphiques dessinés localement (aucune dépendance).

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';
import 'ui.dart';

const chartColors = [Brand.green, Brand.gold, Color(0xFF3D6FB6), Brand.red, Color(0xFF8B9BB4), Color(0xFF7C5CBF)];

class ChartCard extends StatelessWidget {
  const ChartCard(this.title, {super.key, required this.child, this.subtitle});
  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: CtCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(title, style: context.t.titleMedium),
            if (subtitle != null) Text(subtitle!, style: context.t.bodySmall),
            const SizedBox(height: 16),
            child,
          ]),
        ),
      );
}

/// Panneau sombre : un chiffre principal et quelques repères.
class HeroPanel extends StatelessWidget {
  const HeroPanel({super.key, required this.label, required this.value, required this.stats});
  final String label;
  final int value;
  final List<(String, int)> stats;

  @override
  Widget build(BuildContext context) {
    const soft = Color(0xB3FFFFFF);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(20),
      decoration:
          BoxDecoration(color: context.c.hero, borderRadius: BorderRadius.circular(26)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: context.t.titleSmall!.copyWith(color: soft)),
        Text('$value',
            style: context.t.displaySmall!.copyWith(color: Colors.white, fontSize: 44)),
        const SizedBox(height: 14),
        Wrap(spacing: 22, runSpacing: 12, children: [
          for (final (name, n) in stats)
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$n', style: context.t.titleLarge!.copyWith(color: Brand.gold)),
              Text(name, style: context.t.bodySmall!.copyWith(color: soft)),
            ]),
        ]),
      ]),
    );
  }
}

/// Liste compacte d'indicateurs, dans une seule carte.
class MetricList extends StatelessWidget {
  const MetricList(this.title, this.items, {super.key});
  final String title;
  final List<(String, int)> items;

  @override
  Widget build(BuildContext context) => ChartCard(
        title,
        child: Column(children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Row(children: [
                CircleAvatar(radius: 4, backgroundColor: chartColors[i % chartColors.length]),
                const SizedBox(width: 10),
                Expanded(child: Text(items[i].$1, style: context.t.bodyMedium)),
                Text('${items[i].$2}', style: context.t.titleMedium),
              ]),
            ),
          ],
        ]),
      );
}

/// Histogramme vertical d'une évolution.
class ColumnChart extends StatelessWidget {
  const ColumnChart(this.data, {super.key, this.color = Brand.green});
  final List<(String, int)> data;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final top = data.fold(1, (m, e) => math.max(m, e.$2));
    return Semantics(
      label: data.map((e) => '${e.$1} : ${e.$2}').join(', '),
      // Hauteur fixe : l'agrandissement du texte est limité pour éviter tout débordement.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: SizedBox(
        height: 164,
        child: ExcludeSemantics(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (label, n) in data)
              Expanded(
                child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                  Text('$n', style: context.t.labelSmall),
                  const SizedBox(height: 4),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: n / top),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOutCubic,
                    builder: (_, h, _) => Container(
                      height: 4 + h * 96,
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      decoration: BoxDecoration(
                          color: n == 0 ? context.c.soft : color,
                          borderRadius: BorderRadius.circular(7)),
                    ),
                  ),
                  const SizedBox(height: 6),
                  FittedBox(child: Text(label, style: context.t.labelSmall)),
                ]),
              ),
          ]),
        ),
      ),
      ),
    );
  }
}

/// Classement en barres horizontales.
class RankBars extends StatelessWidget {
  const RankBars(this.data, {super.key});
  final List<(String, int)> data;

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return Text('Aucune donnée pour le moment.', style: context.t.bodySmall);
    final top = data.fold(1, (m, e) => math.max(m, e.$2));
    return Column(children: [
      for (var i = 0; i < data.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(children: [
            Row(children: [
              Expanded(
                  child: Text(data[i].$1,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: context.t.labelMedium)),
              Text('${data[i].$2}', style: context.t.labelMedium),
            ]),
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                value: data[i].$2 / top,
                minHeight: 8,
                backgroundColor: context.c.soft,
                color: chartColors[i % chartColors.length],
              ),
            ),
          ]),
        ),
    ]);
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter(this.values, this.track);
  final List<int> values;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(9);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16;
    final total = values.fold(0, (a, b) => a + b);
    if (total == 0) {
      canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = track);
      return;
    }
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * math.pi * 2;
      if (sweep == 0) continue;
      canvas.drawArc(rect, start, math.max(sweep - .03, .01), false,
          paint..color = chartColors[i % chartColors.length]);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) => true;
}

/// Répartition en anneau avec légende.
class DonutChart extends StatelessWidget {
  const DonutChart(this.data, {super.key});
  final List<(String, int)> data;

  @override
  Widget build(BuildContext context) => Row(children: [
        SizedBox.square(
          dimension: 118,
          child: Stack(alignment: Alignment.center, children: [
            Positioned.fill(
                child: CustomPaint(
                    painter: _DonutPainter([for (final d in data) d.$2], context.c.soft))),
            Text('${data.fold(0, (a, b) => a + b.$2)}', style: context.t.headlineSmall),
          ]),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(children: [
            for (var i = 0; i < data.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  CircleAvatar(radius: 4, backgroundColor: chartColors[i % chartColors.length]),
                  const SizedBox(width: 8),
                  Expanded(child: Text(data[i].$1, style: context.t.bodySmall)),
                  Text('${data[i].$2}', style: context.t.labelMedium),
                ]),
              ),
          ]),
        ),
      ]);
}
