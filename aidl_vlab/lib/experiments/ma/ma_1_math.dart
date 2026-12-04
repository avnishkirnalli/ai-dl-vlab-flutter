import 'dart:math' as math;

/// Immutable 2x2 matrix [[a, b], [c, d]].
class Matrix2x2 {
  final double a;
  final double b;
  final double c;
  final double d;

  const Matrix2x2(this.a, this.b, this.c, this.d);

  static const Matrix2x2 identity = Matrix2x2(1, 0, 0, 1);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Matrix2x2 &&
          a == other.a &&
          b == other.b &&
          c == other.c &&
          d == other.d;

  @override
  int get hashCode => Object.hash(a, b, c, d);

  @override
  String toString() => '[[$a, $b], [$c, $d]]';
}

/// 2D vector (x, y).
class Vec2 {
  final double x;
  final double y;

  const Vec2(this.x, this.y);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Vec2 && x == other.x && y == other.y;

  @override
  int get hashCode => Object.hash(x, y);

  @override
  String toString() => '($x, $y)';
}

enum MatrixOrientation { preserved, reversed, collapsed }

class EigenvaluesPreview {
  final double sum;
  final double product;
  final bool hasRealEigenvalues;
  final double? lambda1;
  final double? lambda2;

  const EigenvaluesPreview({
    required this.sum,
    required this.product,
    required this.hasRealEigenvalues,
    this.lambda1,
    this.lambda2,
  });
}

class MatrixProperties {
  final double det;
  final double absDet;
  final double trace;
  final bool isInvertible;
  final Matrix2x2? inverse;
  final MatrixOrientation orientation;
  final EigenvaluesPreview eigenvaluesPreview;

  const MatrixProperties({
    required this.det,
    required this.absDet,
    required this.trace,
    required this.isInvertible,
    required this.inverse,
    required this.orientation,
    required this.eigenvaluesPreview,
  });
}

class Ma1Preset {
  final String id;
  final String label;
  final Matrix2x2 matrix;
  final String hint;

  const Ma1Preset({
    required this.id,
    required this.label,
    required this.matrix,
    required this.hint,
  });
}

const List<Ma1Preset> ma1Presets = [
  Ma1Preset(
    id: 'worked_strang',
    label: 'A = [2 1; 0 1] (Start here - Strang Worked Example)',
    matrix: Matrix2x2(2, 1, 0, 1),
    hint:
        'From Strang: e1 lands at (2, 0) and e2 lands at (1, 1). Unit square becomes a parallelogram of area 2. det(A) = 2, tr(A) = 3.',
  ),
  Ma1Preset(
    id: 'shear',
    label: 'A = [1 1; 0 1] (Horizontal Shear)',
    matrix: Matrix2x2(1, 1, 0, 1),
    hint:
        'Slants the unit square into a parallelogram without changing its height or base. det(A) = 1, so area is unchanged.',
  ),
  Ma1Preset(
    id: 'rotation90',
    label: 'A = [0 -1; 1 0] (90 deg Rotation)',
    matrix: Matrix2x2(0, -1, 1, 0),
    hint:
        'Rotates the entire plane 90 deg counterclockwise about origin. det(A) = 1 (area unchanged), tr(A) = 0. Notice AB != BA when composed with shear!',
  ),
  Ma1Preset(
    id: 'scaling',
    label: 'A = [1.5 0; 0 0.8] (Non-Uniform Scaling)',
    matrix: Matrix2x2(1.5, 0, 0, 0.8),
    hint:
        'Stretches horizontally by 1.5 and compresses vertically by 0.8. det(A) = 1.2, so all areas grow by 20%.',
  ),
  Ma1Preset(
    id: 'reflection_x',
    label: 'A = [1 0; 0 -1] (Reflection across X-Axis)',
    matrix: Matrix2x2(1, 0, 0, -1),
    hint:
        'Flips the plane across the x-axis. det(A) = -1. The negative sign means spatial orientation is reversed (clockwise becomes counterclockwise).',
  ),
  Ma1Preset(
    id: 'collapse',
    label: 'A = [1 1; 1 1] (Singular Matrix: Det = 0 Collapse)',
    matrix: Matrix2x2(1, 1, 1, 1),
    hint:
        'det(A) = 0! The 2D plane collapses onto a single line (x = y). No inverse exists because 2D information has been flattened into 1D.',
  ),
  Ma1Preset(
    id: 'identity',
    label: 'A = [1 0; 0 1] (Identity: No Change)',
    matrix: Matrix2x2(1, 0, 0, 1),
    hint:
        'Leaves every point and basis vector unchanged: e1 stays at (1, 0) and e2 stays at (0, 1). det(A) = 1, tr(A) = 2.',
  ),
];

