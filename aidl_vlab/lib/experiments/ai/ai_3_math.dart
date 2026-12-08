import 'dart:math' as math;

/// Validation error thrown when fuzzy parameters, breakpoints, or rules are invalid.
class FuzzyValidationException implements Exception {
  final String message;
  const FuzzyValidationException(this.message);

  @override
  String toString() => message;
}

typedef FuzzyUniverse = (double min, double max);

const FuzzyUniverse temperatureRange = (0.0, 40.0);
const FuzzyUniverse fanRange = (0.0, 100.0);

enum FuzzyShapeKind {
  triangle('Triangle'),
  trapezoid('Trapezoid');

  final String label;
  const FuzzyShapeKind(this.label);
}

/// Triangular (3 points) or trapezoidal (4 points) membership shape.
class FuzzyShape {
  final FuzzyShapeKind kind;
  final List<double> points;

  const FuzzyShape({
    required this.kind,
    required this.points,
  });

  FuzzyShape copyWith({
    FuzzyShapeKind? kind,
    List<double>? points,
  }) {
    return FuzzyShape(
      kind: kind ?? this.kind,
      points: points ?? List<double>.of(this.points),
    );
  }
}

/// Named linguistic membership term on an input or output universe.
class FuzzyMembership {
  final String id;
  final String label;
  final FuzzyShape shape;

  const FuzzyMembership({
    required this.id,
    required this.label,
    required this.shape,
  });

  FuzzyMembership copyWith({FuzzyShape? shape}) {
    return FuzzyMembership(
      id: id,
      label: label,
      shape: shape ?? this.shape,
    );
  }
}

/// Single antecedent clause referencing an input linguistic term.
class FuzzyPredicate {
  final String term;
  final bool negated;

  const FuzzyPredicate({
    required this.term,
    this.negated = false,
  });

  FuzzyPredicate copyWith({String? term, bool? negated}) {
    return FuzzyPredicate(
      term: term ?? this.term,
      negated: negated ?? this.negated,
    );
  }
}

enum FuzzyJoin {
  and('AND'),
  or('OR');

  final String label;
  const FuzzyJoin(this.label);
}

/// Mamdani IF-THEN rule.
class FuzzyRule {
  final int id;
  final List<FuzzyPredicate> when;
  final FuzzyJoin join;
  final String then;

  const FuzzyRule({
    required this.id,
    required this.when,
    required this.join,
    required this.then,
  });

  FuzzyRule copyWith({
    List<FuzzyPredicate>? when,
    FuzzyJoin? join,
    String? then,
  }) {
    return FuzzyRule(
      id: id,
      when: when ?? List<FuzzyPredicate>.of(this.when),
      join: join ?? this.join,
      then: then ?? this.then,
    );
  }
}

/// Complete fuzzy controller specification.
class FuzzyControllerConfig {
  final List<FuzzyMembership> input;
  final List<FuzzyMembership> output;
  final List<FuzzyRule> rules;

  const FuzzyControllerConfig({
    required this.input,
    required this.output,
    required this.rules,
  });

  FuzzyControllerConfig copyWith({
    List<FuzzyMembership>? input,
    List<FuzzyMembership>? output,
    List<FuzzyRule>? rules,
  }) {
    return FuzzyControllerConfig(
      input: input ?? this.input,
      output: output ?? this.output,
      rules: rules ?? this.rules,
    );
  }
}

/// Piecewise linear segment of a membership curve or clipped output envelope.
class FuzzyLine {
  final double x0;
  final double x1;
  final double y0;
  final double y1;

  const FuzzyLine({
    required this.x0,
    required this.x1,
    required this.y0,
    required this.y1,
  });
}

/// Firing outcome for a single Mamdani rule.
class FuzzyRuleFiring {
  final int id;
  final double strength;
  final String output;
  final List<FuzzyLine> clipped;

  const FuzzyRuleFiring({
    required this.id,
    required this.strength,
    required this.output,
    required this.clipped,
  });
}

/// Result of Mamdani inference and centroid defuzzification.
class FuzzyInferenceResult {
  final Map<String, double> degrees;
  final List<FuzzyRuleFiring> firing;
  final List<FuzzyLine> aggregate;
  final double area;
  final double moment;
  final double? centroid;

  const FuzzyInferenceResult({
    required this.degrees,
    required this.firing,
    required this.aggregate,
    required this.area,
    required this.moment,
    required this.centroid,
  });

  bool get hasOutput => centroid != null;
}

