import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'ml_6_math.dart';

const _imputationColors = [
  Color(0xFF74243A),
  Color(0xFFD18B42),
  Color(0xFF3D7191),
];

class Ml6Simulation extends StatefulWidget {
  const Ml6Simulation({super.key});

  @override
  State<Ml6Simulation> createState() => _Ml6SimulationState();
}

class _Ml6SimulationState extends State<Ml6Simulation> {
  double _missingPercent = 20;
  Ml6Mechanism _mechanism = Ml6Mechanism.mcar;
  Ml6Method _method = Ml6Method.knn;

  late List<Ml6Row> _rows;
  late Set<int> _missingIds;
  late List<Ml6MaskedRow> _maskedRows;
  late Ml6Imputations _imputations;
  late Ml6Downstream _downstream;

  @override
  void initState() {
    super.initState();
    _recompute();
  }

  void _recompute() {
    _rows = makeMl6Rows();
    _missingIds = createMl6MissingMask(_rows, _missingPercent, _mechanism);
    _maskedRows = maskMl6Rows(_rows, _missingIds);
    _imputations = calculateMl6Imputations(_maskedRows);
    _downstream = calculateMl6Downstream(_rows, _missingIds, _method);
  }

  void _setMissingPercent(double value) {
    setState(() {
      _missingPercent = value;
      _recompute();
    });
  }

  void _setMechanism(Ml6Mechanism value) {
    setState(() {
      _mechanism = value;
      _recompute();
    });
  }

  void _setMethod(Ml6Method value) {
    setState(() {
      _method = value;
      _recompute();
    });
  }

  List<Ml6MaskedRow> get _sampleRows {
    final ordered = [
      ..._maskedRows.where((row) => row.missing),
      ..._maskedRows.where((row) => !row.missing),
    ];
    return ordered.take(12).toList();
  }

