import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../sims/sim_kit.dart';
import '../../theme.dart';
import 'ml_11_math.dart';

class Ml11Simulation extends StatefulWidget {
  const Ml11Simulation({super.key});

  @override
  State<Ml11Simulation> createState() => _Ml11SimulationState();
}

class _Ml11SimulationState extends State<Ml11Simulation> {
  Ml11Dataset _dataset = Ml11Dataset.moons;
  int _estimators = 12;
  int _depth = 2;
  double _learningRate = 0.2;
  double _noise = 0.25;
  int _datasetVersion = 0;
  int _selectedStep = 6;

  late List<Ml11Point> _points;
  late List<Ml11Sample> _train;
  late List<Ml11Sample> _test;
  late Ml11Run _run;
  late Ml11Visualization _visualization;

  int get _step => math.min(_selectedStep, _estimators);

  @override
  void initState() {
    super.initState();
    _recompute();
  }

  void _recompute() {
    _points = makeMl11Dataset(
      kind: _dataset,
      noise: _noise,
      seed: 512 + _datasetVersion * 7919,
    );
    final split = splitMl11Data(_points);
    _train = toMl11Samples(split.train);
    _test = toMl11Samples(split.test);
    _run = buildMl11Ensembles(
      train: _train,
      test: _test,
      count: _estimators,
      depth: _depth,
      learningRate: _learningRate,
      datasetSeed: _datasetVersion,
    );
    _refreshVisualization();
  }

  void _refreshVisualization() {
    _visualization = calculateMl11Visualization(
      run: _run,
      train: _train,
      test: _test,
      step: _step,
      learningRate: _learningRate,
    );
  }

  void _update(VoidCallback update) {
    setState(() {
      update();
      _recompute();
    });
  }

  void _selectStep(double value) {
    setState(() {
      _selectedStep = value.round();
      _refreshVisualization();
    });
  }

  void _selectDataset(Ml11Dataset? value) {
    if (value == null) return;
    _update(() => _dataset = value);
  }

