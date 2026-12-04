import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'ma_1_math.dart';

enum _Ma1Mode { single, composition }

enum _CompPreview { ab, ba }

enum _DragTarget { e1, e2, pan }

/// Interactive 2D Linear Algebra Visualizer simulation for MA-1.
class Ma1Simulation extends StatefulWidget {
  const Ma1Simulation({super.key});

  @override
  State<Ma1Simulation> createState() => _Ma1SimulationState();
}

class _Ma1SimulationState extends State<Ma1Simulation> {
  _Ma1Mode _mode = _Ma1Mode.single;
  String _presetId = ma1Presets.first.id;

  // Matrix A controllers
  late final TextEditingController _aCtrl;
  late final TextEditingController _bCtrl;
  late final TextEditingController _cCtrl;
  late final TextEditingController _dCtrl;

  // Matrix B controllers (default: 90 deg rotation)
  late final TextEditingController _b11Ctrl;
  late final TextEditingController _b12Ctrl;
  late final TextEditingController _b21Ctrl;
  late final TextEditingController _b22Ctrl;

  // Test vector controllers
  late final TextEditingController _vxCtrl;
  late final TextEditingController _vyCtrl;

  _CompPreview _compPreview = _CompPreview.ab;

  // Animation state
  double _progress = 1.0;
  bool _playing = false;
  double _speed = 1.5;
  Timer? _animTimer;

  // Display options
  bool _showOriginalGrid = true;
  bool _showTransformedGrid = true;
  bool _snapToGrid = false;
  bool _showTestVector = false;

  // Contextual preset sliders
  double _rotAngle = 45;
  double _shearK = 1;
  double _scaleX = 1.5;
  double _scaleY = 0.8;

  // Canvas viewport state
  double _scale = 48.0;
  Offset _panOffset = Offset.zero;
  _DragTarget? _dragTarget;
  Offset? _lastTouch;

  @override
  void initState() {
    super.initState();
    final initial = ma1Presets.first.matrix;
    _aCtrl = TextEditingController(text: fmtNum(initial.a, 4));
    _bCtrl = TextEditingController(text: fmtNum(initial.b, 4));
    _cCtrl = TextEditingController(text: fmtNum(initial.c, 4));
    _dCtrl = TextEditingController(text: fmtNum(initial.d, 4));

    _b11Ctrl = TextEditingController(text: '0');
    _b12Ctrl = TextEditingController(text: '-1');
    _b21Ctrl = TextEditingController(text: '1');
    _b22Ctrl = TextEditingController(text: '0');

    _vxCtrl = TextEditingController(text: '1');
    _vyCtrl = TextEditingController(text: '1');
  }

  @override
  void dispose() {
    _animTimer?.cancel();
    _aCtrl.dispose();
    _bCtrl.dispose();
    _cCtrl.dispose();
    _dCtrl.dispose();
    _b11Ctrl.dispose();
    _b12Ctrl.dispose();
    _b21Ctrl.dispose();
    _b22Ctrl.dispose();
    _vxCtrl.dispose();
    _vyCtrl.dispose();
    super.dispose();
  }

  double? _parseNum(String s) {
    final trimmed = s.trim();
    if (trimmed.isEmpty) return null;
    final v = double.tryParse(trimmed);
    if (v == null || !v.isFinite) return null;
    return v;
  }

  Matrix2x2? get _parsedA {
    final a = _parseNum(_aCtrl.text);
    final b = _parseNum(_bCtrl.text);
    final c = _parseNum(_cCtrl.text);
    final d = _parseNum(_dCtrl.text);
    if (a == null || b == null || c == null || d == null) return null;
    return Matrix2x2(a, b, c, d);
  }

  Matrix2x2? get _parsedB {
    final b11 = _parseNum(_b11Ctrl.text);
    final b12 = _parseNum(_b12Ctrl.text);
    final b21 = _parseNum(_b21Ctrl.text);
    final b22 = _parseNum(_b22Ctrl.text);
    if (b11 == null || b12 == null || b21 == null || b22 == null) return null;
    return Matrix2x2(b11, b12, b21, b22);
  }

  Vec2? get _testVec {
    if (!_showTestVector) return null;
    final vx = _parseNum(_vxCtrl.text);
    final vy = _parseNum(_vyCtrl.text);
    if (vx == null || vy == null) return null;
    return Vec2(vx, vy);
  }

  void _setMatrixAControllers(Matrix2x2 m, {int decimals = 4}) {
    _aCtrl.text = fmtNum(m.a, decimals);
    _bCtrl.text = fmtNum(m.b, decimals);
    _cCtrl.text = fmtNum(m.c, decimals);
    _dCtrl.text = fmtNum(m.d, decimals);
  }

  void _stopAnim() {
    _animTimer?.cancel();
    _animTimer = null;
    _playing = false;
  }

