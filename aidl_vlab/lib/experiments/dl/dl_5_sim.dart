import 'package:flutter/material.dart';

import '../../services/tflite_service.dart';
import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'dl_5_math.dart';

class Dl5Simulation extends StatefulWidget {
  const Dl5Simulation({super.key});

  @override
  State<Dl5Simulation> createState() => _Dl5SimulationState();
}

class _Dl5SimulationState extends State<Dl5Simulation> {
  Dl5ModelChoice _selectedModel = dl5Models.first;
  final GlobalKey _drawingCanvasKey = GlobalKey();
  List<List<Dl5Point>> _strokes = [];
  Dl5InferenceResult? _result;
  int _selectedFeature = 0;
  bool _running = false;
  String? _errorMessage;

  void _startStroke(Offset position, Size size) {
    final servicePoint = _normalizePoint(position, size);
    setState(() {
      _strokes = [
        ..._strokes,
        [servicePoint],
      ];
      _result = null;
      _selectedFeature = 0;
      _errorMessage = null;
    });
  }

  void _continueStroke(Offset position, Size size) {
    if (_strokes.isEmpty) return;
    final point = _normalizePoint(position, size);
    setState(() {
      _strokes = [
        ..._strokes.take(_strokes.length - 1),
        [..._strokes.last, point],
      ];
    });
  }

  Dl5Point _normalizePoint(Offset position, Size size) => Dl5Point(
    size.width <= 0 ? 0 : position.dx / size.width,
    size.height <= 0 ? 0 : position.dy / size.height,
  );

  Size get _drawingCanvasSize {
    final renderObject = _drawingCanvasKey.currentContext?.findRenderObject();
    return renderObject is RenderBox ? renderObject.size : Size.zero;
  }

  void _clearDrawing() {
    setState(() {
      _strokes = [];
      _result = null;
      _selectedFeature = 0;
      _errorMessage = null;
    });
  }

  void _selectModel(Dl5ModelChoice model) {
    if (model.id == _selectedModel.id) return;
    setState(() {
      _selectedModel = model;
      _result = null;
      _selectedFeature = 0;
      _errorMessage = null;
    });
  }

  Future<void> _classifyDrawing() async {
    if (_running) return;
    if (_strokes.isEmpty) {
      setState(
        () => _errorMessage = 'Draw a digit or shape on the canvas first.',
      );
      return;
    }
    final model = _selectedModel;
    final service = TfliteServiceScope.of(context);
    final input = preprocessDl5Strokes(_strokes);
    setState(() {
      _running = true;
      _result = null;
      _selectedFeature = 0;
      _errorMessage = null;
    });

    try {
      final outputs = await service.run(model.assetPath, input);
      final result = parseDl5Outputs(outputs, model);
      if (!mounted) return;
      setState(() => _result = result);
    } catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = 'Classification failed: $error');
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'DEEP LEARNING · DL-5',
                      style: TextStyle(
                        color: AppColors.maroon,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                    _pill('CNN · TFLite'),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'CNN Image Classification Lab',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 21,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Draw a digit or shape and compare how different CNN architectures classify it.',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionHeading(
                  'Choose a model',
                  'Select a digit or shape classifier.',
                ),
                const SizedBox(height: 10),
                SegmentPicker<Dl5ModelChoice>(
                  value: _selectedModel,
                  items: [
                    for (final model in dl5Models) (model, model.name, null),
                  ],
                  onChanged: _running ? (_) {} : _selectModel,
                ),
                const SizedBox(height: 8),
                Text(
                  '${_selectedModel.task == Dl5Task.digit ? 'Digit · 10 classes' : 'Shape · 3 classes'} — ${_selectedModel.description}',
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionHeading(
                  'Drawing canvas',
                  'Draw one ${_selectedModel.task == Dl5Task.digit ? 'digit' : 'shape'} using touch, a mouse, or a stylus.',
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.cream,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: GestureDetector(
                      key: _drawingCanvasKey,
                      behavior: HitTestBehavior.opaque,
                      onPanStart: _running
                          ? null
                          : (details) => _startStroke(
                              details.localPosition,
                              _drawingCanvasSize,
                            ),
                      onPanUpdate: _running
                          ? null
                          : (details) => _continueStroke(
                              details.localPosition,
                              _drawingCanvasSize,
                            ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CustomPaint(
                          key: const ValueKey('dl7-drawing-canvas'),
                          painter: _DrawingPainter(_strokes),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      key: const ValueKey('dl7-clear'),
                      onPressed: _running ? null : _clearDrawing,
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('Clear'),
                    ),
                    OutlinedButton.icon(
                      key: const ValueKey('dl7-reset'),
                      onPressed: _running ? null : _clearDrawing,
                      icon: const Icon(Icons.restart_alt_rounded),
                      label: const Text('Reset canvas'),
                    ),
                    FilledButton.icon(
                      key: const ValueKey('dl7-classify'),
                      onPressed: _running ? null : _classifyDrawing,
                      icon: _running
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.auto_awesome_rounded),
                      label: Text(
                        _running ? 'Classifying…' : 'Classify drawing',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'The drawing is resized to 28 × 28 grayscale pixels and normalized to [0,1] before inference.',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 11,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _strokes.isEmpty ? 'Canvas empty' : 'Drawing ready',
                  style: TextStyle(
                    color: _strokes.isEmpty ? AppColors.muted : AppColors.right,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (_errorMessage != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.wrongBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(
                        color: AppColors.wrong,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionHeading(
                  'Classification results',
                  'Model output scores for each class.',
                ),
                const SizedBox(height: 12),
                if (_result == null)
                  _empty(
                    'Draw something and classify it to see the model predictions.',
                  )
                else ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.blush,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Predicted class',
                          style: TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _result!.predictions.first.label,
                            style: const TextStyle(
                              color: AppColors.maroonDark,
                              fontSize: 34,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          '${(_result!.predictions.first.score * 100).toStringAsFixed(2)}% model score',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (final prediction in _result!.predictions)
                    _predictionRow(prediction),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionHeading(
                  'Intermediate feature maps',
                  'Inspect spatial activations produced by the convolutional layers.',
                ),
                const SizedBox(height: 10),
                if (_result == null || _result!.featureMaps.isEmpty)
                  _empty(
                    'Classify a drawing to view the intermediate feature maps.',
                  )
                else ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (
                        var index = 0;
                        index < _result!.featureMaps.length;
                        index++
                      )
                        ChoiceChip(
                          key: ValueKey('dl7-feature-$index'),
                          label: Text(
                            '${_result!.featureMaps[index].width} × ${_result!.featureMaps[index].height}',
                          ),
                          selected: _selectedFeature == index,
                          onSelected: (_) =>
                              setState(() => _selectedFeature = index),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _featureDetails(_result!.featureMaps[_selectedFeature]),
                  const SizedBox(height: 10),
                  const Text(
                    'Each heatmap averages activation values across channels at each spatial location. It is a simplified visualization of learned features.',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          _card(
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Compare CNN architectures',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Try the same drawing with CNN-C1, CNN-C2, and CNN-C3. Compare their predictions and feature-map outputs to explore how architecture affects the learned representation.',
                  style: TextStyle(color: AppColors.muted, height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _predictionRow(Dl5Prediction prediction) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  prediction.label,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${(prediction.score * 100).toStringAsFixed(2)}%',
                  style: const TextStyle(
                    color: AppColors.maroon,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: prediction.score.clamp(0, 1).toDouble(),
              minHeight: 7,
              backgroundColor: AppColors.blush,
              color: AppColors.maroon,
            ),
          ),
        ],
      ),
    );
  }

  Widget _featureDetails(Dl5FeatureMap feature) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final heatmap = AspectRatio(
          aspectRatio: 1,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: CustomPaint(
              key: const ValueKey('dl7-heatmap'),
              painter: _FeatureMapPainter(feature),
            ),
          ),
        );
        final metrics = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Feature map ${_selectedFeature + 1}',
              style: const TextStyle(
                color: AppColors.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            _metricRow('Output shape', feature.shape.join(' × ')),
            _metricRow('Spatial size', '${feature.width} × ${feature.height}'),
            _metricRow('Channels', '${feature.channels}'),
          ],
        );
        if (constraints.maxWidth < 390) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [heatmap, const SizedBox(height: 12), metrics],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: constraints.maxWidth * 0.48, child: heatmap),
            const SizedBox(width: 12),
            Expanded(child: metrics),
          ],
        );
      },
    );
  }