  @override
  Widget build(BuildContext context) {
    final selectedMetrics = _run.curve[_step];
    final accuracyPairs = [
      selectedMetrics.forest.test,
      selectedMetrics.ada.test,
      selectedMetrics.gradient.test,
    ];
    final bestAccuracy = accuracyPairs.reduce(math.max);
    final bestMethods = Ml11Method.values
        .where(
          (method) =>
              selectedMetrics.forMethod(method).test >= bestAccuracy - 1e-12,
        )
        .toList();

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
                  'MACHINE LEARNING · ML-11',
                  style: TextStyle(
                    color: AppColors.maroon,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Ensemble Learning',
                  style: TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 21,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Compare how Random Forest, AdaBoost, and Gradient Boosting combine trees. All methods use the same generated data and held-out examples.',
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
          _buildControls(),
          const SizedBox(height: 12),
          _buildAccuracyTable(selectedMetrics),
          const SizedBox(height: 8),
          _buildSharedLegend(),
          const SizedBox(height: 8),
          for (final method in Ml11Method.values) ...[
            _buildMethodCard(method, selectedMetrics.forMethod(method)),
            const SizedBox(height: 12),
          ],
          _buildComparisonCard(),
          const SizedBox(height: 12),
          _lightCard(
            color: AppColors.tipBg,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bestMethods.length == 1
                      ? '${labelMl11Method(bestMethods.first)} has the highest held-out accuracy'
                      : '${bestMethods.map(labelMl11Method).join(' and ')} tie for the highest held-out accuracy',
                  style: const TextStyle(
                    color: AppColors.maroonDark,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'At step $_step the best held-out accuracy is ${formatMl11Percent(bestAccuracy)}. This result is specific to the generated split; there is no guaranteed winner. More learners or deeper trees can overfit, and smaller boosting rates usually need more learners.',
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
  }

  Widget _buildControls() => _lightCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Ensemble controls',
          style: TextStyle(
            color: AppColors.maroonDark,
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        InputDecorator(
          decoration: InputDecoration(
            labelText: 'Classification dataset',
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 4,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(9),
              borderSide: const BorderSide(color: AppColors.line),
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<Ml11Dataset>(
              isExpanded: true,
              value: _dataset,
              items: [
                for (final dataset in Ml11Dataset.values)
                  DropdownMenuItem(
                    value: dataset,
                    child: Text(labelMl11Dataset(dataset)),
                  ),
              ],
              onChanged: _selectDataset,
            ),
          ),
        ),
        const SizedBox(height: 10),
        SimSlider(
          label: 'Number of learners: $_estimators',
          value: _estimators.toDouble(),
          min: 1,
          max: 30,
          divisions: 29,
          format: (value) => value.round().toString(),
          onChanged: (value) => _update(() {
            _estimators = value.round();
            _selectedStep = math.min(_selectedStep, _estimators);
          }),
        ),
        SimSlider(
          label: 'Maximum tree depth: $_depth',
          value: _depth.toDouble(),
          min: 1,
          max: 4,
          divisions: 3,
          format: (value) => value.round().toString(),
          onChanged: (value) => _update(() => _depth = value.round()),
        ),
        SimSlider(
          label: 'Boosting learning rate: ${_learningRate.toStringAsFixed(2)}',
          value: _learningRate,
          min: 0.05,
          max: 0.5,
          divisions: 9,
          format: (value) => value.toStringAsFixed(2),
          onChanged: (value) => _update(() => _learningRate = value),
        ),
        SimSlider(
          label: 'Dataset noise: ${_noise.toStringAsFixed(2)}',
          value: _noise,
          min: 0,
          max: 0.6,
          divisions: 12,
          format: (value) => value.toStringAsFixed(2),
          onChanged: (value) => _update(() => _noise = value),
        ),
        SimSlider(
          label: 'Inspect learner step: $_step of $_estimators',
          value: _step.toDouble(),
          min: 0,
          max: _estimators.toDouble(),
          divisions: _estimators,
          format: (value) => value.round().toString(),
          onChanged: _selectStep,
        ),
        const Text(
          'Step 0 shows each method before adding any learners.',
          style: TextStyle(color: AppColors.muted, fontSize: 11),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${_train.length} training points · ${_test.length} held-out points · identical stratified split',
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 11,
                height: 1.4,
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => _update(() => _datasetVersion++),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Regenerate dataset'),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _buildAccuracyTable(Ml11CurvePoint selectedMetrics) => _lightCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Accuracy at learner step $_step',
          style: const TextStyle(
            color: AppColors.maroonDark,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columnSpacing: 18,
            horizontalMargin: 8,
            columns: const [
              DataColumn(label: Text('Method')),
              DataColumn(label: Text('Train')),
              DataColumn(label: Text('Held-out test')),
            ],
            rows: [
              for (final method in Ml11Method.values)
                DataRow(
                  cells: [
                    DataCell(Text(labelMl11Method(method))),
                    DataCell(
                      Text(
                        formatMl11Percent(
                          selectedMetrics.forMethod(method).train,
                        ),
                      ),
                    ),
                    DataCell(
                      Text(
                        formatMl11Percent(
                          selectedMetrics.forMethod(method).test,
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        const Text(
          'Held-out examples are not used to fit the models.',
          style: TextStyle(color: AppColors.muted, fontSize: 10),
        ),
      ],
    ),
  );

  Widget _buildSharedLegend() => Wrap(
    spacing: 12,
    runSpacing: 8,
    children: [
      const _LegendItem(color: Color(0xFF376F8D), label: 'Class 0'),
      const _LegendItem(color: Color(0xFFB9583E), label: 'Class 1'),
      const _LegendItem(
        color: Color(0xFFE4EDF2),
        label: 'Predicted region',
        square: true,
      ),
      const _LegendItem(
        color: Color(0xFF3D7191),
        label: 'Larger dots = higher AdaBoost weight',
      ),
    ],
  );

  Widget _buildMethodCard(Ml11Method method, Ml11AccuracyPair metrics) {
    final color = _methodColor(method);
    final weights = method == Ml11Method.ada
        ? calculateMl11AdaWeights(_train, _run.ada, _step)
        : null;
    final reference = _visualization.reference;
    final selectedForest = _step > 0 ? _run.forest[_step - 1] : null;
    final forestVotes = reference == null
        ? const <Ml11TreeVote>[]
        : calculateMl11ForestVotes(_run, reference, _step);
    final forestProbability = reference == null
        ? 0.0
        : predictMl11ForestProbability(
            _run.forest,
            reference.features,
            _step,
            _run.priorClass,
          );
    final selectedAda = _step > 0 && _step <= _run.ada.length
        ? _run.ada[_step - 1]
        : null;
    final topWeights = weights == null
        ? const <Ml11TopWeightedSample>[]
        : calculateMl11TopWeightedSamples(_train, weights);
    final selectedGradient = _step > 0 ? _run.gradient[_step - 1] : null;
    final residualBefore = reference == null || _step == 0
        ? 0.0
        : reference.label -
              predictMl11GradientProbability(
                _run.gradient,
                reference.features,
                _step - 1,
                _learningRate,
                _run.initialLogit,
              );
    final correction = reference == null
        ? 0.0
        : calculateMl11GradientCorrection(
            run: _run,
            reference: reference,
            step: _step,
            learningRate: _learningRate,
          );

    return _lightCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 5,
                height: 36,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  labelMl11Method(method),
                  style: TextStyle(
                    color: color,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _methodDescription(method),
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 11,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _SmallMetric(
                label: 'Training accuracy',
                value: formatMl11Percent(metrics.train),
                color: color,
              ),
              _SmallMetric(
                label: 'Held-out test accuracy',
                value: formatMl11Percent(metrics.test),
                color: color,
              ),
            ],
          ),
          const SizedBox(height: 8),
          AspectRatio(
            aspectRatio: 360 / 278,
            child: CustomPaint(
              painter: _DecisionBoundaryPainter(
                values: _visualization.boundaryFor(method),
                samples: _train,
                bounds: _visualization.bounds,
                weights: weights,
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (method == Ml11Method.forest)
            _buildForestDetails(
              selectedForest,
              forestVotes,
              forestProbability,
              reference,
            )
          else if (method == Ml11Method.ada)
            _buildAdaDetails(selectedAda, topWeights, weights ?? const [])
          else
            _buildGradientDetails(
              selectedGradient,
              reference,
              residualBefore,
              correction,
            ),
        ],
      ),
    );
  }

  Widget _buildForestDetails(
    Ml11ForestLearner? selected,
    List<Ml11TreeVote> votes,
    double probability,
    Ml11Sample? reference,
  ) {
    if (selected == null) {
      return _processNote(
        'Bootstrap → individual votes → average',
        'No trees yet. The step-0 baseline predicts the training-set majority class.',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _processNote(
          'Bootstrap → individual votes → average',
          'Tree $_step: ${_train.length} bootstrap draws, ${selected.uniqueBootstrapSamples} distinct examples, ${selected.outOfBagSamples} left out.',
        ),
        const SizedBox(height: 6),
        _TreeNodeSummary(node: selected.tree),
        if (reference != null) ...[
          const SizedBox(height: 8),
          Text(
            'Held-out point #${reference.id + 1}: tree votes',
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (var index = 0; index < votes.length; index++)
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(
                    'T${index + 1}: ${votes[index].probability.toStringAsFixed(2)} → ${votes[index].prediction}',
                    style: const TextStyle(fontSize: 9),
                  ),
                ),
            ],
          ),
          Text(
            'Mean class-1 probability ${probability.toStringAsFixed(2)} → class ${probability >= 0.5 ? 1 : 0}.',
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 10,
              height: 1.4,
            ),
          ),
        ],
        const SizedBox(height: 6),
        const Text(
          'Bootstrap sampling adds diversity; mtry=1 makes feature randomness meaningful with this two-feature dataset.',
          style: TextStyle(color: AppColors.muted, fontSize: 10, height: 1.4),
        ),
      ],
    );
  }

  Widget _buildAdaDetails(
    Ml11Stump? selected,
    List<Ml11TopWeightedSample> topWeights,
    List<double> weights,
  ) {
    final detail = selected == null
        ? _step == 0
              ? 'All ${_train.length} training examples start with equal weight (${formatMl11Percent(1 / _train.length)} each).'
              : _run.adaStopReason ??
                    'No AdaBoost weak learner is available at this step.'
        : 'Stump $_step splits on x${selected.feature + 1} ≤ ${selected.threshold.toStringAsFixed(2)}. Weighted error ${formatMl11Percent(selected.weightedError)}; vote weight α = ${selected.weight.toStringAsFixed(2)}.';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _processNote('Weighted error → learner weight → reweight', detail),
        if (selected != null) ...[
          const SizedBox(height: 6),
          const Text(
            'Highest training-example weights now:',
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          for (final item in topWeights)
            _AdaWeightRow(
              sample: item.sample,
              weight: item.weight,
              maximumWeight: weights.isEmpty ? 1 : weights.reduce(math.max),
            ),
        ],
        const SizedBox(height: 6),
        const Text(
          'Misclassified examples gain relative weight while correctly classified examples lose it. If the best stump has weighted error ≥ 50%, boosting stops safely.',
          style: TextStyle(color: AppColors.muted, fontSize: 10, height: 1.4),
        ),
        const SizedBox(height: 4),
        const Text(
          'Final class comes from the sign of Σ αₜ × stumpₜ(x); larger α means a more trusted weak learner.',
          style: TextStyle(color: AppColors.muted, fontSize: 10, height: 1.4),
        ),
      ],
    );
  }

  Widget _buildGradientDetails(
    Ml11GradientLearner? selected,
    Ml11Sample? reference,
    double residualBefore,
    double correction,
  ) {
    final baseProbability = ml11Sigmoid(_run.initialLogit);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _processNote(
          'Initial logit + learning-rate × tree corrections',
          'Binary logistic loss starts at log-odds ${_run.initialLogit.toStringAsFixed(2)} (p=${baseProbability.toStringAsFixed(2)}).',
        ),
        const SizedBox(height: 6),
        Text(
          _step == 0
              ? 'No residual tree has been added; the model uses only its initial class probability.'
              : 'Tree $_step fits training targets y−p (mean absolute negative gradient ${selected?.meanAbsoluteNegativeGradient.toStringAsFixed(3)}). For held-out point #${reference == null ? '—' : reference.id + 1}, its residual before this step was ${residualBefore.toStringAsFixed(3)}; this tree adds ${correction.toStringAsFixed(3)} to its logit.',
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 10,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Held-out example negative gradient (y−p) after each step; the trees themselves are fitted only on training residuals.',
          style: TextStyle(color: AppColors.muted, fontSize: 10, height: 1.4),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 112,
          child: CustomPaint(
            painter: _ResidualPainter(
              values: _visualization.gradientResiduals,
              selectedStep: _step,
            ),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Smaller learning rates make gentler corrections and often need more trees. A deep or oversized ensemble can still overfit.',
          style: TextStyle(color: AppColors.muted, fontSize: 10, height: 1.4),
        ),
      ],
    );
  }

  Widget _processNote(String heading, String detail) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(
      color: const Color(0xFFF8EEE8),
      borderRadius: BorderRadius.circular(8),
      border: const Border(left: BorderSide(color: AppColors.maroon, width: 3)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          heading,
          style: const TextStyle(
            color: AppColors.ink,
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          detail,
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 10,
            height: 1.45,
          ),
        ),
      ],
    ),
  );

  Widget _buildComparisonCard() => _lightCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Test error as learners are added',
          style: TextStyle(
            color: AppColors.maroonDark,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Lower is better. The marker shows the selected learner step.',
          style: TextStyle(color: AppColors.muted, fontSize: 11),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 250,
          child: CustomPaint(
            painter: _ErrorComparisonPainter(
              curve: _run.curve,
              selectedStep: _step,
            ),
            child: const SizedBox.expand(),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            for (final method in Ml11Method.values)
              _LegendItem(
                color: _methodColor(method),
                label: labelMl11Method(method),
                line: true,
              ),
          ],
        ),
      ],
    ),
  );
}

