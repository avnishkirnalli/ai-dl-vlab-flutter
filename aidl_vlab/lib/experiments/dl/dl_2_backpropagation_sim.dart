import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'dl_2_backpropagation_math.dart';

class Dl2BackpropagationSimulation extends StatefulWidget {
  const Dl2BackpropagationSimulation({super.key});

  @override
  State<Dl2BackpropagationSimulation> createState() =>
      _Dl2BackpropagationSimulationState();
}

class _Dl2BackpropagationSimulationState
    extends State<Dl2BackpropagationSimulation> {
  Dl2Dataset _dataset = Dl2Dataset.xor;
  Dl2Activation _activation = Dl2Activation.sigmoid;
  int _hiddenCount = 2;
  double _learningRate = 0.5;
  int _epoch = 0;
  int _selectedSample = 0;
  late Dl2Network _network;
  late List<double> _lossHistory;

  List<Dl2Sample> get _samples => dl2Datasets[_dataset]!;

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    _epoch = 0;
    _selectedSample = 0;
    _network = createDl2Network(_hiddenCount);
    _lossHistory = [dl2Loss(_network, _samples, _activation)];
  }

  void _trainEpoch() {
    setState(() {
      _network = trainDl2Epoch(_network, _samples, _activation, _learningRate);
      _epoch++;
      _lossHistory = [
        ..._lossHistory,
        dl2Loss(_network, _samples, _activation),
      ].take(120).toList();
    });
  }

  void _changeModel({Dl2Dataset? dataset, Dl2Activation? activation}) {
    setState(() {
      if (dataset != null) _dataset = dataset;
      if (activation != null) _activation = activation;
      _reset();
    });
  }

  @override
  Widget build(BuildContext context) {
    final sample = _samples[_selectedSample];
    final pass = dl2Forward(_network, sample, _activation);
    final gradients = dl2Gradients(_network, sample, _activation);
    final loss = _lossHistory.last;
    final accuracy = _samples.where((item) {
      final prediction = dl2Forward(_network, item, _activation).output;
      return (prediction >= 0.5 ? 1 : 0) == item.target.toInt();
    }).length;

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'DEEP LEARNING · DL-2',
                  style: TextStyle(
                    color: AppColors.maroon,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Neural Network Training and Backpropagation',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 21,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Train a small neural network, inspect its forward pass, and follow gradients backward through the hidden layer.',
                  style: TextStyle(color: AppColors.muted, height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<Dl2Dataset>(
                  key: const ValueKey('dl2-dataset-select'),
                  initialValue: _dataset,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Dataset',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final dataset in Dl2Dataset.values)
                      DropdownMenuItem(
                        value: dataset,
                        child: Text(dataset.label),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) _changeModel(dataset: value);
                  },
                ),
                const SizedBox(height: 12),
                const Text(
                  'Hidden-layer activation',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final activation in Dl2Activation.values)
                      ChoiceChip(
                        key: ValueKey('dl2-activation-${activation.name}'),
                        label: Text(activation.label),
                        selected: _activation == activation,
                        onSelected: (_) => _changeModel(activation: activation),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                SimSlider(
                  label: 'Hidden units',
                  value: _hiddenCount.toDouble(),
                  min: 1,
                  max: 6,
                  divisions: 5,
                  format: (value) => value.toInt().toString(),
                  onChanged: (value) {
                    setState(() {
                      _hiddenCount = value.round();
                      _reset();
                    });
                  },
                ),
                SimSlider(
                  label: 'Learning rate',
                  value: _learningRate,
                  min: 0.05,
                  max: 1,
                  divisions: 19,
                  format: (value) => value.toStringAsFixed(2),
                  onChanged: (value) => setState(() => _learningRate = value),
                ),
                const SizedBox(height: 8),
                SimControls(
                  running: false,
                  onPlay: _trainEpoch,
                  onStep: _trainEpoch,
                  onReset: () => setState(_reset),
                  playLabel: 'Train epoch',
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
                  'Neural network architecture',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _node('Inputs', 'x₁, x₂', const Color(0xFFB25C70)),
                    const Icon(Icons.chevron_right, color: AppColors.muted),
                    _node(
                      'Hidden',
                      '$_hiddenCount ${_activation.label}',
                      const Color(0xFFD18A45),
                    ),
                    const Icon(Icons.chevron_right, color: AppColors.muted),
                    _node('Output', 'sigmoid', const Color(0xFF528B82)),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _metric('Epoch', '$_epoch'),
                    _metric('Loss', loss.toStringAsFixed(4)),
                    _metric(
                      'Accuracy',
                      '${(100 * accuracy / _samples.length).round()}%',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SimPanel(
            aspectRatio: 1.8,
            caption: 'Training loss by epoch',
            child: CustomPaint(
              painter: _LossPainter(_lossHistory),
              child: const SizedBox.expand(),
            ),
          ),
          const SizedBox(height: 12),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Forward and backward pass',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Sample (${sample.x1.toInt()}, ${sample.x2.toInt()}) → target ${sample.target.toInt()}',
                  style: const TextStyle(color: AppColors.muted),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _metric('Output ŷ', pass.output.toStringAsFixed(4)),
                    _metric(
                      'Output δ',
                      gradients.outputDelta.toStringAsFixed(4),
                    ),
                    _metric(
                      'First hidden δ',
                      gradients.hiddenDeltas.first.toStringAsFixed(4),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (var index = 0; index < _samples.length; index++)
                      ChoiceChip(
                        key: ValueKey('dl2-sample-$index'),
                        label: Text(
                          '(${_samples[index].x1.toInt()}, ${_samples[index].x2.toInt()})',
                        ),
                        selected: _selectedSample == index,
                        onSelected: (_) =>
                            setState(() => _selectedSample = index),
                      ),
                  ],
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
                  'Dataset predictions',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                for (var index = 0; index < _samples.length; index++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '(${_samples[index].x1.toInt()}, ${_samples[index].x2.toInt()}) → ${_samples[index].target.toInt()}',
                            style: const TextStyle(color: AppColors.ink),
                          ),
                        ),
                        SizedBox(
                          width: 76,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              dl2Forward(
                                _network,
                                _samples[index],
                                _activation,
                              ).output.toStringAsFixed(4),
                              style: const TextStyle(
                                color: AppColors.maroon,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _node(String title, String detail, Color color) => Container(
    constraints: const BoxConstraints(minWidth: 72, maxWidth: 148),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color.withValues(alpha: 0.5)),
    ),
    child: Column(
      children: [
        Text(
          title,
          style: TextStyle(color: color, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          detail,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.ink, fontSize: 12),
        ),
      ],
    ),
  );

  Widget _metric(String label, String value) => Container(
    constraints: const BoxConstraints(minWidth: 76, maxWidth: 120),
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
          label,
          style: const TextStyle(color: AppColors.muted, fontSize: 11),
        ),
        const SizedBox(height: 4),
        SizedBox(
          width: double.infinity,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

Widget _card({required Widget child}) => Container(
  padding: const EdgeInsets.all(14),
  decoration: BoxDecoration(
    color: AppColors.card,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: AppColors.line),
  ),
  child: child,
);

class _LossPainter extends CustomPainter {
  const _LossPainter(this.losses);

  final List<double> losses;

  @override
  void paint(Canvas canvas, Size size) {
    const padding = 18.0;
    final chart = Rect.fromLTWH(
      padding,
      padding,
      size.width - padding * 2,
      size.height - padding * 2,
    );
    final grid = Paint()
      ..color = Colors.white24
      ..strokeWidth = 1;
    for (var index = 0; index <= 4; index++) {
      final y = chart.top + chart.height * index / 4;
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), grid);
    }
    if (losses.length < 2) return;
    final maximum = losses.reduce((a, b) => a > b ? a : b);
    final minimum = losses.reduce((a, b) => a < b ? a : b);
    final range = (maximum - minimum).abs() < 1e-9 ? 1.0 : maximum - minimum;
    final path = Path();
    for (var index = 0; index < losses.length; index++) {
      final point = Offset(
        chart.left + chart.width * index / (losses.length - 1),
        chart.bottom - chart.height * (losses[index] - minimum) / range,
      );
      if (index == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xFFFFB36B)
        ..strokeWidth = 2.5
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(_LossPainter oldDelegate) => oldDelegate.losses != losses;
}
