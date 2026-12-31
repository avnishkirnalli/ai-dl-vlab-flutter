import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../widgets/sim_kit.dart';
import 'ai_8_math.dart';

/// Interactive Flutter simulation for AI-8: Object Detection with YOLO.
class Ai8Simulation extends StatefulWidget {
  const Ai8Simulation({super.key});

  @override
  State<Ai8Simulation> createState() => _Ai8SimulationState();
}

class _Ai8SimulationState extends State<Ai8Simulation> {
  String _sceneId = 'street';
  Ai8StageView _stageView = Ai8StageView.nms;
  double _confThresh = 0.35;
  double _iouThresh = 0.50;
  bool _showGrid = true;

  Ai8Rect _boxA = const Ai8Rect(x: 1, y: 1, w: 4, h: 4);
  Ai8Rect _boxB = const Ai8Rect(x: 3, y: 3, w: 4, h: 4);
  String? _dragTarget;
  Offset _dragOffset = Offset.zero;

  Ai8Scene get _scene =>
      ai8Scenes.firstWhere((s) => s.id == _sceneId, orElse: () => ai8Scenes.first);

  void _onSandboxStart(Offset localPos, Size size) {
    final gx = (localPos.dx / size.width) * 10.0;
    final gy = (localPos.dy / size.height) * 10.0;
    final inB = gx >= _boxB.x &&
        gx <= _boxB.x + _boxB.w &&
        gy >= _boxB.y &&
        gy <= _boxB.y + _boxB.h;
    final inA = gx >= _boxA.x &&
        gx <= _boxA.x + _boxA.w &&
        gy >= _boxA.y &&
        gy <= _boxA.y + _boxA.h;
    if (inB) {
      _dragTarget = 'B';
      _dragOffset = Offset(gx - _boxB.x, gy - _boxB.y);
    } else if (inA) {
      _dragTarget = 'A';
      _dragOffset = Offset(gx - _boxA.x, gy - _boxA.y);
    } else {
      _dragTarget = null;
    }
  }