Color _methodColor(Ml11Method method) => switch (method) {
  Ml11Method.forest => AppColors.maroon,
  Ml11Method.ada => const Color(0xFF3D7191),
  Ml11Method.gradient => const Color(0xFFD18B42),
};

String _methodDescription(Ml11Method method) => switch (method) {
  Ml11Method.forest => 'Trees train on different bootstrap samples; their votes combine into one prediction.',
  Ml11Method.ada => 'Each new weak learner focuses more on examples that earlier learners got wrong.',
  Ml11Method.gradient => 'Each new regression tree corrects remaining logistic-loss errors; the learning rate controls update size.',
};

Widget _lightCard({required Widget child, Color? color}) => Container(
  padding: const EdgeInsets.all(14),
  decoration: BoxDecoration(
    color: color ?? AppColors.card,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: AppColors.line),
  ),
  child: child,
);

class _SmallMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SmallMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 120, maxWidth: 180),
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(
      color: const Color(0xFFFFFAF5),
      border: Border.all(color: AppColors.line),
      borderRadius: BorderRadius.circular(9),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.muted,
            fontSize: 9,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 23,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: color,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  final bool square;
  final bool line;

  const _LegendItem({
    required this.color,
    required this.label,
    this.square = false,
    this.line = false,
  });

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (line)
        Container(width: 18, height: 3, color: color)
      else
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(square ? 2 : 20),
            border: Border.all(color: const Color(0x3339252B)),
          ),
        ),
      const SizedBox(width: 5),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 220),
        child: Text(
          label,
          softWrap: true,
          style: const TextStyle(color: AppColors.muted, fontSize: 10),
        ),
      ),
    ],
  );
}