FuzzyControllerConfig defaultFuzzyController() {
  return const FuzzyControllerConfig(
    input: [
      FuzzyMembership(
        id: 'cold',
        label: 'Cold',
        shape: FuzzyShape(kind: FuzzyShapeKind.triangle, points: [0, 0, 20]),
      ),
      FuzzyMembership(
        id: 'warm',
        label: 'Warm',
        shape: FuzzyShape(kind: FuzzyShapeKind.triangle, points: [10, 20, 30]),
      ),
      FuzzyMembership(
        id: 'hot',
        label: 'Hot',
        shape: FuzzyShape(kind: FuzzyShapeKind.triangle, points: [20, 40, 40]),
      ),
    ],
    output: [
      FuzzyMembership(
        id: 'low',
        label: 'Low',
        shape: FuzzyShape(kind: FuzzyShapeKind.triangle, points: [0, 0, 50]),
      ),
      FuzzyMembership(
        id: 'medium',
        label: 'Medium',
        shape: FuzzyShape(kind: FuzzyShapeKind.triangle, points: [25, 50, 75]),
      ),
      FuzzyMembership(
        id: 'high',
        label: 'High',
        shape: FuzzyShape(kind: FuzzyShapeKind.triangle, points: [50, 100, 100]),
      ),
    ],
    rules: [
      FuzzyRule(
        id: 1,
        when: [FuzzyPredicate(term: 'cold')],
        join: FuzzyJoin.and,
        then: 'low',
      ),
      FuzzyRule(
        id: 2,
        when: [FuzzyPredicate(term: 'warm')],
        join: FuzzyJoin.and,
        then: 'medium',
      ),
      FuzzyRule(
        id: 3,
        when: [FuzzyPredicate(term: 'hot')],
        join: FuzzyJoin.and,
        then: 'high',
      ),
    ],
  );
}

double fuzzyAnd(List<double> values) => values.reduce(math.min);
double fuzzyOr(List<double> values) => values.reduce(math.max);
double fuzzyNot(double degree) => 1.0 - degree;

(double, double, double, double) _corners(FuzzyShape shape) {
  if (shape.kind == FuzzyShapeKind.trapezoid) {
    return (
      shape.points[0],
      shape.points[1],
      shape.points[2],
      shape.points[3],
    );
  }
  final a = shape.points[0];
  final b = shape.points[1];
  final c = shape.points[2];
  return (a, b, b, c);
}

/// Validates that [shape] has ascending finite breakpoints within [universe] and positive width.
void validateFuzzyShape(FuzzyShape shape, FuzzyUniverse universe) {
  final (minVal, maxVal) = universe;
  final pts = shape.points;
  final expectedLen = shape.kind == FuzzyShapeKind.triangle ? 3 : 4;
  if (pts.length != expectedLen) {
    throw const FuzzyValidationException(
      'Use finite, ascending breakpoints within the axis range.',
    );
  }
  for (var i = 0; i < pts.length; i++) {
    final x = pts[i];
    if (!x.isFinite || x < minVal || x > maxVal || (i > 0 && x < pts[i - 1])) {
      throw const FuzzyValidationException(
        'Use finite, ascending breakpoints within the axis range.',
      );
    }
  }
  if (pts.first == pts.last) {
    throw const FuzzyValidationException(
      'A membership set needs a positive width.',
    );
  }
}

/// Evaluates the degree of membership of crisp input [x] in [shape].
double fuzzyMembership(double x, FuzzyShape shape) {
  final (a, b, c, d) = _corners(shape);
  if (x < a || x > d) return 0.0;
  if (x >= b && x <= c) return 1.0;
  return x < b ? (x - a) / (b - a) : (d - x) / (d - c);
}

/// Returns the non-degenerate piecewise linear segments defining [shape].
List<FuzzyLine> membershipLines(FuzzyShape shape) {
  final (a, b, c, d) = _corners(shape);
  final candidates = [
    FuzzyLine(x0: a, x1: b, y0: 0, y1: 1),
    FuzzyLine(x0: b, x1: c, y0: 1, y1: 1),
    FuzzyLine(x0: c, x1: d, y0: 1, y1: 0),
  ];
  return [
    for (final line in candidates)
      if (line.x0 < line.x1) line,
  ];
}

double _lineHeight(FuzzyLine line, double x) {
  return line.y0 + (line.y1 - line.y0) * ((x - line.x0) / (line.x1 - line.x0));
}

/// Clips [shape] at Mamdani firing [strength].
List<FuzzyLine> clipFuzzyShape(FuzzyShape shape, double strength) {
  if (strength == 0.0) return const [];
  final result = <FuzzyLine>[];
  for (final line in membershipLines(shape)) {
    final x0 = line.x0;
    final x1 = line.x1;
    final y0 = line.y0;
    final y1 = line.y1;
    if (strength >= math.max(y0, y1)) {
      result.add(line);
    } else if (strength <= math.min(y0, y1)) {
      result.add(FuzzyLine(x0: x0, x1: x1, y0: strength, y1: strength));
    } else {
      final cut = x0 + (x1 - x0) * (strength - y0) / (y1 - y0);
      result.add(
        FuzzyLine(
          x0: x0,
          x1: cut,
          y0: math.min(y0, strength),
          y1: strength,
        ),
      );
      result.add(
        FuzzyLine(
          x0: cut,
          x1: x1,
          y0: strength,
          y1: math.min(y1, strength),
        ),
      );
    }
  }
  return result;
}

