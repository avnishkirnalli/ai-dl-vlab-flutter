import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'ma_4_math.dart';

/// Interactive Eigenvalues & Eigenvectors simulation for MA-4.
class Ma4Simulation extends StatefulWidget {
  const Ma4Simulation({super.key});

  @override
  State<Ma4Simulation> createState() => _Ma4SimulationState();
}

class _Ma4SimulationState extends State<Ma4Simulation> {
  String _presetId = ma4Presets.first.id;
  Matrix2 _matrix = ma4Presets.first.matrix;

  late final TextEditingController _aCtrl;
  late final TextEditingController _bCtrl;
  late final TextEditingController _cCtrl;
  late final TextEditingController _dCtrl;

  double _angle = -45;
  double _length = 2.5;
  bool _symmetricMode = true;
  bool _showEigen = true;

  @override
  void initState() {
    super.initState();
    final m = ma4Presets.first.matrix;
    _aCtrl = TextEditingController(text: formatEigenNum(m.a));
    _bCtrl = TextEditingController(text: formatEigenNum(m.b));
    _cCtrl = TextEditingController(text: formatEigenNum(m.c));
    _dCtrl = TextEditingController(text: formatEigenNum(m.d));
  }

  @override
  void dispose() {
    _aCtrl.dispose();
    _bCtrl.dispose();
    _cCtrl.dispose();
    _dCtrl.dispose();
    super.dispose();
  }

  void _setEntry(String key, String raw) {
    setState(() {
      _presetId = 'custom';
      if (_symmetricMode && (key == 'b' || key == 'c')) {
        if (key == 'b') _cCtrl.text = raw;
        if (key == 'c') _bCtrl.text = raw;
      }
      final n = double.tryParse(raw.trim());
      if (n == null || !n.isFinite || n < -5 || n > 5) return;
      _matrix = switch (key) {
        'a' => _matrix.copyWith(a: n),
        'b' => _matrix.copyWith(b: n, c: _symmetricMode ? n : null),
        'c' => _matrix.copyWith(c: n, b: _symmetricMode ? n : null),
        'd' => _matrix.copyWith(d: n),
        _ => _matrix,
      };
    });
  }

  void _choosePreset(String id) {
    final p = ma4Presets.firstWhere(
      (q) => q.id == id,
      orElse: () => ma4Presets.first,
    );
    setState(() {
      _presetId = p.id;
      _matrix = p.matrix;
      _symmetricMode = (p.matrix.b - p.matrix.c).abs() < 1e-10;
      _aCtrl.text = formatEigenNum(p.matrix.a);
      _bCtrl.text = formatEigenNum(p.matrix.b);
      _cCtrl.text = formatEigenNum(p.matrix.c);
      _dCtrl.text = formatEigenNum(p.matrix.d);
      _angle = -45;
      _length = 2.5;
    });
  }

  bool _validText(TextEditingController c) {
    final n = double.tryParse(c.text.trim());
    return n != null && n.isFinite && n >= -5 && n <= 5;
  }