class _DecisionBoundaryPainter extends CustomPainter {
  final List<List<int>> values;
  final List<Ml11Sample> samples;
  final Ml11PlotBounds bounds;
  final List<double>? weights;

  const _DecisionBoundaryPainter({
    required this.values,
    required this.samples,
    required this.bounds,
    this.weights,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const viewWidth = 360.0;
    const viewHeight = 278.0;
    const left = 28.0;
    const top = 14.0;
    const plotWidth = 316.0;
    const plotHeight = 224.0;
    final sx = size.width / viewWidth;
    final sy = size.height / viewHeight;
    final cellWidth = plotWidth / ml11GridColumns;
    final cellHeight = plotHeight / ml11GridRows;

    for (var row = 0; row < values.length; row++) {
      for (var column = 0; column < values[row].length; column++) {
        canvas.drawRect(
          Rect.fromLTWH(
            (left + column * cellWidth) * sx,
            (top + row * cellHeight) * sy,
            (cellWidth + 0.25) * sx,
            (cellHeight + 0.25) * sy,
          ),
          Paint()
            ..color = values[row][column] == 1
                ? const Color(0xFFF5E4DF)
                : const Color(0xFFE4EDF2),
        );
      }
    }

    final weightById = weights == null
        ? null
        : {
            for (var index = 0; index < samples.length; index++)
              samples[index].id: weights![index],
          };
    final maxWeight = weights == null
        ? 1.0
        : weights!.fold<double>(1e-12, math.max);
    for (final sample in samples) {
      final x =
          left +
          ((sample.features[0] - bounds.xMin) / (bounds.xMax - bounds.xMin)) *
              plotWidth;
      final y =
          top +
          ((bounds.yMax - sample.features[1]) / (bounds.yMax - bounds.yMin)) *
              plotHeight;
      final weight = weightById?[sample.id];
      final radius = weight == null
          ? 3.1
          : 2.2 + 4.1 * math.sqrt(weight / maxWeight);
      canvas.drawCircle(
        Offset(x * sx, y * sy),
        radius * sx,
        Paint()
          ..color = sample.label == 1
              ? const Color(0xFFB9583E)
              : const Color(0xFF376F8D),
      );
      canvas.drawCircle(
        Offset(x * sx, y * sy),
        radius * sx,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8,
      );
    }
    canvas.drawRect(
      Rect.fromLTWH(left * sx, top * sy, plotWidth * sx, plotHeight * sy),
      Paint()
        ..color = AppColors.line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    _drawLabel(
      canvas,
      bounds.xMin.toStringAsFixed(1),
      Offset(left * sx, 257 * sy),
    );
    _drawLabel(
      canvas,
      bounds.xMax.toStringAsFixed(1),
      Offset((left + plotWidth) * sx, 257 * sy),
      align: TextAlign.right,
    );
    _drawLabel(
      canvas,
      bounds.yMin.toStringAsFixed(1),
      Offset(12 * sx, (top + plotHeight) * sy),
      align: TextAlign.right,
    );
    _drawLabel(
      canvas,
      bounds.yMax.toStringAsFixed(1),
      Offset(12 * sx, (top + 4) * sy),
      align: TextAlign.right,
    );
    _drawLabel(
      canvas,
      'x₁',
      Offset((left + plotWidth) * sx, 274 * sy),
      align: TextAlign.right,
    );
    _drawLabel(canvas, 'x₂', Offset(7 * sx, (top + 2) * sy));
  }

  @override
  bool shouldRepaint(covariant _DecisionBoundaryPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.samples != samples ||
      oldDelegate.bounds != bounds ||
      oldDelegate.weights != weights;
}

class _TreeNodeSummary extends StatelessWidget {
  final Ml11TreeNode node;
  final int depth;

  const _TreeNodeSummary({required this.node, this.depth = 0});

  @override
  Widget build(BuildContext context) {
    final leaf = node.isLeaf;
    final split = node.feature == null || node.threshold == null
        ? 'Leaf'
        : 'x${node.feature! + 1} ≤ ${node.threshold!.toStringAsFixed(2)}?';
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: leaf ? const Color(0xFFF0F5F6) : const Color(0xFFF7EEE9),
            border: Border.all(
              color: leaf ? const Color(0xFFC9D8DE) : AppColors.line,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              Text(
                leaf ? 'Class ${node.probability >= 0.5 ? 1 : 0}' : split,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                'n=${node.sampleCount} · P(class 1) ${node.probability.toStringAsFixed(2)}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, fontSize: 8),
              ),
            ],
          ),
        ),
        if (!leaf && depth >= 2)
          const Text(
            'deeper split omitted',
            style: TextStyle(color: AppColors.muted, fontSize: 8),
          )
        else if (!leaf)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  children: [
                    const Text(
                      'Yes · left',
                      style: TextStyle(color: AppColors.muted, fontSize: 8),
                    ),
                    _TreeNodeSummary(node: node.left!, depth: depth + 1),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Column(
                  children: [
                    const Text(
                      'No · right',
                      style: TextStyle(color: AppColors.muted, fontSize: 8),
                    ),
                    _TreeNodeSummary(node: node.right!, depth: depth + 1),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _AdaWeightRow extends StatelessWidget {
  final Ml11Sample sample;
  final double weight;
  final double maximumWeight;

  const _AdaWeightRow({
    required this.sample,
    required this.weight,
    required this.maximumWeight,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        SizedBox(
          width: 116,
          child: Text(
            'Point #${sample.id + 1} · class ${sample.label}',
            style: const TextStyle(color: AppColors.muted, fontSize: 9),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: (weight / maximumWeight).clamp(0, 1),
              minHeight: 6,
              backgroundColor: AppColors.line,
              color: const Color(0xFF3D7191),
            ),
          ),
        ),
        SizedBox(
          width: 48,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              '${(weight * 100).toStringAsFixed(2)}%',
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 9,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _ErrorComparisonPainter extends CustomPainter {
  final List<Ml11CurvePoint> curve;
  final int selectedStep;

  const _ErrorComparisonPainter({
    required this.curve,
    required this.selectedStep,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const designWidth = 660.0;
    const designHeight = 250.0;
    const left = 54.0;
    const top = 18.0;
    const right = 18.0;
    const bottom = 40.0;
    final sx = size.width / designWidth;
    final sy = size.height / designHeight;
    final plotWidth = designWidth - left - right;
    final plotHeight = designHeight - top - bottom;
    final maxStep = math.max(1, curve.last.step);
    double x(int step) => (left + (step / maxStep) * plotWidth) * sx;
    double y(double error) => (top + error * plotHeight) * sy;

    for (final value in [0.0, 0.5, 1.0]) {
      final lineY = y(value);
      canvas.drawLine(
        Offset(left * sx, lineY),
        Offset((designWidth - right) * sx, lineY),
        Paint()
          ..color = AppColors.line
          ..strokeWidth = 1,
      );
      _drawLabel(
        canvas,
        '${(value * 100).round()}%',
        Offset((left - 8) * sx, lineY),
        align: TextAlign.right,
      );
    }

    for (final method in Ml11Method.values) {
      final color = _methodColor(method);
      final points = [
        for (final item in curve)
          Offset(x(item.step), y(1 - item.forMethod(method).test)),
      ];
      final paint = Paint()
        ..color = color
        ..strokeWidth = 2.6
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round;
      for (var index = 1; index < points.length; index++) {
        canvas.drawLine(points[index - 1], points[index], paint);
      }
      final selected = curve[selectedStep];
      canvas.drawCircle(
        Offset(x(selected.step), y(1 - selected.forMethod(method).test)),
        4.3 * sx,
        Paint()..color = color,
      );
      canvas.drawCircle(
        Offset(x(selected.step), y(1 - selected.forMethod(method).test)),
        4.3 * sx,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
    _drawLabel(
      canvas,
      'Learners added',
      Offset((left + plotWidth / 2) * sx, (designHeight - 3) * sy),
      align: TextAlign.center,
    );
    _drawLabel(
      canvas,
      'Held-out test error',
      Offset(11 * sx, (top + plotHeight / 2) * sy),
      align: TextAlign.center,
    );
  }

  @override
  bool shouldRepaint(covariant _ErrorComparisonPainter oldDelegate) =>
      oldDelegate.curve != curve || oldDelegate.selectedStep != selectedStep;
}

class _ResidualPainter extends CustomPainter {
  final List<double> values;
  final int selectedStep;

  const _ResidualPainter({required this.values, required this.selectedStep});

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    const designWidth = 360.0;
    const designHeight = 112.0;
    const left = 24.0;
    const top = 12.0;
    final sx = size.width / designWidth;
    final sy = size.height / designHeight;
    final plotWidth = designWidth - left - 12;
    final plotHeight = designHeight - top - 25;
    final maxStep = math.max(1, values.length - 1);
    final limit = math.max(
      0.55,
      values.fold<double>(0, (a, b) => math.max(a, b.abs())),
    );
    double x(int step) => (left + (step / maxStep) * plotWidth) * sx;
    double y(double residual) =>
        (top + ((limit - residual) / (2 * limit)) * plotHeight) * sy;

    canvas.drawLine(
      Offset(left * sx, y(0)),
      Offset((designWidth - 12) * sx, y(0)),
      Paint()
        ..color = AppColors.line
        ..strokeWidth = 1,
    );
    final paint = Paint()
      ..color = const Color(0xFFD18B42)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    for (var index = 1; index < values.length; index++) {
      canvas.drawLine(
        Offset(x(index - 1), y(values[index - 1])),
        Offset(x(index), y(values[index])),
        paint,
      );
    }
    for (var index = 0; index < values.length; index++) {
      canvas.drawCircle(
        Offset(x(index), y(values[index])),
        (index == selectedStep ? 4 : 2.5) * sx,
        Paint()..color = const Color(0xFFD18B42),
      );
    }
    _drawLabel(canvas, '0', Offset(left * sx, (designHeight - 3) * sy));
    _drawLabel(
      canvas,
      'learner step',
      Offset((designWidth - 12) * sx, (designHeight - 3) * sy),
      align: TextAlign.right,
    );
  }

  @override
  bool shouldRepaint(covariant _ResidualPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.selectedStep != selectedStep;
}

void _drawLabel(
  Canvas canvas,
  String text,
  Offset position, {
  TextAlign align = TextAlign.left,
}) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: const TextStyle(color: AppColors.muted, fontSize: 8),
    ),
    textAlign: align,
    textDirection: TextDirection.ltr,
  )..layout();
  final offset = switch (align) {
    TextAlign.right => position - Offset(painter.width, painter.height / 2),
    TextAlign.center =>
      position - Offset(painter.width / 2, painter.height / 2),
    _ => position - Offset(0, painter.height / 2),
  };
  painter.paint(canvas, offset);
}