/// Computes the pointwise maximum (OR aggregation) envelope over [lines] across [universe].
List<FuzzyLine> upperEnvelope(List<FuzzyLine> lines, FuzzyUniverse universe) {
  final (uMin, uMax) = universe;
  final boundaries = <double>{
    uMin,
    uMax,
    for (final line in lines) ...[line.x0, line.x1],
  }.toList()..sort();

  final envelope = <FuzzyLine>[];
  for (var i = 1; i < boundaries.length; i++) {
    final start = boundaries[i - 1];
    final end = boundaries[i];
    final active = [
      for (final line in lines)
        if (line.x0 <= start && end <= line.x1) line,
    ];
    final splits = <double>{start, end};
    for (var a = 0; a < active.length; a++) {
      for (var b = a + 1; b < active.length; b++) {
        final lo = _lineHeight(active[a], start) - _lineHeight(active[b], start);
        final hi = _lineHeight(active[a], end) - _lineHeight(active[b], end);
        if (lo * hi < 0) {
          splits.add(start + (end - start) * lo / (lo - hi));
        }
      }
    }
    final xs = splits.toList()..sort();
    for (var j = 1; j < xs.length; j++) {
      final x0 = xs[j - 1];
      final x1 = xs[j];
      final mid = (x0 + x1) / 2;
      var best = FuzzyLine(x0: x0, x1: x1, y0: 0, y1: 0);
      for (final line in active) {
        if (_lineHeight(line, mid) > _lineHeight(best, mid)) {
          best = line;
        }
      }
      envelope.add(
        FuzzyLine(
          x0: x0,
          x1: x1,
          y0: _lineHeight(best, x0),
          y1: _lineHeight(best, x1),
        ),
      );
    }
  }
  return envelope;
}

/// Integrates exact trapezoidal area, first moment, and centroid of [lines].
({double area, double moment, double? centroid}) integrateFuzzy(
  List<FuzzyLine> lines,
) {
  var area = 0.0;
  var moment = 0.0;
  for (final line in lines) {
    final width = line.x1 - line.x0;
    final localArea = width * (line.y0 + line.y1) / 2;
    area += localArea;
    moment += line.x0 * localArea + width * width * (line.y0 + 2 * line.y1) / 6;
  }
  return (
    area: area,
    moment: moment,
    centroid: area > 0 ? moment / area : null,
  );
}

/// Runs full Mamdani fuzzification, rule firing, aggregation, and centroid defuzzification.
FuzzyInferenceResult inferFuzzy(
  double temperature,
  FuzzyControllerConfig config,
) {
  if (!temperature.isFinite ||
      temperature < temperatureRange.$1 ||
      temperature > temperatureRange.$2) {
    throw const FuzzyValidationException(
      'Temperature must be between 0 and 40 °C.',
    );
  }
  for (final term in config.input) {
    validateFuzzyShape(term.shape, temperatureRange);
  }
  for (final term in config.output) {
    validateFuzzyShape(term.shape, fanRange);
  }

  final degrees = <String, double>{
    for (final term in config.input)
      term.id: fuzzyMembership(temperature, term.shape),
  };
  final outputs = <String, FuzzyMembership>{
    for (final term in config.output) term.id: term,
  };
  final ruleIds = {for (final r in config.rules) r.id};
  if (degrees.length != config.input.length ||
      outputs.length != config.output.length ||
      ruleIds.length != config.rules.length) {
    throw const FuzzyValidationException(
      'Membership terms and rules need distinct IDs.',
    );
  }

  final firing = <FuzzyRuleFiring>[];
  for (final rule in config.rules) {
    final output = outputs[rule.then];
    if (output == null || rule.when.isEmpty) {
      throw FuzzyValidationException(
        'Rule ${rule.id} needs an antecedent, a valid operator and a fan-speed term.',
      );
    }
    final values = <double>[];
    for (final predicate in rule.when) {
      final value = degrees[predicate.term];
      if (value == null) {
        throw FuzzyValidationException(
          'Rule ${rule.id} refers to an unknown temperature term.',
        );
      }
      values.add(predicate.negated ? fuzzyNot(value) : value);
    }
    final strength = rule.join == FuzzyJoin.and
        ? fuzzyAnd(values)
        : fuzzyOr(values);
    firing.add(
      FuzzyRuleFiring(
        id: rule.id,
        strength: strength,
        output: rule.then,
        clipped: clipFuzzyShape(output.shape, strength),
      ),
    );
  }

  final allClipped = [
    for (final f in firing) ...f.clipped,
  ];
  final aggregate = upperEnvelope(allClipped, fanRange);
  final integral = integrateFuzzy(aggregate);
  return FuzzyInferenceResult(
    degrees: degrees,
    firing: firing,
    aggregate: aggregate,
    area: integral.area,
    moment: integral.moment,
    centroid: integral.centroid,
  );
}
