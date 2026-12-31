import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/sim_kit.dart';
import 'ai_7_math.dart';

/// Interactive Flutter simulation for AI-7: Pose Estimation (PoseNet).
class Ai7Simulation extends StatefulWidget {
  const Ai7Simulation({super.key});

  @override
  State<Ai7Simulation> createState() => _Ai7SimulationState();
}

class _Ai7SimulationState extends State<Ai7Simulation> {
  Ai7PosePreset _preset = Ai7PosePreset.standing;
  List<Ai7Keypoint> _keypoints = buildPosePreset(Ai7PosePreset.standing);
  double _minConfidence = 0.5;
  int _selectedIdx = 8; // rightElbow default (matches website procedure)
  bool _showHeatmap = true;

  void _loadPreset(Ai7PosePreset preset) {
    setState(() {
      _preset = preset;
      _keypoints = buildPosePreset(preset);
    });
  }

  void _handleDrag(Offset localPos, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final mx = ((localPos.dx / size.width) * ai7InputSize)
        .clamp(8.0, ai7InputSize - 8.0);
    final my = ((localPos.dy / size.height) * ai7InputSize)
        .clamp(8.0, ai7InputSize - 8.0);

    // Find closest keypoint to select on drag start/update.
    var bestIdx = _selectedIdx;
    var bestDist = double.infinity;
    for (var i = 0; i < _keypoints.length; i++) {
      final dx = _keypoints[i].x - mx;
      final dy = _keypoints[i].y - my;
      final d = dx * dx + dy * dy;
      if (d < bestDist) {
        bestDist = d;
        bestIdx = i;
      }
    }

    setState(() {
      if (bestDist < 22 * 22) {
        _selectedIdx = bestIdx;
      }
      final updated = List<Ai7Keypoint>.from(_keypoints);
      updated[_selectedIdx] = updated[_selectedIdx].copyWith(x: mx, y: my);
      _keypoints = updated;
    });
  }