  void _onSandboxUpdate(Offset localPos, Size size) {
    if (_dragTarget == null) return;
    final gx = (localPos.dx / size.width) * 10.0;
    final gy = (localPos.dy / size.height) * 10.0;
    final nx = (((gx - _dragOffset.dx) * 2).round() / 2.0).clamp(0.0, 6.0);
    final ny = (((gy - _dragOffset.dy) * 2).round() / 2.0).clamp(0.0, 6.0);
    setState(() {
      if (_dragTarget == 'A') {
        _boxA = _boxA.copyWith(x: nx, y: ny);
      } else {
        _boxB = _boxB.copyWith(x: nx, y: ny);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final scene = _scene;
    final pipeline = runYoloPipeline(
      scene: scene,
      confThresh: _confThresh,
      iouThresh: _iouThresh,
    );
    final iouMetrics = computeIoU(_boxA, _boxB);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'AI-8 · Live Filtering & NMS Simulation',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: AppColors.maroon,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Step through the 3 YOLO stages (Raw Grid Boxes → Confidence Filter → NMS) and drag boxes in the IoU sandbox.',
                style: TextStyle(
                    fontSize: 12.5, height: 1.4, color: AppColors.muted),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in ai8Scenes)
                    _ChipBtn(
                      label: s.name,
                      selected: _sceneId == s.id,
                      onTap: () => setState(() => _sceneId = s.id),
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
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _ChipBtn(
                    label: '1. Raw (${pipeline.rawCount})',
                    selected: _stageView == Ai8StageView.raw,
                    onTap: () => setState(() => _stageView = Ai8StageView.raw),
                  ),
                  _ChipBtn(
                    label: '2. Conf (${pipeline.confCount})',
                    selected: _stageView == Ai8StageView.conf,
                    onTap: () => setState(() => _stageView = Ai8StageView.conf),
                  ),
                  _ChipBtn(
                    label: '3. NMS (${pipeline.kept.length})',
                    selected: _stageView == Ai8StageView.nms,
                    onTap: () => setState(() => _stageView = Ai8StageView.nms),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Checkbox(
                    value: _showGrid,
                    activeColor: AppColors.maroon,
                    visualDensity: VisualDensity.compact,
                    onChanged: (v) => setState(() => _showGrid = v ?? true),
                  ),
                  const Flexible(
                    child: Text(
                      'Show 7×7 YOLO Grid',
                      style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SimSlider(
                label: 'Confidence threshold',
                value: _confThresh,
                min: 0.05,
                max: 0.95,
                divisions: 18,
                format: (v) => v.toStringAsFixed(2),
                onChanged: (v) => setState(() => _confThresh = v),
              ),
              const SizedBox(height: 8),
              SimSlider(
                label: 'NMS IoU threshold',
                value: _iouThresh,
                min: 0.1,
                max: 0.9,
                divisions: 16,
                format: (v) => v.toStringAsFixed(2),
                onChanged: (v) => setState(() => _iouThresh = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _CardBox(
          child: AspectRatio(
            aspectRatio: 600 / 320,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: CustomPaint(
                painter: _YoloScenePainter(
                  scene: scene,
                  pipeline: pipeline,
                  stageView: _stageView,
                  showGrid: _showGrid,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        _CardBox(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowHeight: 36,
              dataRowMinHeight: 32,
              dataRowMaxHeight: 40,
              columnSpacing: 16,
              headingRowColor: WidgetStateProperty.all(AppColors.maroon),
              columns: const [
                DataColumn(
                    label: Text('Box',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12))),
                DataColumn(
                    label: Text('Class',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12))),
                DataColumn(
                    label: Text('Score',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12))),
                DataColumn(
                    label: Text('Decision',
                        style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 12))),
              ],
              rows: [
                for (final b in scene.boxes)
                  _buildDecisionRow(b, pipeline),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Flexible(
                    child: Text(
                      'INTERACTIVE IoU SANDBOX (DRAG A OR B)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: AppColors.maroon,
                      ),
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () => setState(() {
                      _boxA = const Ai8Rect(x: 1, y: 1, w: 4, h: 4);
                      _boxB = const Ai8Rect(x: 1, y: 1, w: 4, h: 4);
                    }),
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      side: const BorderSide(color: AppColors.line),
                      foregroundColor: AppColors.ink,
                    ),
                    child: const Text('Align (IoU=1)',
                        style: TextStyle(fontSize: 11)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Center(
                child: SizedBox(
                  width: 220,
                  height: 220,
                  child: GestureDetector(
                    onPanStart: (d) =>
                        _onSandboxStart(d.localPosition, const Size(220, 220)),
                    onPanUpdate: (d) =>
                        _onSandboxUpdate(d.localPosition, const Size(220, 220)),
                    onPanEnd: (_) => _dragTarget = null,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFD6D3D1)),
                      ),
                      child: CustomPaint(
                        painter: _IoUSandboxPainter(boxA: _boxA, boxB: _boxB),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final colCount = constraints.maxWidth >= 480 ? 4 : 2;
                  const gap = 8.0;
                  final w =
                      (constraints.maxWidth - gap * (colCount - 1)) / colCount;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      _StatTile(
                          width: w,
                          label: 'Intersection',
                          value: iouMetrics.inter.toStringAsFixed(1),
                          color: AppColors.ink),
                      _StatTile(
                          width: w,
                          label: 'Union',
                          value: iouMetrics.union.toStringAsFixed(1),
                          color: AppColors.ink),
                      _StatTile(
                          width: w,
                          label: 'IoU',
                          value: iouMetrics.iou.toStringAsFixed(3),
                          color: AppColors.maroon),
                      _StatTile(
                          width: w,
                          label: 'Match (≥0.5)',
                          value: iouMetrics.iou >= 0.5 ? 'Yes' : 'No',
                          color: iouMetrics.iou >= 0.5
                              ? const Color(0xFF047857)
                              : AppColors.muted),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  DataRow _buildDecisionRow(Ai8RawBox b, Ai8PipelineResult pipeline) {
    final kept = pipeline.keptIds.contains(b.id);
    final sup = pipeline.suppressedBy[b.id];
    final status = kept
        ? 'Kept (Final)'
        : b.score < _confThresh
            ? 'Dropped (< ${_confThresh.toStringAsFixed(2)})'
            : 'Suppressed by ${sup?.by} (${sup?.iou.toStringAsFixed(2)})';

    return DataRow(
      color: kept ? WidgetStateProperty.all(const Color(0xFFECFDF5)) : null,
      cells: [
        DataCell(Text(b.id,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12))),
        DataCell(Text(b.label, style: const TextStyle(fontSize: 12))),
        DataCell(Text(b.score.toStringAsFixed(2),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12))),
        DataCell(Text(
          status,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: kept ? const Color(0xFF047857) : const Color(0xFFBE123C),
          ),
        )),
      ],
    );
  }
}

class _YoloScenePainter extends CustomPainter {
  const _YoloScenePainter({
    required this.scene,
    required this.pipeline,
    required this.stageView,
    required this.showGrid,
  });

  final Ai8Scene scene;
  final Ai8PipelineResult pipeline;
  final Ai8StageView stageView;
  final bool showGrid;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 600.0;
    final sy = size.height / 320.0;
    canvas.save();
    canvas.scale(sx, sy);

    // Background sky & ground
    canvas.drawRect(const Rect.fromLTWH(0, 0, 600, 190), Paint()..color = scene.sky);
    canvas.drawRect(const Rect.fromLTWH(0, 190, 600, 130), Paint()..color = scene.ground);

    _drawSceneObjects(canvas, scene.id);

    if (showGrid) {
      final gridPaint = Paint()
        ..color = const Color(0xFF64748B).withValues(alpha: 0.28)
        ..strokeWidth = 1.0;
      for (var i = 1; i <= 6; i++) {
        final gx = (i * 600.0) / 7.0;
        final gy = (i * 320.0) / 7.0;
        canvas.drawLine(Offset(gx, 0), Offset(gx, 320), gridPaint);
        canvas.drawLine(Offset(0, gy), Offset(600, gy), gridPaint);
      }
    }

    for (final b in scene.boxes) {
      final visible = stageView == Ai8StageView.raw ||
          (stageView == Ai8StageView.conf && pipeline.afterConfIds.contains(b.id)) ||
          (stageView == Ai8StageView.nms && pipeline.keptIds.contains(b.id));
      if (!visible) continue;

      final isKept = pipeline.keptIds.contains(b.id);
      final rect = Rect.fromLTWH(b.x, b.y, b.w, b.h);
      if (isKept) {
        canvas.drawRect(rect, Paint()..color = b.color.withValues(alpha: 0.12));
      }
      canvas.drawRect(
        rect,
        Paint()
          ..color = b.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = (stageView == Ai8StageView.nms || isKept) ? 2.6 : 1.6,
      );

      final tag = '${b.id}: ${b.label} (${b.score.toStringAsFixed(2)})';
      final tp = TextPainter(
        text: TextSpan(
          text: tag,
          style: const TextStyle(
              color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w700),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final tagTop = (b.y - 18).clamp(0.0, 300.0);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(b.x, tagTop, tp.width + 10, 18),
          const Radius.circular(3),
        ),
        Paint()..color = b.color,
      );
      tp.paint(canvas, Offset(b.x + 5, tagTop + 3));
    }

    canvas.restore();
  }

  void _drawSceneObjects(Canvas canvas, String id) {
    if (id == 'street') {
      canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(85, 210, 155, 42), const Radius.circular(10)),
          Paint()..color = const Color(0xFF3B82F6));
      final roof = Path()
        ..moveTo(110, 210)
        ..lineTo(130, 182)
        ..lineTo(200, 182)
        ..lineTo(220, 210)
        ..close();
      canvas.drawPath(roof, Paint()..color = const Color(0xFF60A5FA));
      canvas.drawCircle(const Offset(122, 254), 14, Paint()..color = const Color(0xFF1E293B));
      canvas.drawCircle(const Offset(204, 254), 14, Paint()..color = const Color(0xFF1E293B));
      // Person
      canvas.drawCircle(const Offset(359, 162), 13, Paint()..color = const Color(0xFFFCD34D));
      canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(342, 177, 34, 58), const Radius.circular(8)),
          Paint()..color = const Color(0xFF16A34A));
      canvas.drawRect(const Rect.fromLTWH(344, 235, 12, 48), Paint()..color = const Color(0xFF1E293B));
      canvas.drawRect(const Rect.fromLTWH(362, 235, 12, 48), Paint()..color = const Color(0xFF1E293B));
      // Traffic light
      canvas.drawRect(const Rect.fromLTWH(486, 146, 10, 80), Paint()..color = const Color(0xFF475569));
      canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(476, 60, 30, 86), const Radius.circular(6)),
          Paint()..color = const Color(0xFF1E293B));
      canvas.drawCircle(const Offset(491, 78), 8, Paint()..color = const Color(0xFFEF4444));
      canvas.drawCircle(const Offset(491, 103), 8, Paint()..color = const Color(0xFFEAB308));
      canvas.drawCircle(const Offset(491, 128), 8, Paint()..color = const Color(0xFF22C55E));
      // Distant car
      canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(438, 212, 104, 32), const Radius.circular(8)),
          Paint()..color = const Color(0xFF93C5FD));
      canvas.drawCircle(const Offset(462, 246), 10, Paint()..color = const Color(0xFF334155));
      canvas.drawCircle(const Offset(518, 246), 10, Paint()..color = const Color(0xFF334155));
    } else if (id == 'desk') {
      canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(155, 118, 170, 108), const Radius.circular(6)),
          Paint()..color = const Color(0xFF334155));
      canvas.drawRect(const Rect.fromLTWH(165, 128, 150, 88), Paint()..color = const Color(0xFFE2E8F0));
      final base = Path()
        ..moveTo(145, 226)
        ..lineTo(335, 226)
        ..lineTo(350, 248)
        ..lineTo(130, 248)
        ..close();
      canvas.drawPath(base, Paint()..color = const Color(0xFF64748B));
      canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(172, 252, 150, 34), const Radius.circular(4)),
          Paint()..color = const Color(0xFF475569));
      canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(415, 185, 44, 62), const Radius.circular(6)),
          Paint()..color = const Color(0xFF0EA5E9));
      canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(72, 200, 40, 66), const Radius.circular(6)),
          Paint()..color = const Color(0xFF1E293B));
      canvas.drawRect(const Rect.fromLTWH(76, 208, 32, 48), Paint()..color = const Color(0xFFDDD6FE));
    } else {
      canvas.drawOval(const Rect.fromLTWH(137, 196, 96, 52), Paint()..color = const Color(0xFFD97706));
      canvas.drawCircle(const Offset(225, 192), 18, Paint()..color = const Color(0xFFD97706));
      canvas.drawRect(const Rect.fromLTWH(148, 238, 12, 28), Paint()..color = const Color(0xFFB45309));
      canvas.drawRect(const Rect.fromLTWH(205, 238, 12, 28), Paint()..color = const Color(0xFFB45309));
      canvas.drawCircle(const Offset(342, 116), 16, Paint()..color = const Color(0xFFFDE68A));
      canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(318, 136, 48, 78), const Radius.circular(10)),
          Paint()..color = const Color(0xFF15803D));
      canvas.drawRect(const Rect.fromLTWH(322, 214, 16, 62), Paint()..color = const Color(0xFF1E293B));
      canvas.drawRect(const Rect.fromLTWH(346, 214, 16, 62), Paint()..color = const Color(0xFF1E293B));
      canvas.drawCircle(
          const Offset(438, 242),
          24,
          Paint()
            ..color = const Color(0xFF1D4ED8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5);
      canvas.drawCircle(
          const Offset(524, 242),
          24,
          Paint()
            ..color = const Color(0xFF1D4ED8)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 5);
      final frame = Path()
        ..moveTo(438, 242)
        ..lineTo(478, 202)
        ..lineTo(510, 202)
        ..lineTo(524, 242)
        ..moveTo(478, 202)
        ..lineTo(478, 242)
        ..lineTo(438, 242);
      canvas.drawPath(
        frame,
        Paint()
          ..color = const Color(0xFF2563EB)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _YoloScenePainter oldDelegate) =>
      oldDelegate.scene.id != scene.id ||
      oldDelegate.stageView != stageView ||
      oldDelegate.showGrid != showGrid ||
      oldDelegate.pipeline.confCount != pipeline.confCount ||
      oldDelegate.pipeline.kept.length != pipeline.kept.length;
}