  Widget _metricRow(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(color: AppColors.muted, fontSize: 12),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _sectionHeading(String title, String subtitle) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          color: AppColors.ink,
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        subtitle,
        style: const TextStyle(
          color: AppColors.muted,
          fontSize: 12,
          height: 1.4,
        ),
      ),
    ],
  );

  Widget _empty(String message) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.cream,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      message,
      style: const TextStyle(color: AppColors.muted, height: 1.45),
    ),
  );

  Widget _pill(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.blush,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: AppColors.maroon,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _card({required Widget child}) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.line),
    ),
    child: child,
  );
}

class _DrawingPainter extends CustomPainter {
  final List<List<Dl5Point>> strokes;

  const _DrawingPainter(this.strokes);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(Colors.black, BlendMode.src);
    final paint = Paint()
      ..color = Colors.white
      ..strokeWidth = dl5StrokeWidth * size.width / dl5CanvasSize
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      if (stroke.isEmpty) continue;
      final first = _position(stroke.first, size);
      final path = Path()..moveTo(first.dx, first.dy);
      if (stroke.length == 1) {
        path.lineTo(first.dx + 0.1, first.dy + 0.1);
      } else {
        for (final point in stroke.skip(1)) {
          final position = _position(point, size);
          path.lineTo(position.dx, position.dy);
        }
      }
      canvas.drawPath(path, paint);
    }
  }

  Offset _position(Dl5Point point, Size size) =>
      Offset(point.x * size.width, point.y * size.height);

  @override
  bool shouldRepaint(_DrawingPainter oldDelegate) =>
      oldDelegate.strokes != strokes;
}

class _FeatureMapPainter extends CustomPainter {
  final Dl5FeatureMap feature;

  const _FeatureMapPainter(this.feature);

  @override
  void paint(Canvas canvas, Size size) {
    final minValue = feature.spatialValues.reduce((a, b) => a < b ? a : b);
    final maxValue = feature.spatialValues.reduce((a, b) => a > b ? a : b);
    final range = maxValue - minValue;
    final cellWidth = size.width / feature.width;
    final cellHeight = size.height / feature.height;
    final paint = Paint();
    for (var y = 0; y < feature.height; y++) {
      for (var x = 0; x < feature.width; x++) {
        final value = feature.spatialValues[y * feature.width + x];
        final normalized = range == 0 ? 0.0 : (value - minValue) / range;
        paint.color = Color.fromARGB(
          255,
          (75 + normalized * 140).round(),
          (20 + normalized * 51).round(),
          (40 + normalized * 64).round(),
        );
        canvas.drawRect(
          Rect.fromLTWH(x * cellWidth, y * cellHeight, cellWidth, cellHeight),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_FeatureMapPainter oldDelegate) =>
      !identical(oldDelegate.feature, feature);
}
