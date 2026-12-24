import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../services/tflite_service.dart';
import '../../theme.dart';
import 'dl_4_math.dart';

class Dl4Simulation extends StatefulWidget {
  final List<String>? labels;

  const Dl4Simulation({super.key, this.labels});

  @override
  State<Dl4Simulation> createState() => _Dl4SimulationState();
}

class _Dl4SimulationState extends State<Dl4Simulation> {
  late final Future<List<String>> _labelsFuture;
  int _selectedSample = 0;
  int _selectedFeature = 0;
  Dl4InferenceResult? _result;
  bool _running = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _labelsFuture = widget.labels == null
        ? loadDl4Labels()
        : Future.value(widget.labels);
  }

  Future<void> _runInference(List<String> labels) async {
    if (_running) return;
    final service = TfliteServiceScope.of(context);
    setState(() {
      _running = true;
      _result = null;
      _errorMessage = null;
    });

    try {
      final asset = await rootBundle.load(dl4SampleAsset(_selectedSample));
      final bytes = asset.buffer.asUint8List(
        asset.offsetInBytes,
        asset.lengthInBytes,
      );
      final input = preprocessDl4Image(Uint8List.fromList(bytes));
      final outputs = await service.run(dl4ModelPath, input);
      final result = parseDl4Outputs(outputs, labels);
      if (!mounted) return;
      setState(() {
        _result = result;
        _selectedFeature = 0;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'MobileNetV2 inference failed: $error';
      });
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  void _selectSample(int index) {
    setState(() {
      _selectedSample = index;
      _result = null;
      _errorMessage = null;
      _selectedFeature = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: FutureBuilder<List<String>>(
        future: _labelsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return _card(
              child: const Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Loading ImageNet labels…',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ),
                ],
              ),
            );
          }
          if (snapshot.hasError) {
            return _card(
              child: Text(
                'Could not load ImageNet labels: ${snapshot.error}',
                style: const TextStyle(color: AppColors.wrong, height: 1.5),
              ),
            );
          }

          final labels = snapshot.data!;
          return Column(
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
                          'DEEP LEARNING · DL-6',
                          style: TextStyle(
                            color: AppColors.maroon,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                          ),
                        ),
                        _pill('MobileNetV2 · FP16'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'CNN Feature Map Visualizer',
                      style: TextStyle(
                        color: AppColors.maroonDark,
                        fontSize: 21,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Run a bundled image through MobileNetV2 to explore intermediate convolutional features and ImageNet predictions.',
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
                      'Image input',
                      'Choose one of the bundled sample images.',
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: AspectRatio(
                        aspectRatio: 1.35,
                        child: Image.asset(
                          dl4SampleAsset(_selectedSample),
                          key: ValueKey('dl6-preview-$_selectedSample'),
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const ColoredBox(
                                color: AppColors.cream,
                                child: Center(
                                  child: Text(
                                    'Could not display this sample image.',
                                    style: TextStyle(color: AppColors.wrong),
                                  ),
                                ),
                              ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      key: const ValueKey('dl6-sample-select'),
                      initialValue: _selectedSample,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Sample image',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (var index = 0; index < dl4SampleCount; index++)
                          DropdownMenuItem(
                            value: index,
                            child: Text(
                              'Sample ${(index + 1).toString().padLeft(2, '0')}',
                            ),
                          ),
                      ],
                      onChanged: _running
                          ? null
                          : (index) {
                              if (index != null) _selectSample(index);
                            },
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.cream,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Model preprocessing',
                            style: TextStyle(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Center crop · 224 × 224 pixels\nRGB input · Float32 · Range 0–255',
                            style: TextStyle(
                              color: AppColors.muted,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const ValueKey('dl6-run'),
                        onPressed: _running
                            ? null
                            : () => _runInference(labels),
                        icon: _running
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.play_arrow_rounded),
                        label: Text(
                          _running ? 'Running model…' : 'Run MobileNetV2',
                        ),
                      ),
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _errorMessage!,
                        style: const TextStyle(
                          color: AppColors.wrong,
                          height: 1.4,
                        ),
                      ),
                    ],
                    if (_result != null) ...[
                      const SizedBox(height: 8),
                      const Text(
                        'Model inference completed.',
                        style: TextStyle(
                          color: AppColors.right,
                          fontWeight: FontWeight.w700,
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
                      'Top predictions',
                      'Five classes with the highest model scores.',
                    ),
                    const SizedBox(height: 12),
                    if (_result == null)
                      _empty(
                        'Run the model to see image classification predictions.',
                      )
                    else
                      for (
                        var index = 0;
                        index < _result!.predictions.length;
                        index++
                      )
                        _predictionRow(index, _result!.predictions[index]),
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
                      'Spatial activation maps from MobileNetV2 convolutional layers.',
                    ),
                    const SizedBox(height: 10),
                    if (_result == null)
                      _empty('Run the model to inspect its feature maps.')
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
                              key: ValueKey('dl6-feature-$index'),
                              label: Text(
                                '${_result!.featureMaps[index].width} × ${_result!.featureMaps[index].height}',
                              ),
                              selected: index == _selectedFeature,
                              onSelected: (_) =>
                                  setState(() => _selectedFeature = index),
                              selectedColor: AppColors.blush,
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _featureDetails(_result!.featureMaps[_selectedFeature]),
                      const SizedBox(height: 10),
                      const Text(
                        'The heatmap averages each spatial location across its channels. It visualizes activation strength, not a direct explanation of the model’s decision.',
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
                      'Reading feature maps',
                      style: TextStyle(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Early layers respond to simple visual patterns; deeper layers combine information into more complex representations. Spatial dimensions generally shrink while channel counts grow.',
                      style: TextStyle(color: AppColors.muted, height: 1.5),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _featureDetails(Dl4FeatureMap feature) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 390;
        final heatmap = AspectRatio(
          aspectRatio: 1,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: CustomPaint(
              key: const ValueKey('dl6-heatmap'),
              painter: _HeatmapPainter(feature),
            ),
          ),
        );
        final details = Column(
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
            _metricRow(
              'Spatial dimensions',
              '${feature.width} × ${feature.height}',
            ),
            _metricRow('Channels', '${feature.channels}'),
            _metricRow('Mean activation', feature.mean.toStringAsFixed(5)),
            _metricRow('Maximum activation', feature.max.toStringAsFixed(5)),
          ],
        );
        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [heatmap, const SizedBox(height: 12), details],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: constraints.maxWidth * 0.48, child: heatmap),
            const SizedBox(width: 12),
            Expanded(child: details),
          ],
        );
      },
    );
  }

  Widget _predictionRow(int rank, Dl4Prediction prediction) {
    final percentage = prediction.score * 100;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '#${rank + 1}',
                style: const TextStyle(
                  color: AppColors.maroon,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  prediction.label,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${percentage.toStringAsFixed(2)}%',
                  style: const TextStyle(
                    color: AppColors.ink,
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

  Widget _metricRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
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
  }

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

  Widget _empty(String text) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.cream,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      text,
      style: const TextStyle(color: AppColors.muted, height: 1.45),
    ),
  );

  Widget _pill(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.blush,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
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

class _HeatmapPainter extends CustomPainter {
  final Dl4FeatureMap feature;

  const _HeatmapPainter(this.feature);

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
        final intensity = range == 0 ? 0.5 : (value - minValue) / range;
        paint.color = Color.fromARGB(
          255,
          (35 + intensity * 210).round(),
          (18 + intensity * 100).round(),
          (55 + intensity * 160).round(),
        );
        canvas.drawRect(
          Rect.fromLTWH(x * cellWidth, y * cellHeight, cellWidth, cellHeight),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_HeatmapPainter oldDelegate) =>
      !identical(oldDelegate.feature, feature);
}