class _IoUSandboxPainter extends CustomPainter {
  const _IoUSandboxPainter({required this.boxA, required this.boxB});
  final Ai8Rect boxA;
  final Ai8Rect boxB;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 10.0;
    final gridPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1;
    for (var i = 1; i < 10; i++) {
      final p = i * unit;
      canvas.drawLine(Offset(p, 0), Offset(p, size.height), gridPaint);
      canvas.drawLine(Offset(0, p), Offset(size.width, p), gridPaint);
    }

    final ra = Rect.fromLTWH(boxA.x * unit, boxA.y * unit, boxA.w * unit, boxA.h * unit);
    canvas.drawRect(ra, Paint()..color = const Color(0xFF3B82F6).withValues(alpha: 0.35));
    canvas.drawRect(
      ra,
      Paint()
        ..color = const Color(0xFF1D4ED8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final rb = Rect.fromLTWH(boxB.x * unit, boxB.y * unit, boxB.w * unit, boxB.h * unit);
    canvas.drawRect(rb, Paint()..color = AppColors.maroon.withValues(alpha: 0.35));
    canvas.drawRect(
      rb,
      Paint()
        ..color = AppColors.maroon
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    _drawTag(canvas, 'A', Offset(ra.left + 5, ra.top + 3), const Color(0xFF1E3A8A));
    _drawTag(canvas, 'B', Offset(rb.left + 5, rb.top + 3), AppColors.maroon);
  }

  void _drawTag(Canvas canvas, String text, Offset offset, Color color) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w800),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _IoUSandboxPainter oldDelegate) =>
      oldDelegate.boxA.x != boxA.x ||
      oldDelegate.boxA.y != boxA.y ||
      oldDelegate.boxB.x != boxB.x ||
      oldDelegate.boxB.y != boxB.y;
}

class _ChipBtn extends StatelessWidget {
  const _ChipBtn({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.maroon,
      backgroundColor: AppColors.cream,
      labelStyle: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        color: selected ? Colors.white : AppColors.ink,
      ),
      side: BorderSide(color: selected ? AppColors.maroon : AppColors.line),
      visualDensity: VisualDensity.compact,
    );
  }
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
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(10),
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
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 15,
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
