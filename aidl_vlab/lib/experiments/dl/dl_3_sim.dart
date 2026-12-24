import 'package:flutter/material.dart';

import '../../services/tflite_service.dart';
import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'dl_3_math.dart';

class Dl3Simulation extends StatefulWidget {
  final List<Dl3Sample>? samples;

  const Dl3Simulation({super.key, this.samples});

  @override
  State<Dl3Simulation> createState() => _Dl3SimulationState();
}

class _Dl3SimulationState extends State<Dl3Simulation> {
  late final Future<List<Dl3Sample>> _samplesFuture;
  String? _selectedSampleId;
  Dl3ModelChoice _selectedModel = dl3ModelChoices.first;
  Dl3InferenceResult? _result;
  bool _running = false;
  bool _runtimeReady = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _samplesFuture = widget.samples == null
        ? loadDl3Samples()
        : Future.value(widget.samples);
  }

  Future<void> _runAutoencoder(Dl3Sample sample) async {
    setState(() {
      _running = true;
      _errorMessage = null;
      _result = null;
    });

    try {
      final input = flattenDl3Pixels(sample.pixels);
      final outputs = await TfliteServiceScope.of(context)
          .run(_selectedModel.assetPath, input);
      final result = parseDl3Outputs(
        outputs,
        latentSize: _selectedModel.latentSize,
      );
      if (!mounted) return;
      setState(() {
        _result = result;
        _runtimeReady = true;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Autoencoder inference failed: $error';
      });
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  void _selectSample(String id) {
    setState(() {
      _selectedSampleId = id;
      _result = null;
      _errorMessage = null;
    });
  }

  void _selectModel(Dl3ModelChoice model) {
    if (model.id == _selectedModel.id) return;
    setState(() {
      _selectedModel = model;
      _result = null;
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: FutureBuilder<List<Dl3Sample>>(
        future: _samplesFuture,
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
                      'Loading demo samples…',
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
                'Could not load bundled autoencoder samples: ${snapshot.error}',
                style: const TextStyle(color: AppColors.wrong, height: 1.5),
              ),
            );
          }

          final samples = snapshot.data!;
          final sample = samples.firstWhere(
            (item) => item.id == _selectedSampleId,
            orElse: () => samples.first,
          );
          final anomaly =
              _result != null &&
              dl3IsAnomaly(_result!.error, _selectedModel.threshold);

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
                          'DEEP LEARNING · DL-5',
                          style: TextStyle(
                            color: AppColors.maroon,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1,
                          ),
                        ),
                        _pill(
                          _runtimeReady
                              ? 'Runtime ready'
                              : 'Runtime loads on first run',
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Autoencoder Explorer',
                      style: TextStyle(
                        color: AppColors.maroonDark,
                        fontSize: 21,
                        height: 1.25,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Explore how an autoencoder compresses an image into a latent representation and reconstructs it.',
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
                    const Text(
                      'Demo sample',
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    _dropdown<String>(
                      key: const ValueKey('dl5-sample-select'),
                      value: sample.id,
                      onChanged: _running
                          ? null
                          : (id) {
                              if (id != null) _selectSample(id);
                            },
                      items: [
                        for (final item in samples)
                          DropdownMenuItem(
                            value: item.id,
                            child: Text(
                              item.displayName,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Autoencoder model',
                      style: TextStyle(
                        color: AppColors.ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final latentSize in const [2, 8, 32]) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Text(
                          '$latentSize-dimensional latent space',
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IgnorePointer(
                        ignoring: _running,
                        child: SegmentPicker<Dl3ModelChoice>(
                          value: _selectedModel,
                          items: [
                            for (final model in dl3ModelChoices.where(
                              (model) => model.latentSize == latentSize,
                            ))
                              (model, model.activation.label, null),
                          ],
                          onChanged: _selectModel,
                        ),
                      ),
                      if (latentSize != 32) const SizedBox(height: 10),
                    ],
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      key: const ValueKey('dl5-run'),
                      onPressed: _running
                          ? null
                          : () => _runAutoencoder(sample),
                      icon: _running
                          ? const SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.play_arrow_rounded),
                      label: Text(
                        _running ? 'Running model…' : 'Run autoencoder',
                      ),
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.wrongBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.wrong),
                        ),
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: AppColors.wrong,
                            fontSize: 12,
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
                    const Text(
                      'Image reconstruction',
                      style: TextStyle(
                        color: AppColors.maroonDark,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'The model receives a flattened 784-value image with pixel values between 0 and 1.',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final itemWidth = constraints.maxWidth < 360
                            ? constraints.maxWidth
                            : (constraints.maxWidth - 8) / 2;
                        return Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _pixelPanel(
                              'Original input',
                              flattenDl3Pixels(sample.pixels),
                              itemWidth,
                            ),
                            _latentPanel(itemWidth),
                            if (_result != null)
                              _pixelPanel(
                                'Reconstructed output',
                                _result!.reconstruction,
                                itemWidth,
                              )
                            else
                              _placeholderPanel(
                                'Reconstructed output',
                                'Run the model to view its reconstruction.',
                                itemWidth,
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              if (_result != null) ...[
                const SizedBox(height: 12),
                _resultsCard(anomaly),
              ],
              const SizedBox(height: 12),
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'What is happening inside the autoencoder?',
                      style: TextStyle(
                        color: AppColors.maroonDark,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _explanation(
                      '01 · Input',
                      'A 28 × 28 image is flattened into 784 numbers between 0 and 1.',
                    ),
                    _explanation(
                      '02 · Encoder',
                      'The encoder compresses the input into a smaller latent vector.',
                    ),
                    _explanation(
                      '03 · Decoder',
                      'The decoder uses the latent representation to reconstruct the original image.',
                    ),
                    _explanation(
                      '04 · Error',
                      'Reconstruction error measures the difference between the input and reconstructed image.',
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

  Widget _resultsCard(bool anomaly) => _card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Inference results',
          style: TextStyle(
            color: AppColors.maroonDark,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Measurements returned by the on-device TFLite model.',
          style: TextStyle(color: AppColors.muted, fontSize: 12),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = (constraints.maxWidth - 8) / 2;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _metric(
                  'Reconstruction error',
                  _result!.error.toStringAsFixed(6),
                  width,
                ),
                _metric(
                  'Anomaly threshold',
                  _selectedModel.threshold.toStringAsFixed(6),
                  width,
                ),
                _metric(
                  'Latent dimensions',
                  '${_selectedModel.latentSize}',
                  width,
                ),
                _metric(
                  'Model activation',
                  _selectedModel.activation.label,
                  width,
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: anomaly ? AppColors.wrongBg : AppColors.rightBg,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: anomaly ? AppColors.wrong : AppColors.right,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                anomaly ? 'Unusual reconstruction error' : 'Within threshold',
                style: TextStyle(
                  color: anomaly ? AppColors.wrong : AppColors.right,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                anomaly
                    ? 'The reconstruction error is above this model’s anomaly threshold.'
                    : 'The reconstruction error is at or below this model’s anomaly threshold.',
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 12,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _pixelPanel(String label, List<double> pixels, double width) =>
      Container(
        width: width,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(
                color: AppColors.maroonDark,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            AspectRatio(
              aspectRatio: 1,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: CustomPaint(
                  painter: _Dl3PixelPainter(pixels),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              '28 × 28 pixels',
              style: TextStyle(color: AppColors.muted, fontSize: 10),
            ),
          ],
        ),
      );

  Widget _latentPanel(double width) => Container(
    width: width,
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: AppColors.cream,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Latent representation',
          style: TextStyle(
            color: AppColors.maroonDark,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        if (_result == null)
          Container(
            width: double.infinity,
            height: 170,
            alignment: Alignment.center,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Text(
              'Run the model to see the latent values.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          )
        else
          Wrap(
            spacing: 5,
            runSpacing: 5,
            children: [
              for (var index = 0; index < _result!.latent.length; index++)
                Container(
                  width: (width - 37) / 4,
                  padding: const EdgeInsets.symmetric(
                    vertical: 6,
                    horizontal: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.card,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'z${index + 1}',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 9,
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _result!.latent[index].toStringAsFixed(3),
                          style: const TextStyle(
                            color: AppColors.maroon,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        const SizedBox(height: 6),
        Text(
          _result == null
              ? '${_selectedModel.latentSize}-dimensional compressed vector'
              : '${_result!.latent.length}-dimensional compressed vector',
          style: const TextStyle(color: AppColors.muted, fontSize: 10),
        ),
      ],
    ),
  );

  Widget _placeholderPanel(String label, String message, double width) =>
      Container(
        width: width,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: const TextStyle(
                color: AppColors.maroonDark,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              height: 170,
              alignment: Alignment.center,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              '28 × 28 pixels',
              style: TextStyle(color: AppColors.muted, fontSize: 10),
            ),
          ],
        ),
      );

  Widget _metric(String label, String value, double width) => Container(
    width: width,
    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        SizedBox(
          width: double.infinity,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.maroon,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Widget _explanation(String title, String detail) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.maroon,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            detail,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 12,
              height: 1.45,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _pill(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: AppColors.blush,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: AppColors.maroonDark,
        fontSize: 10,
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

  Widget _dropdown<T>({
    Key? key,
    required T value,
    required ValueChanged<T?>? onChanged,
    required List<DropdownMenuItem<T>> items,
  }) => Container(
    key: key,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AppColors.line),
    ),
    child: DropdownButton<T>(
      value: value,
      isExpanded: true,
      underline: const SizedBox.shrink(),
      onChanged: onChanged,
      items: items,
    ),
  );
}

class _Dl3PixelPainter extends CustomPainter {
  final List<double> pixels;

  const _Dl3PixelPainter(this.pixels);

  @override
  void paint(Canvas canvas, Size size) {
    final cellWidth = size.width / 28;
    final cellHeight = size.height / 28;
    final paint = Paint();
    for (var index = 0; index < 784; index++) {
      final value = pixels[index].clamp(0.0, 1.0);
      final shade = (value * 255).round();
      paint.color = Color.fromARGB(255, shade, shade, shade);
      canvas.drawRect(
        Rect.fromLTWH(
          (index % 28) * cellWidth,
          (index ~/ 28) * cellHeight,
          cellWidth,
          cellHeight,
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Dl3PixelPainter oldDelegate) =>
      oldDelegate.pixels != pixels;
}