  @override
  Widget build(BuildContext context) {
    final selected = _imputations[_method];
    final originalHistogram = histogramMl6Scores(
      _rows.map((row) => row.original).toList(),
    );
    final observedHistogram = histogramMl6Scores(
      _maskedRows
          .where((row) => !row.missing)
          .map((row) => row.row.original)
          .toList(),
    );
    final filledHistogram = histogramMl6Scores(selected.values);
    final imputations = _imputations.byMethod;
    final maximumRmse = Ml6Method.values.fold<double>(
      0.1,
      (maximum, method) =>
          math.max(maximum, imputations[method]!.rmse).toDouble(),
    );

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _lightCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'MACHINE LEARNING · ML-6',
                  style: TextStyle(
                    color: AppColors.maroon,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Missing Data Imputation',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 21,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Hide some known values, fill them using the remaining data, then compare each estimate with the original ground truth.',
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
          _lightCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Missing data controls',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 10),
                SimSlider(
                  label: 'Missing values',
                  value: _missingPercent,
                  min: 5,
                  max: 45,
                  divisions: 8,
                  format: (value) => '${value.round()}%',
                  onChanged: _setMissingPercent,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Missingness mechanism',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                SegmentPicker<Ml6Mechanism>(
                  value: _mechanism,
                  items: const [
                    (
                      Ml6Mechanism.mcar,
                      'MCAR · random rows',
                      Color(0xFF3D7191),
                    ),
                    (
                      Ml6Mechanism.featureDependent,
                      'Feature-dependent · high B',
                      Color(0xFFA24D64),
                    ),
                  ],
                  onChanged: _setMechanism,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Imputation method',
                  style: TextStyle(
                    color: AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                SegmentPicker<Ml6Method>(
                  value: _method,
                  items: const [
                    (Ml6Method.mean, 'Mean', Color(0xFF74243A)),
                    (Ml6Method.median, 'Median', Color(0xFFD18B42)),
                    (Ml6Method.knn, 'K-nearest neighbors', Color(0xFF3D7191)),
                  ],
                  onChanged: _setMethod,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = (constraints.maxWidth - 8) / 2;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  SizedBox(
                    width: width,
                    child: _MetricCard(
                      label: 'Hidden values',
                      value: '${_missingIds.length} / ${_rows.length}',
                      caption: _mechanism == Ml6Mechanism.mcar
                          ? 'Selected randomly'
                          : 'Feature B influences missingness',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _MetricCard(
                      label: '${labelMl6Method(_method)} RMSE',
                      value: formatMl6Score(selected.rmse),
                      caption: 'Compared with hidden ground truth',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _MetricCard(
                      label: '${labelMl6Method(_method)} MAE',
                      value: formatMl6Score(selected.mae),
                      caption: 'Average absolute imputation error',
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          _lightCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionHeading(
                  'Original → missing → imputed',
                  'Scores are hidden; the two input features help estimate them.',
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowHeight: 40,
                    dataRowMinHeight: 44,
                    dataRowMaxHeight: 48,
                    columns: const [
                      DataColumn(label: Text('Row')),
                      DataColumn(label: Text('Input A')),
                      DataColumn(label: Text('Input B')),
                      DataColumn(label: Text('True score')),
                      DataColumn(label: Text('Observed')),
                      DataColumn(label: Text('Imputed')),
                    ],
                    rows: [
                      for (final item in _sampleRows)
                        DataRow(
                          color: item.missing
                              ? WidgetStatePropertyAll(AppColors.tipBg)
                              : null,
                          cells: [
                            DataCell(Text('${item.row.id + 1}')),
                            DataCell(
                              Text(item.row.featureA.toStringAsFixed(1)),
                            ),
                            DataCell(
                              Text(item.row.featureB.toStringAsFixed(1)),
                            ),
                            DataCell(
                              Text(item.row.original.toStringAsFixed(1)),
                            ),
                            DataCell(
                              Text(
                                item.missing
                                    ? 'Missing'
                                    : item.row.original.toStringAsFixed(1),
                              ),
                            ),
                            DataCell(
                              Text(
                                item.missing
                                    ? selected.values[item.row.id]
                                          .toStringAsFixed(1)
                                    : '—',
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                const Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _Tag(label: 'Original values', color: Color(0xFF74243A)),
                    _Tag(
                      label: 'Hidden in observed data',
                      color: Color(0xFFD18B42),
                    ),
                    _Tag(label: 'Imputed value', color: Color(0xFF3D7191)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _lightCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionHeading(
                  'Distribution and error',
                  'Bars compare true, observed, and completed score distributions.',
                ),
                const SizedBox(height: 8),
                SimPanel(
                  aspectRatio: 520 / 220,
                  caption: 'Score histogram · 0 to 10',
                  child: CustomPaint(
                    painter: _DistributionPainter(
                      original: originalHistogram,
                      observed: observedHistogram,
                      imputed: filledHistogram,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
                const SizedBox(height: 8),
                const Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    _LegendItem(color: Color(0xFF74243A), label: 'Original'),
                    _LegendItem(color: Color(0xFFD18B42), label: 'Observed'),
                    _LegendItem(
                      color: Color(0xFF3D7191),
                      label: 'After imputation',
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Row(
                  children: [
                    Expanded(
                      child: Text(
                        'RMSE on known hidden values',
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      'Lower is better',
                      style: TextStyle(color: AppColors.muted, fontSize: 10),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                for (final method in Ml6Method.values)
                  _ErrorRow(
                    method: method,
                    error: imputations[method]!.rmse,
                    maximum: maximumRmse,
                    selected: method == _method,
                  ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.blush,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Downstream: 5-NN score prediction on held-out rows',
                        style: TextStyle(
                          color: AppColors.maroonDark,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          Text(
                            'Drop missing rows: ${_downstream.observedOnlyRmse.toStringAsFixed(2)} RMSE',
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 11,
                            ),
                          ),
                          const Text(
                            '·',
                            style: TextStyle(color: AppColors.muted),
                          ),
                          Text(
                            'Impute first: ${_downstream.imputedRmse.toStringAsFixed(2)} RMSE',
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'KNN averages the five nearest observed rows using standardized input-feature distances; mean and median use observed scores.',
                  style: TextStyle(
                    color: AppColors.muted,
                    fontSize: 11,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String caption;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.caption,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 104),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          SizedBox(
            width: double.infinity,
            height: 24,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: const TextStyle(
                  color: AppColors.maroon,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            caption,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 10,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  final Color color;

  const _Tag({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(color: AppColors.muted, fontSize: 10),
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(color: AppColors.muted, fontSize: 11),
        ),
      ],
    );
  }
}

class _ErrorRow extends StatelessWidget {
  final Ml6Method method;
  final double error;
  final double maximum;
  final bool selected;

  const _ErrorRow({
    required this.method,
    required this.error,
    required this.maximum,
    required this.selected,
  });

  Color get _color => _imputationColors[Ml6Method.values.indexOf(method)];

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: selected ? AppColors.blush : AppColors.card,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: selected ? _color : AppColors.line),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 105,
            child: Text(
              labelMl6Method(method),
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: (error / maximum).clamp(0, 1),
                minHeight: 9,
                color: _color,
                backgroundColor: AppColors.line,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 36,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                error.toStringAsFixed(2),
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DistributionPainter extends CustomPainter {
  final List<int> original;
  final List<int> observed;
  final List<int> imputed;

  const _DistributionPainter({
    required this.original,
    required this.observed,
    required this.imputed,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const left = 30.0;
    const top = 16.0;
    const right = 12.0;
    const bottom = 32.0;
    final plotWidth = math.max(0, size.width - left - right).toDouble();
    final plotHeight = math.max(0, size.height - top - bottom).toDouble();
    final maximum = [
      1,
      ...original,
      ...observed,
      ...imputed,
    ].reduce((first, second) => math.max(first, second).toInt());
    final grid = Paint()
      ..color = Colors.white24
      ..strokeWidth = 1;
    for (final fraction in [0.0, 0.5, 1.0]) {
      final y = top + (1 - fraction) * plotHeight;
      canvas.drawLine(Offset(left, y), Offset(left + plotWidth, y), grid);
      _drawLabel(
        canvas,
        (maximum * fraction).round().toString(),
        Offset(left - 5, y - 5),
        rightAligned: true,
      );
    }

    final groupWidth = plotWidth / 10;
    final barWidth = groupWidth * 0.2;
    final series = [
      (original, _imputationColors[0]),
      (observed, _imputationColors[1]),
      (imputed, _imputationColors[2]),
    ];
    for (var bin = 0; bin < 10; bin++) {
      for (var seriesIndex = 0; seriesIndex < series.length; seriesIndex++) {
        final count = series[seriesIndex].$1[bin];
        final height = count / maximum * plotHeight;
        final x =
            left +
            bin * groupWidth +
            groupWidth * 0.1 +
            seriesIndex * (barWidth + 2);
        final y = top + plotHeight - height;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, barWidth, height),
            const Radius.circular(2),
          ),
          Paint()..color = series[seriesIndex].$2,
        );
      }
      _drawLabel(
        canvas,
        '$bin',
        Offset(left + bin * groupWidth + groupWidth / 2, top + plotHeight + 5),
        centered: true,
      );
    }
    _drawLabel(
      canvas,
      'Target score',
      Offset(left + plotWidth / 2, size.height - 14),
      centered: true,
    );
  }

  void _drawLabel(
    Canvas canvas,
    String text,
    Offset offset, {
    bool centered = false,
    bool rightAligned = false,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(color: Colors.white70, fontSize: 9),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();
    final dx = centered
        ? offset.dx - painter.width / 2
        : rightAligned
        ? offset.dx - painter.width
        : offset.dx;
    painter.paint(canvas, Offset(dx, offset.dy));
  }

  @override
  bool shouldRepaint(covariant _DistributionPainter oldDelegate) {
    return oldDelegate.original != original ||
        oldDelegate.observed != observed ||
        oldDelegate.imputed != imputed;
  }
}

Widget _lightCard({required Widget child}) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppColors.line),
    ),
    child: child,
  );
}

Widget _sectionHeading(String title, String subtitle) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          color: AppColors.maroonDark,
          fontSize: 16,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        subtitle,
        style: const TextStyle(
          color: AppColors.muted,
          fontSize: 11,
          height: 1.4,
        ),
      ),
    ],
  );
}