  @override
  Widget build(BuildContext context) {
    final visibleCount =
        _keypoints.where((k) => k.score >= _minConfidence).length;
    final poseScore = computePoseScore(_keypoints);
    final selected = _keypoints[_selectedIdx];
    final decoded = decodeOffsetFromPoint(selected);
    final heatmap = computeKeypointHeatmap(selected);

    final rightElbow = angleDegrees(
      (_keypoints[6].x, _keypoints[6].y),
      (_keypoints[8].x, _keypoints[8].y),
      (_keypoints[10].x, _keypoints[10].y),
    );
    final leftElbow = angleDegrees(
      (_keypoints[5].x, _keypoints[5].y),
      (_keypoints[7].x, _keypoints[7].y),
      (_keypoints[9].x, _keypoints[9].y),
    );
    final rightKnee = angleDegrees(
      (_keypoints[12].x, _keypoints[12].y),
      (_keypoints[14].x, _keypoints[14].y),
      (_keypoints[16].x, _keypoints[16].y),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'AI-7 · PoseNet Keypoints & Joint Angles',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: AppColors.maroon,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Switch poses or drag any joint to inspect COCO-17 keypoints, confidence filtering, 17×17 PoseNet heatmaps, and live 2D joint angles.',
                style: TextStyle(
                    fontSize: 12.5, height: 1.4, color: AppColors.muted),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final p in Ai7PosePreset.values)
                    ChoiceChip(
                      label: Text(p.label),
                      selected: _preset == p,
                      onSelected: (_) => _loadPreset(p),
                      selectedColor: AppColors.maroon,
                      backgroundColor: AppColors.cream,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: _preset == p ? Colors.white : AppColors.ink,
                      ),
                      side: BorderSide(
                        color: _preset == p ? AppColors.maroon : AppColors.line,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SimSlider(
                label: 'Minimum confidence',
                value: _minConfidence,
                min: 0.05,
                max: 0.95,
                divisions: 18,
                format: (v) => v.toStringAsFixed(2),
                onChanged: (v) => setState(() => _minConfidence = v),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<int>(
                initialValue: _selectedIdx,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Inspect keypoint & heatmap',
                  isDense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                ),
                items: [
                  for (var i = 0; i < ai7KeypointNames.length; i++)
                    DropdownMenuItem(
                      value: i,
                      child: Text(
                        '${ai7KeypointLabels[i]} (${_keypoints[i].score.toStringAsFixed(2)})',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _selectedIdx = v);
                },
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Checkbox(
                    value: _showHeatmap,
                    activeColor: AppColors.maroon,
                    visualDensity: VisualDensity.compact,
                    onChanged: (v) => setState(() => _showHeatmap = v ?? true),
                  ),
                  const Flexible(
                    child: Text(
                      'Overlay 17×17 PoseNet heatmap for selected joint',
                      style: TextStyle(fontSize: 12.5, color: AppColors.ink),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '257×257 MODEL CANVAS (DRAG ANY JOINT)',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: AppColors.maroon,
                ),
              ),
              const SizedBox(height: 8),
              AspectRatio(
                aspectRatio: 1.0,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final size =
                        Size(constraints.maxWidth, constraints.maxHeight);
                    return GestureDetector(
                      onPanUpdate: (d) => _handleDrag(d.localPosition, size),
                      onTapDown: (d) => _handleDrag(d.localPosition, size),
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.line),
                        ),
                        child: CustomPaint(
                          painter: _PoseCanvasPainter(
                            keypoints: _keypoints,
                            minConfidence: _minConfidence,
                            selectedIdx: _selectedIdx,
                            heatmap: _showHeatmap ? heatmap : null,
                          ),
                          size: size,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${ai7KeypointLabels[_selectedIdx]}: cell (${decoded.col}, ${decoded.row}) × $ai7Stride + (${decoded.dx.toStringAsFixed(1)}, ${decoded.dy.toStringAsFixed(1)}) → (${selected.x.toStringAsFixed(1)}, ${selected.y.toStringAsFixed(1)})',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontFamily: 'monospace',
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final colCount = constraints.maxWidth >= 500 ? 4 : 2;
            const gap = 8.0;
            final w = (constraints.maxWidth - gap * (colCount - 1)) / colCount;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                _StatTile(
                  width: w,
                  label: 'Keypoints Shown',
                  value: '$visibleCount / 17',
                  color: AppColors.maroon,
                ),
                _StatTile(
                  width: w,
                  label: 'Pose Score',
                  value: poseScore.toStringAsFixed(3),
                  color: AppColors.ink,
                ),
                _StatTile(
                  width: w,
                  label: 'Right Elbow ∠',
                  value: rightElbow != null
                      ? '${rightElbow.toStringAsFixed(1)}°'
                      : '—',
                  color: const Color(0xFF1D4E89),
                ),
                _StatTile(
                  width: w,
                  label: 'Right Knee ∠',
                  value: rightKnee != null
                      ? '${rightKnee.toStringAsFixed(1)}°'
                      : '—',
                  color: const Color(0xFF047857),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF7F2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFEADBD4)),
          ),
          child: Text(
            'Left Elbow ∠: ${leftElbow != null ? '${leftElbow.toStringAsFixed(1)}°' : '—'}  ·  Heat-map grid: ${heatMapSize(ai7InputSize, ai7Stride)}×${heatMapSize(ai7InputSize, ai7Stride)} (stride $ai7Stride)',
            style: const TextStyle(fontSize: 12, color: AppColors.ink),
          ),
        ),
      ],
    );
  }
}

class _PoseCanvasPainter extends CustomPainter {
  const _PoseCanvasPainter({
    required this.keypoints,
    required this.minConfidence,
    required this.selectedIdx,
    required this.heatmap,
  });

  final List<Ai7Keypoint> keypoints;
  final double minConfidence;
  final int selectedIdx;
  final List<List<double>>? heatmap;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / ai7InputSize;
    final sy = size.height / ai7InputSize;

