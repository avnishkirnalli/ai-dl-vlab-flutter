import 'dart:math' as math;

enum Ml6Method { mean, median, knn }

enum Ml6Mechanism { mcar, featureDependent }

typedef Ml6Random = double Function();

class Ml6Row {
  final int id;
  final double featureA;
  final double featureB;
  final double original;

  const Ml6Row({
    required this.id,
    required this.featureA,
    required this.featureB,
    required this.original,
  });
}

class Ml6MaskedRow {
  final Ml6Row row;
  final bool missing;

  const Ml6MaskedRow({required this.row, required this.missing});
}

class Ml6Imputation {
  final List<double> values;
  final double rmse;
  final double mae;

  const Ml6Imputation({
    required this.values,
    required this.rmse,
    required this.mae,
  });
}

class Ml6Imputations {
  final Map<Ml6Method, Ml6Imputation> byMethod;

  const Ml6Imputations(this.byMethod);

  Ml6Imputation operator [](Ml6Method method) => byMethod[method]!;
}

class Ml6Downstream {
  final double observedOnlyRmse;
  final double imputedRmse;

  const Ml6Downstream({
    required this.observedOnlyRmse,
    required this.imputedRmse,
  });
}

Ml6Random createMl6Random(int seed) {
  var state = seed & 0xffffffff;

  int imul(int first, int second) => (first * second) & 0xffffffff;

  return () {
    state = (state + 0x6d2b79f5) & 0xffffffff;
    var value = state;
    value = imul(value ^ (value >> 15), value | 1);
    value ^= (value + imul(value ^ (value >> 7), value | 61)) & 0xffffffff;
    return ((value ^ (value >> 14)) & 0xffffffff) / 4294967296.0;
  };
}

Ml6Random createMl6NormalRandom(Ml6Random random) {
  return () {
    final first = math.max(random(), 2.220446049250313e-16);
    final second = random();
    return math.sqrt(-2 * math.log(first)) * math.cos(2 * math.pi * second);
  };
}

List<Ml6Row> makeMl6Rows({Ml6Random? random}) {
  final normal = createMl6NormalRandom(random ?? createMl6Random(6117));
  return [
    for (var id = 0; id < 72; id++)
      () {
        final first = 5 + normal() * 1.6;
        final second = 5 + normal() * 1.25 + 0.55 * (first - 5);
        final score =
            (5 + 0.55 * (first - 5) + 0.4 * (second - 5) + normal() * 1.15)
                .clamp(0, 10)
                .toDouble();
        return Ml6Row(
          id: id,
          featureA: first,
          featureB: second,
          original: score,
        );
      }(),
  ];
}

Set<int> createMl6MissingMask(
  List<Ml6Row> rows,
  double missingPercent,
  Ml6Mechanism mechanism, {
  Ml6Random? random,
}) {
  final missingCount = (rows.length * missingPercent / 100).round();
  if (mechanism == Ml6Mechanism.featureDependent) {
    final ordered = List<Ml6Row>.of(rows)
      ..sort((first, second) {
        final byFeature = second.featureB.compareTo(first.featureB);
        return byFeature != 0 ? byFeature : first.id.compareTo(second.id);
      });
    return ordered.take(missingCount).map((row) => row.id).toSet();
  }

  final nextRandom = random ?? createMl6Random(619);
  final indices = rows.map((row) => row.id).toList();
  for (var index = indices.length - 1; index > 0; index--) {
    final swap = (nextRandom() * (index + 1)).floor();
    final current = indices[index];
    indices[index] = indices[swap];
    indices[swap] = current;
  }
  return indices.take(missingCount).toSet();
}

List<Ml6MaskedRow> maskMl6Rows(List<Ml6Row> rows, Set<int> missingIds) {
  return [
    for (final row in rows)
      Ml6MaskedRow(row: row, missing: missingIds.contains(row.id)),
  ];
}

double _meanMl6(List<double> values) {
  if (values.isEmpty) return 0;
  return values.reduce((sum, value) => sum + value) / values.length;
}

double _medianMl6(List<double> values) {
  if (values.isEmpty) return 0;
  final ordered = List<double>.of(values)..sort();
  final middle = ordered.length ~/ 2;
  return ordered.length.isEven
      ? (ordered[middle - 1] + ordered[middle]) / 2
      : ordered[middle];
}

double _knnMl6Estimate(Ml6Row row, List<Ml6Row> observed) {
  if (observed.isEmpty) return 0;
  final means = [
    _meanMl6(observed.map((item) => item.featureA).toList()),
    _meanMl6(observed.map((item) => item.featureB).toList()),
  ];
  final scales = [
    for (var feature = 0; feature < 2; feature++)
      () {
        final values = observed
            .map((item) => feature == 0 ? item.featureA : item.featureB)
            .toList();
        final center = means[feature];
        final scale = math.sqrt(
          _meanMl6([
            for (final value in values) (value - center) * (value - center),
          ]),
        );
        return scale == 0 ? 1.0 : scale;
      }(),
  ];
  final neighbors =
      [
        for (var index = 0; index < observed.length; index++)
          (
            row: observed[index],
            index: index,
            distance: math.sqrt(
              math.pow(
                    (observed[index].featureA - row.featureA) / scales[0],
                    2,
                  ) +
                  math.pow(
                    (observed[index].featureB - row.featureB) / scales[1],
                    2,
                  ),
            ),
          ),
      ]..sort((first, second) {
        final byDistance = first.distance.compareTo(second.distance);
        return byDistance != 0
            ? byDistance
            : first.row.id.compareTo(second.row.id);
      });
  final selected = neighbors
      .take(math.min(5, observed.length).toInt())
      .toList();
  final exact = selected.where((item) => item.distance < 1e-10).toList();
  final voters = exact.isNotEmpty ? exact : selected;
  return _meanMl6(voters.map((item) => item.row.original).toList());
}