  @override
  Widget build(BuildContext context) {
    final analysis = analyseMatrix(_matrix);
    final rad = _angle * math.pi / 180.0;
    final v = EigenVec2(_length * math.cos(rad), _length * math.sin(rad));
    final check = testEigenvector(_matrix, v);
    final av = multiplyVector(_matrix, v);
    final eigenPairs = analysis.pairs.where((p) => p.vector != null).toList();
    final validInputs = _validText(_aCtrl) &&
        _validText(_bCtrl) &&
        _validText(_cCtrl) &&
        _validText(_dCtrl);
    final preset = ma4Presets.where((p) => p.id == _presetId).firstOrNull;

    final span = math.max(
      5.0,
      ([v.x.abs(), v.y.abs(), av.x.abs(), av.y.abs()].reduce(math.max) * 1.15)
          .ceilToDouble(),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Interactive Coordinate Plane
        SimPanel(
          aspectRatio: 1.25,
          caption: _symmetricMode ? 'Eigen-Plane (SYMMETRIC)' : 'Eigen-Plane',
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, constraints.maxHeight);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) {
                  const ml = 38.0, mr = 16.0, mt = 24.0, mb = 26.0;
                  final pw = size.width - ml - mr;
                  final ph = size.height - mt - mb;
                  if (pw <= 0 || ph <= 0) return;
                  final x =
                      ((details.localPosition.dx - ml) / pw) * 2 * span - span;
                  final y =
                      span - ((details.localPosition.dy - mt) / ph) * 2 * span;
                  if (x.abs() + y.abs() > 0.01) {
                    final deg = (math.atan2(y, x) * 180.0 / math.pi)
                        .roundToDouble()
                        .clamp(-180.0, 180.0);
                    setState(() => _angle = deg);
                  }
                },
                child: CustomPaint(
                  size: size,
                  painter: _EigenPlanePainter(
                    v: v,
                    av: av,
                    eigenPairs: eigenPairs,
                    matched: check.isEigenvector,
                    showEigen: _showEigen,
                    span: span,
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),

        // Legend
        const Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            _Ma4Legend(color: Color(0xFF38BDF8), label: 'Test vector v'),
            _Ma4Legend(color: Color(0xFFFB923C), label: 'Image Av'),
            _Ma4Legend(
              color: Color(0xFFC084FC),
              label: 'Eigenvector directions',
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Tap anywhere on the plane to point test vector v in that direction.',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.muted,
              ),
        ),
        const SizedBox(height: 12),

        // Controls
        _Ma4Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Start from an example',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _presetId,
                isExpanded: true,
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                ),
                items: [
                  ...ma4Presets.map(
                    (p) => DropdownMenuItem<String>(
                      value: p.id,
                      child: Text(p.label, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                  if (_presetId == 'custom')
                    const DropdownMenuItem<String>(
                      value: 'custom',
                      child: Text('Custom matrix'),
                    ),
                ],
                onChanged: (id) {
                  if (id != null && id != 'custom') _choosePreset(id);
                },
              ),
              if (preset != null) ...[
                const SizedBox(height: 8),
                HintBanner(preset.note, icon: Icons.lightbulb_outline),
              ],
              const SizedBox(height: 12),

              // 2x2 Matrix Entries
              Row(
                children: [
                  Text(
                    'A = [',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(child: _entryField(_aCtrl, 'a', 'a')),
                            const SizedBox(width: 8),
                            Expanded(child: _entryField(_bCtrl, 'b', 'b')),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(child: _entryField(_cCtrl, 'c', 'c')),
                            const SizedBox(width: 8),
                            Expanded(child: _entryField(_dCtrl, 'd', 'd')),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    ']',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ],
              ),
              if (!validInputs) ...[
                const SizedBox(height: 8),
                const HintBanner(
                  'Enter numbers in [-5, 5] for every entry of A.',
                  icon: Icons.warning_amber_rounded,
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  FilterChip(
                    label: const Text('Symmetric (b = c)'),
                    selected: _symmetricMode,
                    onSelected: (on) => setState(() {
                      _symmetricMode = on;
                      _presetId = 'custom';
                      if (on) {
                        _cCtrl.text = _bCtrl.text;
                        _matrix = _matrix.copyWith(c: _matrix.b);
                      }
                    }),
                  ),
                  FilterChip(
                    label: const Text('Show eigenvectors'),
                    selected: _showEigen,
                    onSelected: (on) => setState(() => _showEigen = on),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SimSlider(
                label: 'Angle',
                value: _angle,
                min: -180,
                max: 180,
                divisions: 360,
                format: (x) => '${x.round()}°',
                onChanged: (x) => setState(() => _angle = x),
              ),
              SimSlider(
                label: 'Length',
                value: _length,
                min: 0.5,
                max: 4.0,
                divisions: 35,
                format: (x) => x.toStringAsFixed(1),
                onChanged: (x) => setState(() => _length = x),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SimButton(
                    icon: Icons.rotate_right_rounded,
                    label: 'Rotate +15°',
                    onTap: () => setState(() {
                      _angle = ((_angle + 15 + 180) % 360) - 180;
                    }),
                  ),
                  SimButton(
                    icon: Icons.restart_alt_rounded,
                    label: 'Reset',
                    onTap: () => _choosePreset('symmetric'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Metrics
        MetricRow([
          Metric(
            'v',
            '(${formatEigenNum(v.x, 2)}, ${formatEigenNum(v.y, 2)})',
          ),
          Metric(
            'Av',
            '(${formatEigenNum(av.x, 2)}, ${formatEigenNum(av.y, 2)})',
          ),
          Metric('det(A)', formatEigenNum(analysis.determinant, 2)),
          Metric('tr(A)', formatEigenNum(analysis.trace, 2)),
        ]),
        const SizedBox(height: 10),

        // Alignment & Eigenvalue Analysis Card
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: check.isEigenvector
                ? const Color(0xFFECFDF5)
                : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: check.isEigenvector
                  ? AppColors.right
                  : AppColors.line,
              width: check.isEigenvector ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                check.isEigenvector && check.scalar != null
                    ? 'Eigenvector direction found!'
                    : 'Not an eigenvector direction yet',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: check.isEigenvector
                          ? AppColors.right
                          : AppColors.ink,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                check.isEigenvector && check.scalar != null
                    ? 'Av ~ ${formatEigenNum(check.scalar!)} * v  '
                        '(${check.scalar!.abs() < 1e-8 ? 'mapped to zero' : (check.scalar! < 0 ? 'direction reversed' : 'direction preserved')})'
                    : 'v and Av are not parallel yet. Rotate v (or tap an eigenvector line) until they line up.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.ink,
                      height: 1.4,
                    ),
              ),
              const SizedBox(height: 10),
              Text(
                'Real Eigenvalues',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 6),
              if (analysis.real && analysis.pairs.isNotEmpty)
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (var i = 0; i < analysis.pairs.length; i++)
                      Chip(
                        label: Text(
                          'lambda_${i + 1} = ${formatEigenNum(analysis.pairs[i].value, 4)}',
                        ),
                        backgroundColor: AppColors.blush,
                        side: const BorderSide(color: AppColors.line),
                      ),
                  ],
                )
              else
                Text(
                  'No real eigenvalues for this matrix, so no real eigenvector line exists.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
                ),
              const SizedBox(height: 8),
              Text(
                'Discriminant tr^2 - 4*det = ${formatEigenNum(analysis.discriminant, 4)} · ${determinantLabel(analysis.determinant)}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                    ),
              ),
              if (analysis.scalarMatrix) ...[
                const SizedBox(height: 8),
                const HintBanner(
                  'Scalar multiple of I: every non-zero vector is an eigenvector with the same eigenvalue.',
                  icon: Icons.auto_awesome_rounded,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _entryField(
    TextEditingController ctrl,
    String label,
    String keyName,
  ) {
    return TextField(
      controller: ctrl,
      textAlign: TextAlign.center,
      keyboardType: const TextInputType.numberWithOptions(
        signed: true,
        decimal: true,
      ),
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.line),
        ),
      ),
      onChanged: (raw) => _setEntry(keyName, raw),
    );
  }
}

class _Ma4Card extends StatelessWidget {
  final Widget child;
  const _Ma4Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: child,
    );
  }
}

class _Ma4Legend extends StatelessWidget {
  final Color color;
  final String label;

  const _Ma4Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
      ],
    );
  }
}