    // Draw subtle 17×17 PoseNet grid + optional heatmap.
    final cellW = size.width / ai7GridSize;
    final cellH = size.height / ai7GridSize;
    if (heatmap != null) {
      for (var r = 0; r < ai7GridSize; r++) {
        for (var c = 0; c < ai7GridSize; c++) {
          final v = heatmap![r][c];
          if (v < 0.06) continue;
          canvas.drawRect(
            Rect.fromLTWH(c * cellW, r * cellH, cellW, cellH),
            Paint()
              ..color = Color.lerp(
                const Color(0xFF0EA5E9),
                const Color(0xFFF59E0B),
                v,
              )!
                  .withValues(alpha: (v * 0.58).clamp(0.0, 0.58)),
          );
        }
      }
    }

    final gridPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..strokeWidth = 0.8;
    for (var i = 1; i < ai7GridSize; i++) {
      canvas.drawLine(
          Offset(i * cellW, 0), Offset(i * cellW, size.height), gridPaint);
      canvas.drawLine(
          Offset(0, i * cellH), Offset(size.width, i * cellH), gridPaint);
    }

    // Draw skeleton edges where both endpoints meet minConfidence.
    final edgePaint = Paint()
      ..color = const Color(0xFF38BDF8)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    for (final (a, b) in ai7SkeletonEdges) {
      final ka = keypoints[a];
      final kb = keypoints[b];
      if (ka.score < minConfidence || kb.score < minConfidence) continue;
      canvas.drawLine(
        Offset(ka.x * sx, ka.y * sy),
        Offset(kb.x * sx, kb.y * sy),
        edgePaint,
      );
    }

    // Draw keypoints.
    for (var i = 0; i < keypoints.length; i++) {
      final k = keypoints[i];
      final pos = Offset(k.x * sx, k.y * sy);
      final visible = k.score >= minConfidence;
      final isSelected = i == selectedIdx;
      final radius = isSelected ? 7.5 : (visible ? 5.2 : 3.4);

      if (isSelected) {
        canvas.drawCircle(
          pos,
          radius + 4,
          Paint()
            ..color = const Color(0xFFFBBF24).withValues(alpha: 0.35),
        );
      }

      canvas.drawCircle(
        pos,
        radius,
        Paint()
          ..color = isSelected
              ? const Color(0xFFFBBF24)
              : visible
                  ? const Color(0xFF34D399)
                  : Colors.white.withValues(alpha: 0.28),
      );

      if (isSelected || visible) {
        canvas.drawCircle(
          pos,
          radius,
          Paint()
            ..color = const Color(0xFF0F172A)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4,
        );
      }
    }

    // Highlight selected joint angle arc if rightElbow (8) is selected.
    final sh = keypoints[6];
    final el = keypoints[8];
    final wr = keypoints[10];
    final ang = angleDegrees((sh.x, sh.y), (el.x, el.y), (wr.x, wr.y));
    if (ang != null && el.score >= minConfidence) {
      final tp = TextPainter(
        text: TextSpan(
          text: '${ang.toStringAsFixed(0)}°',
          style: const TextStyle(
            color: Color(0xFFFDE68A),
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(
          (el.x * sx - tp.width - 8).clamp(4.0, size.width - tp.width - 4),
          (el.y * sy - 14).clamp(4.0, size.height - 16),
        ),
      );
    }

    // Draw subtle bottom badge.
    final badge = TextPainter(
      text: TextSpan(
        text: 'COCO-17 · minConf ${minConfidence.toStringAsFixed(2)}',
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.72),
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    badge.paint(canvas, Offset(math.max(8, size.width - badge.width - 8), size.height - 18));
  }

  @override
  bool shouldRepaint(covariant _PoseCanvasPainter oldDelegate) => true;
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.width,
    required this.label,
    required this.value,
    required this.color,
  });

  final double width;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CardBox extends StatelessWidget {
  const _CardBox({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
      ),
      child: child,
    );
  }
}
