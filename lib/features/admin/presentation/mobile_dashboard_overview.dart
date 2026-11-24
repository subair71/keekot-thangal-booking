import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/theme/app_theme.dart';
import '../../../core/localization/app_language.dart';

class MobileDashboardHeading extends StatelessWidget {
  const MobileDashboardHeading({super.key});

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _CornerLattice(Color(0x508F6A24)),
    child: Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 18),
      child: Semantics(
        header: true,
        child: AppText(
          'Dashboard',
          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
            fontSize: 34,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  );
}

class MobileDashboardOverview extends StatelessWidget {
  const MobileDashboardOverview({
    super.key,
    required this.labels,
    required this.values,
    required this.onRefresh,
  });

  final Map<String, String> labels;
  final Map<String, int> values;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final metrics = labels.entries.toList();
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.forest, AppColors.emerald],
        ),
      ),
      child: CustomPaint(
        painter: const _CornerLattice(Color(0x32B7BD85)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(15, 8, 15, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: AppText(
                        'Overview',
                        style: theme.titleLarge?.copyWith(
                          fontSize: 21,
                          fontWeight: FontWeight.w700,
                          color: HomeColors.gold,
                        ),
                      ),
                    ),
                  ),
                  IconButton.outlined(
                    tooltip: tr(context, 'Refresh overview'),
                    onPressed: onRefresh,
                    style: IconButton.styleFrom(
                      foregroundColor: HomeColors.ivory,
                      side: const BorderSide(color: Color(0x809DAF9D)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 22),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LayoutBuilder(
                builder: (context, constraints) {
                  final minWidth = MediaQuery.textScalerOf(
                    context,
                  ).scale(AppLanguage.of(context) == 'ml' ? 118 : 91);
                  final columns = (constraints.maxWidth / minWidth)
                      .floor()
                      .clamp(1, 3);
                  const rule = BorderSide(color: Color(0x426F9E87));
                  return Table(
                    defaultVerticalAlignment: TableCellVerticalAlignment.top,
                    border: const TableBorder(
                      horizontalInside: rule,
                      verticalInside: rule,
                    ),
                    children: [
                      for (
                        var start = 0;
                        start < metrics.length;
                        start += columns
                      )
                        TableRow(
                          children: [
                            for (var col = 0; col < columns; col++)
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  col == 0 ? 2 : 7,
                                  4,
                                  col == columns - 1 ? 0 : 4,
                                  8,
                                ),
                                child: MergeSemantics(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      AppText(
                                        '${values[metrics[start + col].key] ?? 0}',
                                        style: theme.displayLarge?.copyWith(
                                          fontSize: 32,
                                          height: 1.12,
                                          fontWeight: FontWeight.w600,
                                          color: HomeColors.ivory,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      AppText(
                                        metrics[start + col].value,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          height: 1.35,
                                          fontWeight: FontWeight.w500,
                                          color: HomeColors.ivory,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A cropped eight-point rosette repeated in the corner of the dashboard.
class _CornerLattice extends CustomPainter {
  const _CornerLattice(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = .65;
    const pitch = 26.0;
    for (var row = 0; row < 4; row++) {
      for (var col = 0; col < 4 - row; col++) {
        final center = Offset(
          size.width - col * pitch - (row.isOdd ? pitch / 2 : 0),
          row * pitch * .7,
        );
        final path = Path();
        for (var vertex = 0; vertex < 16; vertex++) {
          final angle = vertex * math.pi / 8;
          final radius = vertex.isEven ? 14.0 : 9.5;
          final x = center.dx + math.cos(angle) * radius;
          final y = center.dy + math.sin(angle) * radius;
          if (vertex == 0) {
            path.moveTo(x, y);
          } else {
            path.lineTo(x, y);
          }
        }
        canvas.drawPath(path..close(), paint);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CornerLattice oldDelegate) => oldDelegate.color != color;
}