  void _pickPreset(String id) {
    final preset = ma1Presets.firstWhere(
      (p) => p.id == id,
      orElse: () => ma1Presets.first,
    );
    _stopAnim();
    setState(() {
      _presetId = preset.id;
      _setMatrixAControllers(preset.matrix);
      if (preset.id == 'rotation90') _rotAngle = 90;
      if (preset.id == 'shear') _shearK = 1;
      if (preset.id == 'scaling') {
        _scaleX = 1.5;
        _scaleY = 0.8;
      }
      _progress = 1.0;
    });
  }

  void _onRotationChanged(double deg) {
    _stopAnim();
    final m = getPresetMatrix('rotation', angleDeg: deg);
    setState(() {
      _rotAngle = deg;
      _setMatrixAControllers(m, decimals: 4);
      _progress = 1.0;
    });
  }

  void _onShearChanged(double k) {
    _stopAnim();
    final m = getPresetMatrix('shear', k: k);
    setState(() {
      _shearK = k;
      _setMatrixAControllers(m, decimals: 2);
      _progress = 1.0;
    });
  }

  void _onScaleChanged(double sx, double sy) {
    _stopAnim();
    final m = getPresetMatrix('scaling', sx: sx, sy: sy);
    setState(() {
      _scaleX = sx;
      _scaleY = sy;
      _setMatrixAControllers(m, decimals: 2);
      _progress = 1.0;
    });
  }

  void _togglePlay() {
    if (_playing) {
      setState(() => _stopAnim());
      return;
    }
    setState(() {
      if (_progress >= 1.0) _progress = 0.0;
      _playing = true;
    });
    _animTimer?.cancel();
    const intervalMs = 25;
    _animTimer = Timer.periodic(const Duration(milliseconds: intervalMs), (_) {
      if (!mounted) {
        _stopAnim();
        return;
      }
      final stepDelta = (intervalMs / 1000.0) * (_speed / 1.5);
      setState(() {
        final next = _progress + stepDelta;
        if (next >= 1.0) {
          _progress = 1.0;
          _stopAnim();
        } else {
          _progress = next;
        }
      });
    });
  }

  void _stepBack() {
    setState(() {
      _stopAnim();
      _progress = math.max(0.0, roundNum(_progress - 0.1, 2));
    });
  }

  void _stepForward() {
    setState(() {
      _stopAnim();
      _progress = math.min(1.0, roundNum(_progress + 0.1, 2));
    });
  }

  void _resetToIdentity() {
    setState(() {
      _stopAnim();
      _progress = 0.0;
    });
  }