/// Apply 2x2 matrix to vector: Av = (a*x + b*y, c*x + d*y).
Vec2 transformVector(Matrix2x2 m, Vec2 v) =>
    Vec2(m.a * v.x + m.b * v.y, m.c * v.x + m.d * v.y);

/// Multiply two 2x2 matrices: C = A * B.
Matrix2x2 multiplyMatrices(Matrix2x2 a, Matrix2x2 b) => Matrix2x2(
      a.a * b.a + a.b * b.c,
      a.a * b.b + a.b * b.d,
      a.c * b.a + a.d * b.c,
      a.c * b.b + a.d * b.d,
    );

/// Determinant: det(A) = ad - bc.
double calculateDeterminant(Matrix2x2 m) {
  final det = m.a * m.d - m.b * m.c;
  return det.abs() < 1e-10 ? 0.0 : det;
}

/// Trace: tr(A) = a + d.
double calculateTrace(Matrix2x2 m) => m.a + m.d;

/// Inverse: A^-1 = 1/(ad - bc) * [[d, -b], [-c, a]].
Matrix2x2? calculateInverse(Matrix2x2 m) {
  final det = calculateDeterminant(m);
  if (det.abs() < 1e-9) return null;
  final invDet = 1.0 / det;
  return Matrix2x2(
    m.d * invDet,
    -m.b * invDet,
    -m.c * invDet,
    m.a * invDet,
  );
}

/// Get matrix properties (det, trace, eigenvalues, invertibility).
MatrixProperties getMatrixProperties(Matrix2x2 m) {
  final det = calculateDeterminant(m);
  final absDet = det.abs();
  final trace = calculateTrace(m);
  final inverse = calculateInverse(m);
  final isInvertible = inverse != null;

  final MatrixOrientation orientation;
  if (det == 0) {
    orientation = MatrixOrientation.collapsed;
  } else if (det < 0) {
    orientation = MatrixOrientation.reversed;
  } else {
    orientation = MatrixOrientation.preserved;
  }

  final discriminant = trace * trace - 4 * det;
  final hasRealEigenvalues = discriminant >= -1e-10;
  double? lambda1;
  double? lambda2;
  if (hasRealEigenvalues) {
    final sqrtDisc = math.sqrt(math.max(0.0, discriminant));
    lambda1 = (trace + sqrtDisc) / 2.0;
    lambda2 = (trace - sqrtDisc) / 2.0;
  }

  return MatrixProperties(
    det: det,
    absDet: absDet,
    trace: trace,
    isInvertible: isInvertible,
    inverse: inverse,
    orientation: orientation,
    eigenvaluesPreview: EigenvaluesPreview(
      sum: trace,
      product: det,
      hasRealEigenvalues: hasRealEigenvalues,
      lambda1: lambda1,
      lambda2: lambda2,
    ),
  );
}

/// Linear interpolation from identity to target matrix for animation.
Matrix2x2 interpolateMatrix(Matrix2x2 target, double t) => Matrix2x2(
      1.0 + (target.a - 1.0) * t,
      target.b * t,
      target.c * t,
      1.0 + (target.d - 1.0) * t,
    );

/// Preset matrices matching the website's `getPresetMatrix`.
Matrix2x2 getPresetMatrix(
  String type, {
  double sx = 1.5,
  double sy = 0.8,
  double angleDeg = 45,
  double k = 1,
}) {
  switch (type) {
    case 'identity':
      return Matrix2x2.identity;
    case 'scaling':
      return Matrix2x2(sx, 0, 0, sy);
    case 'rotation':
      final rad = angleDeg * math.pi / 180.0;
      final cos = math.cos(rad);
      final sin = math.sin(rad);
      return Matrix2x2(
        roundNum(cos, 4),
        roundNum(-sin, 4),
        roundNum(sin, 4),
        roundNum(cos, 4),
      );
    case 'shear':
      return Matrix2x2(1, k, 0, 1);
    case 'reflection_x':
      return const Matrix2x2(1, 0, 0, -1);
    case 'reflection_y':
      return const Matrix2x2(-1, 0, 0, 1);
    case 'collapse':
      return const Matrix2x2(1, 1, 1, 1);
    case 'worked_strang':
      return const Matrix2x2(2, 1, 0, 1);
    default:
      return Matrix2x2.identity;
  }
}

/// Round [value] to [decimals] decimal places, normalizing near-zero to 0.
double roundNum(double value, [int decimals = 2]) {
  if (value.abs() < 1e-9) return 0.0;
  final factor = math.pow(10, decimals).toDouble();
  final r = (value * factor).round() / factor;
  return r == 0 ? 0.0 : r;
}

/// Compact string formatting for numbers in UI readouts.
String fmtNum(double value, [int decimals = 2]) {
  final r = roundNum(value, decimals);
  if (r == r.roundToDouble()) {
    return r.toInt().toString();
  }
  return r.toStringAsFixed(decimals).replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
}