Ml6Imputations calculateMl6Imputations(List<Ml6MaskedRow> rows) {
  final observed = rows
      .where((row) => !row.missing)
      .map((row) => row.row)
      .toList();
  final observedValues = observed.map((row) => row.original).toList();
  final average = _meanMl6(observedValues);
  final middle = _medianMl6(observedValues);
  final methods = <Ml6Method, double Function(Ml6Row)>{
    Ml6Method.mean: (_) => average,
    Ml6Method.median: (_) => middle,
    Ml6Method.knn: (row) => _knnMl6Estimate(row, observed),
  };
  final results = <Ml6Method, Ml6Imputation>{};

  for (final method in Ml6Method.values) {
    final values = [
      for (final row in rows)
        row.missing ? methods[method]!(row.row) : row.row.original,
    ];
    final errors = [
      for (var index = 0; index < rows.length; index++)
        if (rows[index].missing) values[index] - rows[index].row.original,
    ];
    final squaredMean = _meanMl6([for (final error in errors) error * error]);
    results[method] = Ml6Imputation(
      values: values,
      rmse: math.sqrt(squaredMean),
      mae: _meanMl6([for (final error in errors) error.abs()]),
    );
  }
  return Ml6Imputations(results);
}

class _Ml6TrainingValue {
  final Ml6Row row;
  final double value;
  final int index;

  const _Ml6TrainingValue({
    required this.row,
    required this.value,
    required this.index,
  });
}

double _knnMl6RegressionPrediction(
  List<_Ml6TrainingValue> training,
  Ml6Row query,
) {
  if (training.isEmpty) return 0;
  final means = [
    _meanMl6(training.map((item) => item.row.featureA).toList()),
    _meanMl6(training.map((item) => item.row.featureB).toList()),
  ];
  final scales = [
    for (var feature = 0; feature < 2; feature++)
      () {
        final values = training
            .map((item) => feature == 0 ? item.row.featureA : item.row.featureB)
            .toList();
        final center = means[feature];
        final scale = math.sqrt(
          _meanMl6([
            for (final value in values) (value - center) * (value - center),
          ]),
        );
        return scale == 0 ? 1.0 : scale;
      }(),
  ];
  final neighbors =
      [
        for (var index = 0; index < training.length; index++)
          (
            item: training[index],
            distance: math.sqrt(
              math.pow(
                    (training[index].row.featureA - query.featureA) / scales[0],
                    2,
                  ) +
                  math.pow(
                    (training[index].row.featureB - query.featureB) / scales[1],
                    2,
                  ),
            ),
          ),
      ]..sort((first, second) {
        final byDistance = first.distance.compareTo(second.distance);
        return byDistance != 0
            ? byDistance
            : first.item.index.compareTo(second.item.index);
      });
  final selected = neighbors
      .take(math.min(5, training.length).toInt())
      .toList();
  final exact = selected.where((item) => item.distance < 1e-10).toList();
  final voters = exact.isNotEmpty ? exact : selected;
  return _meanMl6(voters.map((item) => item.item.value).toList());
}

Ml6Downstream calculateMl6Downstream(
  List<Ml6Row> rows,
  Set<int> missingIds,
  Ml6Method method,
) {
  final trainingRows = rows
      .where((row) => row.id % 5 != 0)
      .map(
        (row) => Ml6MaskedRow(row: row, missing: missingIds.contains(row.id)),
      )
      .toList();
  final testRows = rows.where((row) => row.id % 5 == 0).toList();
  final trainingImputations = calculateMl6Imputations(trainingRows);
  final observed = <_Ml6TrainingValue>[
    for (var index = 0; index < trainingRows.length; index++)
      if (!trainingRows[index].missing)
        _Ml6TrainingValue(
          row: trainingRows[index].row,
          value: trainingRows[index].row.original,
          index: index,
        ),
  ];
  final filled = [
    for (var index = 0; index < trainingRows.length; index++)
      _Ml6TrainingValue(
        row: trainingRows[index].row,
        value: trainingImputations[method].values[index],
        index: index,
      ),
  ];

  double predictionRmse(List<_Ml6TrainingValue> training) {
    if (testRows.isEmpty) return 0;
    final errors = [
      for (final row in testRows)
        math
            .pow(_knnMl6RegressionPrediction(training, row) - row.original, 2)
            .toDouble(),
    ];
    return math.sqrt(_meanMl6(errors));
  }

  return Ml6Downstream(
    observedOnlyRmse: predictionRmse(observed),
    imputedRmse: predictionRmse(filled),
  );
}

List<int> histogramMl6Scores(List<double> values, {int binCount = 10}) {
  if (binCount < 1) {
    throw ArgumentError.value(binCount, 'binCount', 'Must be at least one.');
  }
  final counts = List<int>.filled(binCount, 0);
  for (final value in values) {
    final bin = math.min(binCount - 1, value.floor()).toInt();
    if (bin >= 0) counts[bin]++;
  }
  return counts;
}

String labelMl6Method(Ml6Method method) => switch (method) {
  Ml6Method.mean => 'Mean',
  Ml6Method.median => 'Median',
  Ml6Method.knn => 'K-nearest neighbors',
};

String formatMl6Score(double value) => value.toStringAsFixed(2);