  void _onCanvasMatrixChanged(Matrix2x2 newM) {
    _stopAnim();
    setState(() {
      _setMatrixAControllers(newM, decimals: 2);
      _progress = 1.0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final targetA = _parsedA ?? Matrix2x2.identity;
    final validA = _parsedA != null;
    final matrixB = _parsedB ?? const Matrix2x2(0, -1, 1, 0);
    final validB = _parsedB != null;

    final displayA = interpolateMatrix(targetA, _progress);
    final propsA = getMatrixProperties(targetA);

    final matrixAB = multiplyMatrices(targetA, matrixB);
    final matrixBA = multiplyMatrices(matrixB, targetA);
    final detB = calculateDeterminant(matrixB);
    final detAB = calculateDeterminant(matrixAB);
    final detBA = calculateDeterminant(matrixBA);
    final isCommutative = (matrixAB.a - matrixBA.a).abs() < 1e-4 &&
        (matrixAB.b - matrixBA.b).abs() < 1e-4 &&
        (matrixAB.c - matrixBA.c).abs() < 1e-4 &&
        (matrixAB.d - matrixBA.d).abs() < 1e-4;

    final visualizerMatrix = _mode == _Ma1Mode.single
        ? displayA
        : (_compPreview == _CompPreview.ab ? matrixAB : matrixBA);
    final visualizerDet = _mode == _Ma1Mode.single
        ? calculateDeterminant(displayA)
        : (_compPreview == _CompPreview.ab ? detAB : detBA);

    final currentPreset = ma1Presets.firstWhere(
      (p) => p.id == _presetId,
      orElse: () => ma1Presets.first,
    );

    final te1 = transformVector(targetA, const Vec2(1, 0));
    final te2 = transformVector(targetA, const Vec2(0, 1));
    final tdiag = transformVector(targetA, const Vec2(1, 1));
    final testVec = _testVec;
    final tVec = testVec != null ? transformVector(targetA, testVec) : null;

    final badgeText = _mode == _Ma1Mode.single
        ? (_progress < 0.99
            ? 'Deforming space (${(_progress * 100).round()}%)'
            : 'Transformed Plane (A)')
        : 'Composite Matrix ${_compPreview == _CompPreview.ab ? 'AB' : 'BA'}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Interactive Canvas Panel
        SimPanel(
          aspectRatio: 1.05,
          caption: badgeText,
          overlay: [
            Positioned(
              right: 10,
              top: 10,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _CanvasIconBtn(
                    label: '+',
                    tooltip: 'Zoom in',
                    onTap: () => setState(
                      () => _scale = math.min(120.0, _scale * 1.2),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _CanvasIconBtn(
                    label: '-',
                    tooltip: 'Zoom out',
                    onTap: () => setState(
                      () => _scale = math.max(22.0, _scale * 0.8),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _CanvasIconBtn(
                    label: 'O',
                    tooltip: 'Recenter origin',
                    onTap: () => setState(() {
                      _scale = 48.0;
                      _panOffset = Offset.zero;
                    }),
                  ),
                ],
              ),
            ),
          ],
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, constraints.maxHeight);
              return SimTouch(
                onDown: (pos) => _handleTouchDown(pos, size, visualizerMatrix),
                onMove: (pos) => _handleTouchMove(pos, size, visualizerMatrix),
                onUp: () => setState(() {
                  _dragTarget = null;
                  _lastTouch = null;
                }),
                child: CustomPaint(
                  size: size,
                  painter: _Ma1CanvasPainter(
                    matrix: visualizerMatrix,
                    det: visualizerDet,
                    scale: _scale,
                    panOffset: _panOffset,
                    showOriginalGrid: _showOriginalGrid,
                    showTransformedGrid: _showTransformedGrid,
                    testVector: testVec,
                    highlightTarget: _dragTarget,
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),

        // Legend
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: [
            const _LegendDot(color: Color(0xFF0284C7), label: "e1' (Col 1)"),
            const _LegendDot(color: Color(0xFFA855F7), label: "e2' (Col 2)"),
            _LegendDot(
              color: propsA.det >= 0
                  ? const Color(0xFF22C55E)
                  : const Color(0xFFF43F5E),
              label: 'Parallelogram: |det A|',
            ),
            if (_showTestVector)
              const _LegendDot(
                color: Color(0xFFF59E0B),
                label: 'Av: Test vector',
              ),
          ],
        ),
        if (_mode == _Ma1Mode.single) ...[
          const SizedBox(height: 6),
          Text(
            'Tip: Drag the blue (e1\') or purple (e2\') arrowheads on the grid to reshape A in real time, or drag empty space to pan.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                ),
          ),
        ],
        const SizedBox(height: 12),

        // Playback Controls (Single mode)
        if (_mode == _Ma1Mode.single) ...[
          _SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SimControls(
                  running: _playing,
                  playLabel: _progress >= 1.0 ? 'Replay' : 'Play',
                  onPlay: _togglePlay,
                  onStep: _progress >= 1.0 ? null : _stepForward,
                  onReset: _resetToIdentity,
                  extra: [
                    if (_progress > 0)
                      SimButton(
                        icon: Icons.skip_previous_rounded,
                        label: 'Back',
                        onTap: _stepBack,
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                SimSlider(
                  label: 'Deform (I->A)',
                  value: _progress,
                  min: 0.0,
                  max: 1.0,
                  divisions: 100,
                  format: (v) => '${(v * 100).round()}%',
                  onChanged: (v) {
                    setState(() {
                      _stopAnim();
                      _progress = v;
                    });
                  },
                ),
                SimSlider(
                  label: 'Speed',
                  value: _speed,
                  min: 0.5,
                  max: 3.0,
                  divisions: 5,
                  format: (v) => '${fmtNum(v, 1)}x',
                  onChanged: (v) => setState(() => _speed = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],

        // Mode & Preset Setup Controls
        _SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentPicker<_Ma1Mode>(
                value: _mode,
                items: const [
                  (_Ma1Mode.single, 'Single Matrix (A)', null),
                  (_Ma1Mode.composition, 'Composition (AB vs BA)', null),
                ],
                onChanged: (m) => setState(() {
                  _stopAnim();
                  _mode = m;
                }),
              ),
              const SizedBox(height: 12),
              Text(
                'Transformation Preset',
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
                items: ma1Presets
                    .map(
                      (p) => DropdownMenuItem<String>(
                        value: p.id,
                        child: Text(
                          p.label,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (id) {
                  if (id != null) _pickPreset(id);
                },
              ),
              const SizedBox(height: 8),
              HintBanner(currentPreset.hint, icon: Icons.lightbulb_outline),
              const SizedBox(height: 12),

              // Contextual Preset Sliders
              if (_presetId == 'rotation90') ...[
                SimSlider(
                  label: 'Angle',
                  value: _rotAngle,
                  min: 0,
                  max: 360,
                  divisions: 72,
                  format: (v) => '${v.round()}°',
                  onChanged: _onRotationChanged,
                ),
                const SizedBox(height: 8),
              ],
              if (_presetId == 'shear') ...[
                SimSlider(
                  label: 'Shear (k)',
                  value: _shearK,
                  min: -3,
                  max: 3,
                  divisions: 24,
                  format: (v) => fmtNum(v, 2),
                  onChanged: _onShearChanged,
                ),
                const SizedBox(height: 8),
              ],
              if (_presetId == 'scaling') ...[
                SimSlider(
                  label: 'Scale X',
                  value: _scaleX,
                  min: -2,
                  max: 3,
                  divisions: 50,
                  format: (v) => fmtNum(v, 1),
                  onChanged: (v) => _onScaleChanged(v, _scaleY),
                ),
                SimSlider(
                  label: 'Scale Y',
                  value: _scaleY,
                  min: -2,
                  max: 3,
                  divisions: 50,
                  format: (v) => fmtNum(v, 1),
                  onChanged: (v) => _onScaleChanged(_scaleX, v),
                ),
                const SizedBox(height: 8),
              ],

              // Matrix A Input Grid
              _MatrixEntryBox(
                title: 'Matrix A Entries',
                matrixName: 'A',
                showColumnHints: true,
                c11: _aCtrl,
                c12: _bCtrl,
                c21: _cCtrl,
                c22: _dCtrl,
                onChanged: () {
                  _stopAnim();
                  setState(() => _progress = 1.0);
                },
              ),
              if (!validA) ...[
                const SizedBox(height: 8),
                const HintBanner(
                  'Please enter valid numbers for all entries of Matrix A.',
                  icon: Icons.warning_amber_rounded,
                ),
              ],

              // Matrix B Input Grid (Composition mode)
              if (_mode == _Ma1Mode.composition) ...[
                const SizedBox(height: 12),
                _MatrixEntryBox(
                  title: 'Matrix B Entries (Composed with A)',
                  matrixName: 'B',
                  showColumnHints: false,
                  c11: _b11Ctrl,
                  c12: _b12Ctrl,
                  c21: _b21Ctrl,
                  c22: _b22Ctrl,
                  onChanged: () => setState(() {}),
                ),
                if (!validB) ...[
                  const SizedBox(height: 8),
                  const HintBanner(
                    'Please enter valid numbers for all entries of Matrix B.',
                    icon: Icons.warning_amber_rounded,
                  ),
                ],
              ],

              const SizedBox(height: 12),
              Text(
                'Display & Grid Options',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  FilterChip(
                    label: const Text('Reference Grid'),
                    selected: _showOriginalGrid,
                    onSelected: (v) => setState(() => _showOriginalGrid = v),
                  ),
                  FilterChip(
                    label: const Text('Transformed Grid'),
                    selected: _showTransformedGrid,
                    onSelected: (v) => setState(() => _showTransformedGrid = v),
                  ),
                  FilterChip(
                    label: const Text('Snap 0.5'),
                    selected: _snapToGrid,
                    onSelected: (v) => setState(() => _snapToGrid = v),
                  ),
                  FilterChip(
                    label: const Text('Test Vector v'),
                    selected: _showTestVector,
                    onSelected: (v) => setState(() => _showTestVector = v),
                  ),
                ],
              ),

              if (_showTestVector) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _vxCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          signed: true,
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Vector x',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _vyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          signed: true,
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Vector y',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),

        // Composition Comparison Cards
        if (_mode == _Ma1Mode.composition) ...[
          const SizedBox(height: 12),
          _SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Composition Comparison: AB vs BA',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Applying B then A produces AB. Applying A then B produces BA.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
                ),
                const SizedBox(height: 10),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth >= 480;
                    final abCard = _CompProductCard(
                      title: 'AB = A * B (B then A)',
                      product: matrixAB,
                      detText:
                          'det(AB) = ${fmtNum(detAB)} = ${fmtNum(propsA.det)} x ${fmtNum(detB)}',
                      active: _compPreview == _CompPreview.ab,
                      buttonLabel: _compPreview == _CompPreview.ab
                          ? 'Viewing AB'
                          : 'View AB',
                      onTap: () =>
                          setState(() => _compPreview = _CompPreview.ab),
                    );
                    final baCard = _CompProductCard(
                      title: 'BA = B * A (A then B)',
                      product: matrixBA,
                      detText:
                          'det(BA) = ${fmtNum(detBA)} = ${fmtNum(detB)} x ${fmtNum(propsA.det)}',
                      active: _compPreview == _CompPreview.ba,
                      buttonLabel: _compPreview == _CompPreview.ba
                          ? 'Viewing BA'
                          : 'View BA',
                      onTap: () =>
                          setState(() => _compPreview = _CompPreview.ba),
                    );
                    if (wide) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: abCard),
                          const SizedBox(width: 10),
                          Expanded(child: baCard),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        abCard,
                        const SizedBox(height: 10),
                        baCard,
                      ],
                    );
                  },
                ),
                const SizedBox(height: 10),
                HintBanner(
                  isCommutative
                      ? 'Commutative: AB = BA for these specific matrices.'
                      : 'Non-Commutative: AB != BA. Notice how different the two transformations look!',
                  icon: isCommutative
                      ? Icons.check_circle_outline_rounded
                      : Icons.compare_arrows_rounded,
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 12),

        // Readout Metrics: Determinant & Trace
        MetricRow([
          Metric(
            'det(A) = ad - bc',
            fmtNum(propsA.det, 4),
            color: propsA.det == 0
                ? AppColors.wrong
                : (propsA.det < 0 ? AppColors.maroon : AppColors.right),
          ),
          Metric('Area |det A|', '${fmtNum(propsA.absDet, 3)}x'),
          Metric('tr(A) = a + d', fmtNum(propsA.trace, 4)),
        ]),
        const SizedBox(height: 10),
        _SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Matrix Properties',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              _PropRow(
                label: 'Orientation',
                value: switch (propsA.orientation) {
                  MatrixOrientation.preserved => 'Preserved (det > 0)',
                  MatrixOrientation.reversed => 'Reversed / Flipped (det < 0)',
                  MatrixOrientation.collapsed => 'Collapsed to Line (det = 0)',
                },
              ),
              _PropRow(
                label: 'Invertible',
                value: propsA.isInvertible
                    ? 'Yes (A^-1 exists)'
                    : 'No (Singular / det = 0)',
              ),
              _PropRow(
                label: 'Eigenvalue Sum (l1 + l2)',
                value: fmtNum(propsA.eigenvaluesPreview.sum, 4),
              ),
              _PropRow(
                label: 'Eigenvalue Product (l1 * l2)',
                value: fmtNum(propsA.eigenvaluesPreview.product, 4),
              ),
              _PropRow(
                label: 'Eigenvalues',
                value: propsA.eigenvaluesPreview.hasRealEigenvalues
                    ? 'l1 = ${fmtNum(propsA.eigenvaluesPreview.lambda1 ?? 0)}, l2 = ${fmtNum(propsA.eigenvaluesPreview.lambda2 ?? 0)}'
                    : 'Complex (no real fixed axes)',
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Transformation Mapping Table
        _SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Transformation Mapping Table',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Where standard unit vectors and points land under A.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                    ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 18,
                  headingRowHeight: 36,
                  dataRowMinHeight: 36,
                  dataRowMaxHeight: 44,
                  columns: const [
                    DataColumn(label: Text('Feature')),
                    DataColumn(label: Text('Original (v)')),
                    DataColumn(label: Text('Transformed (Av)')),
                    DataColumn(label: Text('Meaning')),
                  ],
                  rows: [
                    DataRow(
                      cells: [
                        const DataCell(Text('Basis e1')),
                        const DataCell(Text('(1, 0)')),
                        DataCell(Text('(${fmtNum(te1.x)}, ${fmtNum(te1.y)})')),
                        const DataCell(Text('Col 1: [a, c]^T')),
                      ],
                    ),
                    DataRow(
                      cells: [
                        const DataCell(Text('Basis e2')),
                        const DataCell(Text('(0, 1)')),
                        DataCell(Text('(${fmtNum(te2.x)}, ${fmtNum(te2.y)})')),
                        const DataCell(Text('Col 2: [b, d]^T')),
                      ],
                    ),
                    DataRow(
                      cells: [
                        const DataCell(Text('Diagonal')),
                        const DataCell(Text('(1, 1)')),
                        DataCell(
                          Text('(${fmtNum(tdiag.x)}, ${fmtNum(tdiag.y)})'),
                        ),
                        const DataCell(Text('A(e1 + e2) = Ae1 + Ae2')),
                      ],
                    ),
                    if (testVec != null && tVec != null)
                      DataRow(
                        cells: [
                          const DataCell(Text('Test v')),
                          DataCell(
                            Text(
                              '(${fmtNum(testVec.x)}, ${fmtNum(testVec.y)})',
                            ),
                          ),
                          DataCell(
                            Text('(${fmtNum(tVec.x)}, ${fmtNum(tVec.y)})'),
                          ),
                          const DataCell(Text('x*(Col 1) + y*(Col 2)')),
                        ],
                      ),
                    DataRow(
                      cells: [
                        const DataCell(Text('Unit Area')),
                        const DataCell(Text('1.000')),
                        DataCell(Text(fmtNum(propsA.absDet, 3))),
                        const DataCell(Text('|det A| = |ad - bc|')),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _handleTouchDown(Offset local, Size size, Matrix2x2 matrix) {
    _lastTouch = local;
    if (_mode != _Ma1Mode.single) {
      setState(() => _dragTarget = _DragTarget.pan);
      return;
    }
    final mathPt = _pixelToMath(local, size);
    final te1 = transformVector(matrix, const Vec2(1, 0));
    final te2 = transformVector(matrix, const Vec2(0, 1));
    final d1 = math.sqrt(
      math.pow(mathPt.x - te1.x, 2) + math.pow(mathPt.y - te1.y, 2),
    );
    final d2 = math.sqrt(
      math.pow(mathPt.x - te2.x, 2) + math.pow(mathPt.y - te2.y, 2),
    );
    const threshold = 0.65;
    setState(() {
      if (d1 < threshold && d1 <= d2) {
        _dragTarget = _DragTarget.e1;
      } else if (d2 < threshold) {
        _dragTarget = _DragTarget.e2;
      } else {
        _dragTarget = _DragTarget.pan;
      }
    });
  }

  void _handleTouchMove(Offset local, Size size, Matrix2x2 currentMatrix) {
    final delta = _lastTouch != null ? local - _lastTouch! : Offset.zero;
    _lastTouch = local;

    if (_dragTarget == _DragTarget.pan || _dragTarget == null) {
      setState(() => _panOffset += delta);
      return;
    }
    if (_mode != _Ma1Mode.single) return;

    final mathPt = _pixelToMath(local, size);
    var nx = mathPt.x;
    var ny = mathPt.y;
    if (_snapToGrid) {
      nx = (nx * 2).round() / 2.0;
      ny = (ny * 2).round() / 2.0;
    }

    final targetA = _parsedA ?? currentMatrix;
    if (_dragTarget == _DragTarget.e1) {
      _onCanvasMatrixChanged(Matrix2x2(nx, targetA.b, ny, targetA.d));
    } else {
      _onCanvasMatrixChanged(Matrix2x2(targetA.a, nx, targetA.c, ny));
    }
  }

  Vec2 _pixelToMath(Offset px, Size size) {
    final cx = size.width / 2 + _panOffset.dx;
    final cy = size.height / 2 + _panOffset.dy;
    return Vec2((px.dx - cx) / _scale, -(px.dy - cy) / _scale);
  }
}

class _SectionCard extends StatelessWidget {
  final Widget child;
  const _SectionCard({required this.child});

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

class _CanvasIconBtn extends StatelessWidget {
  final String label;
  final String tooltip;
  final VoidCallback onTap;

  const _CanvasIconBtn({
    required this.label,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: const Color(0xCC0F172A),
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
            ),
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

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
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}

class _MatrixEntryBox extends StatelessWidget {
  final String title;
  final String matrixName;
  final bool showColumnHints;
  final TextEditingController c11;
  final TextEditingController c12;
  final TextEditingController c21;
  final TextEditingController c22;
  final VoidCallback onChanged;

  const _MatrixEntryBox({
    required this.title,
    required this.matrixName,
    required this.showColumnHints,
    required this.c11,
    required this.c12,
    required this.c21,
    required this.c22,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.labelLarge),
        if (showColumnHints) ...[
          const SizedBox(height: 4),
          const Wrap(
            spacing: 12,
            runSpacing: 2,
            children: [
              Text(
                "Col 1: e1' (a, c)",
                style: TextStyle(
                  color: Color(0xFF0284C7),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                "Col 2: e2' (b, d)",
                style: TextStyle(
                  color: Color(0xFFA855F7),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 6),
        Row(
          children: [
            Text(
              '$matrixName = [',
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
                      Expanded(child: _entryField(c11, '$matrixName 1,1')),
                      const SizedBox(width: 8),
                      Expanded(child: _entryField(c12, '$matrixName 1,2')),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: _entryField(c21, '$matrixName 2,1')),
                      const SizedBox(width: 8),
                      Expanded(child: _entryField(c22, '$matrixName 2,2')),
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
      ],
    );
  }

  Widget _entryField(TextEditingController ctrl, String semantics) {
    return TextField(
      controller: ctrl,
      textAlign: TextAlign.center,
      keyboardType: const TextInputType.numberWithOptions(
        signed: true,
        decimal: true,
      ),
      decoration: InputDecoration(
        hintText: semantics,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: AppColors.line),
        ),
      ),
      onChanged: (_) => onChanged(),
    );
  }
}

class _CompProductCard extends StatelessWidget {
  final String title;
  final Matrix2x2 product;
  final String detText;
  final bool active;
  final String buttonLabel;
  final VoidCallback onTap;

  const _CompProductCard({
    required this.title,
    required this.product,
    required this.detText,
    required this.active,
    required this.buttonLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: active ? AppColors.blush : AppColors.cream,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: active ? AppColors.maroon : AppColors.line,
          width: active ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.ink,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            '[ ${fmtNum(product.a)}  ${fmtNum(product.b)} ;  ${fmtNum(product.c)}  ${fmtNum(product.d)} ]',
            style: const TextStyle(
              fontFamily: 'monospace',
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            detText,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                ),
          ),
          const SizedBox(height: 8),
          SimButton(
            icon: active ? Icons.visibility_rounded : Icons.visibility_outlined,
            label: buttonLabel,
            onTap: onTap,
          ),
        ],
      ),
    );
  }
}

class _PropRow extends StatelessWidget {
  final String label;
  final String value;

  const _PropRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.muted,
                  ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Ma1CanvasPainter extends CustomPainter {
  final Matrix2x2 matrix;
  final double det;
  final double scale;
  final Offset panOffset;
  final bool showOriginalGrid;
  final bool showTransformedGrid;
  final Vec2? testVector;
  final _DragTarget? highlightTarget;

  _Ma1CanvasPainter({
    required this.matrix,
    required this.det,
    required this.scale,
    required this.panOffset,
    required this.showOriginalGrid,
    required this.showTransformedGrid,
    required this.testVector,
    required this.highlightTarget,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = AppColors.simBg,
    );

    final cx = w / 2 + panOffset.dx;
    final cy = h / 2 + panOffset.dy;

    final left = -cx / scale;
    final right = (w - cx) / scale;
    final top = cy / scale;
    final bottom = -(h - cy) / scale;
    final minU = math.min(left, bottom).floor() - 1;
    final maxU = math.max(right, top).ceil() + 1;

    // 1. Original reference grid
    if (showOriginalGrid) {
      final p = Paint()
        ..color = const Color(0x1F94A3B8)
        ..strokeWidth = 0.6;
      for (int i = minU; i <= maxU; i++) {
        final px = cx + i * scale;
        canvas.drawLine(Offset(px, 0), Offset(px, h), p);
        final py = cy - i * scale;
        canvas.drawLine(Offset(0, py), Offset(w, py), p);
      }
    }

    // 2. Transformed grid
    if (showTransformedGrid) {
      final p = Paint()
        ..color = const Color(0x2E6366F1)
        ..strokeWidth = 0.8;
      for (int i = minU; i <= maxU; i++) {
        final hlStart = transformVector(
          matrix,
          Vec2(minU.toDouble(), i.toDouble()),
        );
        final hlEnd = transformVector(
          matrix,
          Vec2(maxU.toDouble(), i.toDouble()),
        );
        canvas.drawLine(
          Offset(cx + hlStart.x * scale, cy - hlStart.y * scale),
          Offset(cx + hlEnd.x * scale, cy - hlEnd.y * scale),
          p,
        );

        final vlStart = transformVector(
          matrix,
          Vec2(i.toDouble(), minU.toDouble()),
        );
        final vlEnd = transformVector(
          matrix,
          Vec2(i.toDouble(), maxU.toDouble()),
        );
        canvas.drawLine(
          Offset(cx + vlStart.x * scale, cy - vlStart.y * scale),
          Offset(cx + vlEnd.x * scale, cy - vlEnd.y * scale),
          p,
        );
      }
    }

    // 3. Axes
    final axisPaint = Paint()
      ..color = const Color(0x6694A3B8)
      ..strokeWidth = 1.0;
    canvas.drawLine(Offset(0, cy), Offset(w, cy), axisPaint);
    canvas.drawLine(Offset(cx, 0), Offset(cx, h), axisPaint);

    for (int i = minU; i <= maxU; i++) {
      if (i == 0) continue;
      final px = cx + i * scale;
      if (px > 12 && px < w - 12) {
        paintLabel(
          canvas,
          '$i',
          Offset(px - 4, cy + 4),
          color: const Color(0x9994A3B8),
          size: 10,
        );
      }
      final py = cy - i * scale;
      if (py > 12 && py < h - 12) {
        paintLabel(
          canvas,
          '$i',
          Offset(cx - 18, py - 6),
          color: const Color(0x9994A3B8),
          size: 10,
        );
      }
    }

    final te1 = transformVector(matrix, const Vec2(1, 0));
    final te2 = transformVector(matrix, const Vec2(0, 1));
    final origin = Offset(cx, cy);
    final te1Px = Offset(cx + te1.x * scale, cy - te1.y * scale);
    final te2Px = Offset(cx + te2.x * scale, cy - te2.y * scale);

    // 4. Determinant area parallelogram
    if (det.abs() > 0.01) {
      final sumPx = Offset(
        cx + (te1.x + te2.x) * scale,
        cy - (te1.y + te2.y) * scale,
      );
      final path = Path()
        ..moveTo(origin.dx, origin.dy)
        ..lineTo(te1Px.dx, te1Px.dy)
        ..lineTo(sumPx.dx, sumPx.dy)
        ..lineTo(te2Px.dx, te2Px.dy)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..color = (det > 0
                  ? const Color(0xFF22C55E)
                  : const Color(0xFFF43F5E))
              .withValues(alpha: 0.14),
      );
    }

    // 5. Original basis vectors (dashed)
    _drawDashedLine(
      canvas,
      origin,
      Offset(cx + scale, cy),
      const Color(0x4D94A3B8),
      1.5,
    );
    _drawDashedLine(
      canvas,
      origin,
      Offset(cx, cy - scale),
      const Color(0x4D94A3B8),
      1.5,
    );

    // 6. Transformed basis vectors
    const e1Color = Color(0xFF0284C7);
    const e2Color = Color(0xFFA855F7);
    _drawArrow(
      canvas,
      origin,
      te1Px,
      e1Color,
      highlightTarget == _DragTarget.e1 ? 3.5 : 2.6,
    );
    _drawArrow(
      canvas,
      origin,
      te2Px,
      e2Color,
      highlightTarget == _DragTarget.e2 ? 3.5 : 2.6,
    );

    paintLabel(
      canvas,
      "e1' (${fmtNum(te1.x)}, ${fmtNum(te1.y)})",
      Offset(
        (te1Px.dx - 28).clamp(4.0, math.max(4.0, w - 96.0)),
        (te1Px.dy - 18).clamp(4.0, math.max(4.0, h - 20.0)),
      ),
      color: e1Color,
      size: 11,
      weight: FontWeight.w700,
    );
    paintLabel(
      canvas,
      "e2' (${fmtNum(te2.x)}, ${fmtNum(te2.y)})",
      Offset(
        (te2Px.dx - 28).clamp(4.0, math.max(4.0, w - 96.0)),
        (te2Px.dy - 18).clamp(4.0, math.max(4.0, h - 20.0)),
      ),
      color: e2Color,
      size: 11,
      weight: FontWeight.w700,
    );

    // 7. Optional test vector v and Av
    if (testVector != null) {
      final tv = transformVector(matrix, testVector!);
      final vPx = Offset(cx + testVector!.x * scale, cy - testVector!.y * scale);
      final tvPx = Offset(cx + tv.x * scale, cy - tv.y * scale);
      _drawDashedLine(canvas, origin, vPx, const Color(0xFFFBBF24), 1.5);
      _drawArrow(canvas, origin, tvPx, const Color(0xFFF59E0B), 2.5);
      paintLabel(
        canvas,
        'Av (${fmtNum(tv.x)}, ${fmtNum(tv.y)})',
        Offset(
          (tvPx.dx - 24).clamp(4.0, math.max(4.0, w - 96.0)),
          (tvPx.dy - 18).clamp(4.0, math.max(4.0, h - 20.0)),
        ),
        color: const Color(0xFFFBBF24),
        size: 11,
        weight: FontWeight.w700,
      );
    }

    // 8. Origin dot
    canvas.drawCircle(origin, 3.2, Paint()..color = Colors.white);
  }

  void _drawArrow(
    Canvas canvas,
    Offset from,
    Offset to,
    Color color,
    double width,
  ) {
    final dx = to.dx - from.dx;
    final dy = to.dy - from.dy;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len < 2) return;

    final headLen = math.min(12.0, len * 0.3);
    final angle = math.atan2(dy, dx);

    canvas.drawCircle(
      to,
      8,
      Paint()..color = color.withValues(alpha: 0.22),
    );
    canvas.drawLine(
      from,
      to,
      Paint()
        ..color = color
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );

    final head = Path()
      ..moveTo(to.dx, to.dy)
      ..lineTo(
        to.dx - headLen * math.cos(angle - math.pi / 6),
        to.dy - headLen * math.sin(angle - math.pi / 6),
      )
      ..lineTo(
        to.dx - headLen * math.cos(angle + math.pi / 6),
        to.dy - headLen * math.sin(angle + math.pi / 6),
      )
      ..close();
    canvas.drawPath(head, Paint()..color = color);
  }

  void _drawDashedLine(
    Canvas canvas,
    Offset p1,
    Offset p2,
    Color color,
    double width,
  ) {
    final dx = p2.dx - p1.dx;
    final dy = p2.dy - p1.dy;
    final dist = math.sqrt(dx * dx + dy * dy);
    if (dist < 1) return;
    final ux = dx / dist;
    final uy = dy / dist;
    const dash = 4.0;
    const gap = 4.0;
    final paint = Paint()
      ..color = color
      ..strokeWidth = width;
    double d = 0;
    while (d < dist) {
      final end = math.min(d + dash, dist);
      canvas.drawLine(
        Offset(p1.dx + ux * d, p1.dy + uy * d),
        Offset(p1.dx + ux * end, p1.dy + uy * end),
        paint,
      );
      d += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _Ma1CanvasPainter oldDelegate) =>
      matrix != oldDelegate.matrix ||
      det != oldDelegate.det ||
      scale != oldDelegate.scale ||
      panOffset != oldDelegate.panOffset ||
      showOriginalGrid != oldDelegate.showOriginalGrid ||
      showTransformedGrid != oldDelegate.showTransformedGrid ||
      testVector != oldDelegate.testVector ||
      highlightTarget != oldDelegate.highlightTarget;
}