class _EigenPlanePainter extends CustomPainter {
  final EigenVec2 v;
  final EigenVec2 av;
  final List<Eigenpair> eigenPairs;
  final bool matched;
  final bool showEigen;
  final double span;

  _EigenPlanePainter({
    required this.v,
    required this.av,
    required this.eigenPairs,
    required this.matched,
    required this.showEigen,
    required this.span,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const ml = 38.0, mr = 16.0, mt = 24.0, mb = 26.0;
    final pw = math.max(10.0, size.width - ml - mr);
    final ph = math.max(10.0, size.height - mt - mb);
    final tickStep = math.max(1, (span / 5.0).ceil());
    final tickRadius = (span / tickStep).floor();

    double sx(double x) => ml + ((x + span) / (2 * span)) * pw;
    double sy(double y) => mt + ((span - y) / (2 * span)) * ph;

    // Grid & axes
    for (var i = -tickRadius; i <= tickRadius; i++) {
      final t = (i * tickStep).toDouble();
      final isAxis = i == 0;
      final p = Paint()
        ..color = isAxis ? const Color(0x8894A3B8) : const Color(0x2294A3B8)
        ..strokeWidth = isAxis ? 1.1 : 0.7;
      canvas.drawLine(Offset(sx(t), mt), Offset(sx(t), size.height - mb), p);
      canvas.drawLine(Offset(ml, sy(t)), Offset(size.width - mr, sy(t)), p);
      if (!isAxis) {
        paintLabel(
          canvas,
          '${t.toInt()}',
          Offset(sx(t) - 6, size.height - mb + 4),
          color: Colors.white54,
          size: 10,
        );
        paintLabel(
          canvas,
          '${t.toInt()}',
          Offset(4, sy(t) - 6),
          color: Colors.white54,
          size: 10,
        );
      }
    }

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(ml, mt, pw, ph));

    // Eigenvector span lines
    if (showEigen) {
      for (final p in eigenPairs) {
        if (p.vector == null) continue;
        final u = normaliseVec(p.vector!);
        final reach = span * 1.45;
        canvas.drawLine(
          Offset(sx(-u.x * reach), sy(-u.y * reach)),
          Offset(sx(u.x * reach), sy(u.y * reach)),
          Paint()
            ..color = const Color(0x99C084FC)
            ..strokeWidth = 1.6,
        );
        paintLabel(
          canvas,
          'l=${formatEigenNum(p.value, 2)}',
          Offset(
            (sx(u.x * 3.0) + 4).clamp(ml, size.width - mr - 48),
            (sy(u.y * 3.0) - 12).clamp(mt, size.height - mb - 16),
          ),
          color: const Color(0xFFC084FC),
          size: 10.5,
          weight: FontWeight.w700,
        );
      }
    }

    final origin = Offset(sx(0), sy(0));
    final vColor = matched ? const Color(0xFF22C55E) : const Color(0xFF38BDF8);
    final vPx = Offset(sx(v.x), sy(v.y));
    final avPx = Offset(sx(av.x), sy(av.y));

    _drawArrow(canvas, origin, vPx, vColor, 2.6);
    _drawArrow(canvas, origin, avPx, const Color(0xFFFB923C), 2.8);

    if (matched) {
      canvas.drawCircle(
        vPx,
        8,
        Paint()
          ..color = const Color(0xFF22C55E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    paintLabel(
      canvas,
      'v',
      Offset(
        (vPx.dx + 6).clamp(ml, size.width - mr - 20),
        (vPx.dy - 14).clamp(mt, size.height - mb - 16),
      ),
      color: vColor,
      size: 12,
      weight: FontWeight.w700,
    );
    paintLabel(
      canvas,
      'Av',
      Offset(
        (avPx.dx + 6).clamp(ml, size.width - mr - 24),
        (avPx.dy - 14).clamp(mt, size.height - mb - 16),
      ),
      color: const Color(0xFFFB923C),
      size: 12,
      weight: FontWeight.w700,
    );

    canvas.restore();
  }

  void _drawArrow(
    Canvas canvas,
    Offset start,
    Offset end,
    Color color,
    double width,
  ) {
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final len = math.sqrt(dx * dx + dy * dy);
    if (!len.isFinite || len < 2) return;
    final ux = dx / len;
    final uy = dy / len;
    final head = math.min(11.0, math.max(6.0, len * 0.14));
    final bx = end.dx - ux * head;
    final by = end.dy - uy * head;

    canvas.drawLine(
      start,
      end,
      Paint()
        ..color = color
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
    final tri = Path()
      ..moveTo(end.dx, end.dy)
      ..lineTo(bx - uy * head * 0.48, by + ux * head * 0.48)
      ..lineTo(bx + uy * head * 0.48, by - ux * head * 0.48)
      ..close();
    canvas.drawPath(tri, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _EigenPlanePainter oldDelegate) =>
      v.x != oldDelegate.v.x ||
      v.y != oldDelegate.v.y ||
      av.x != oldDelegate.av.x ||
      av.y != oldDelegate.av.y ||
      matched != oldDelegate.matched ||
      showEigen != oldDelegate.showEigen ||
      span != oldDelegate.span ||
      eigenPairs.length != oldDelegate.eigenPairs.length;
}
