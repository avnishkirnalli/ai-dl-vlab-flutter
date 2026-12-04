import 'dart:math' as math;

class Matrix2 {
  final double a;
  final double b;
  final double c;
  final double d;

  const Matrix2(this.a, this.b, this.c, this.d);

  Matrix2 copyWith({double? a, double? b, double? c, double? d}) => Matrix2(
        a ?? this.a,
        b ?? this.b,
        c ?? this.c,
        d ?? this.d,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Matrix2 &&
          a == other.a &&
          b == other.b &&
          c == other.c &&
          d == other.d;

  @override
  int get hashCode => Object.hash(a, b, c, d);
}

class EigenVec2 {
  final double x;
  final double y;

  const EigenVec2(this.x, this.y);
}

class Eigenpair {
  final double value;
  final EigenVec2? vector;
  final int multiplicity;

  const Eigenpair({
    required this.value,
    required this.vector,
    required this.multiplicity,
  });
}

class EigenAnalysis {
  final double trace;
  final double determinant;
  final double discriminant;
  final bool real;
  final List<double> eigenvalues;
  final List<Eigenpair> pairs;
  final bool scalarMatrix;

  const EigenAnalysis({
    required this.trace,
    required this.determinant,
    required this.discriminant,
    required this.real,
    required this.eigenvalues,
    required this.pairs,
    required this.scalarMatrix,
  });
}

class EigenAlignment {
  final bool isEigenvector;
  final double? scalar;
  final double residual;
  final EigenVec2 transformed;

  const EigenAlignment({
    required this.isEigenvector,
    required this.scalar,
    required this.residual,
    required this.transformed,
  });
}

class Ma4Preset {
  final String id;
  final String label;
  final Matrix2 matrix;
  final String note;

  const Ma4Preset({
    required this.id,
    required this.label,
    required this.matrix,
    required this.note,
  });
}

const List<Ma4Preset> ma4Presets = [
  Ma4Preset(
    id: 'symmetric',
    label: 'Symmetric matrix (PCA-style axes)',
    matrix: Matrix2(2, 1, 1, 3),
    note:
        'A symmetric matrix has real eigenvalues and orthogonal eigenvector directions (for distinct eigenvalues).',
  ),
  Ma4Preset(
    id: 'diagonal',
    label: 'Diagonal scaling',
    matrix: Matrix2(2, 0, 0, 0.5),
    note: 'The coordinate axes are eigenvector directions, scaled by 2 and 0.5.',
  ),
  Ma4Preset(
    id: 'shear',
    label: 'Shear',
    matrix: Matrix2(1, 1.5, 0, 1),
    note:
        'This shear has a repeated eigenvalue and one independent eigenvector direction.',
  ),
  Ma4Preset(
    id: 'rotation',
    label: 'Rotation by 90 deg',
    matrix: Matrix2(0, -1, 1, 0),
    note:
        'A 90 deg rotation has no real eigenvector directions: every nonzero real vector changes direction.',
  ),
  Ma4Preset(
    id: 'reflection',
    label: 'Reflection across x-axis',
    matrix: Matrix2(1, 0, 0, -1),
    note:
        'Vectors on the axes are eigenvectors; the y-axis direction reverses sign.',
  ),
  Ma4Preset(
    id: 'collapse',
    label: 'Singular / projection-style',
    matrix: Matrix2(1, 1, 0, 0),
    note:
        'This transformation maps the plane onto a line and has determinant zero.',
  ),
];

const double _eps = 1e-10;

double _norm(EigenVec2 v) => math.sqrt(v.x * v.x + v.y * v.y);

double _dot(EigenVec2 u, EigenVec2 v) => u.x * v.x + u.y * v.y;

EigenVec2 multiplyVector(Matrix2 a, EigenVec2 v) =>
    EigenVec2(a.a * v.x + a.b * v.y, a.c * v.x + a.d * v.y);

EigenAnalysis analyseMatrix(Matrix2 a) {
  final trace = a.a + a.d;
  final determinant = a.a * a.d - a.b * a.c;
  final rawDisc = trace * trace - 4 * determinant;
  final scale = math.max(
    1.0,
    math.max((trace * trace).abs(), (4 * determinant).abs()),
  );
  final discriminant = rawDisc.abs() <= _eps * scale ? 0.0 : rawDisc;
  final real = discriminant >= 0;

  final List<double> eigenvalues;
  if (!real) {
    eigenvalues = const [];
  } else if (discriminant == 0) {
    eigenvalues = [trace / 2.0];
  } else {
    final sq = math.sqrt(discriminant);
    eigenvalues = [(trace + sq) / 2.0, (trace - sq) / 2.0]
      ..sort((x, y) => y.compareTo(x));
  }

  final scalarMatrix =
      a.b.abs() <= _eps && a.c.abs() <= _eps && (a.a - a.d).abs() <= _eps;
  final pairs = eigenvalues
      .map(
        (value) => Eigenpair(
          value: value,
          vector: eigenvectorFor(a, value),
          multiplicity: discriminant == 0 ? 2 : 1,
        ),
      )
      .toList();

  return EigenAnalysis(
    trace: trace,
    determinant: determinant,
    discriminant: discriminant,
    real: real,
    eigenvalues: eigenvalues,
    pairs: pairs,
    scalarMatrix: scalarMatrix,
  );
}

EigenVec2? eigenvectorFor(Matrix2 a, double lambda) {
  final r1 = EigenVec2(a.a - lambda, a.b);
  final r2 = EigenVec2(a.c, a.d - lambda);
  final n1 = _norm(r1);
  final n2 = _norm(r2);
  final row = n1 >= n2 ? r1 : r2;
  final maxCoord = [
    1.0,
    lambda.abs(),
    a.a.abs(),
    a.b.abs(),
    a.c.abs(),
    a.d.abs(),
  ].reduce(math.max);
  if (math.max(n1, n2) <= _eps * maxCoord) return null;

  final n = _norm(row);
  if (!n.isFinite || n <= _eps) return null;

  var v = EigenVec2(-row.y / n, row.x / n);
  final av = multiplyVector(a, v);
  final residual = _norm(EigenVec2(av.x - lambda * v.x, av.y - lambda * v.y));
  if (residual > 1e-6 * math.max(1.0, math.max(_norm(av), lambda.abs()))) {
    final alt = n1 >= n2 ? r2 : r1;
    final an = _norm(alt);
    if (an <= _eps) return null;
    v = EigenVec2(-alt.y / an, alt.x / an);
    final aAlt = multiplyVector(a, v);
    final altRes = _norm(
      EigenVec2(aAlt.x - lambda * v.x, aAlt.y - lambda * v.y),
    );
    if (altRes >
        1e-6 * math.max(1.0, math.max(_norm(aAlt), lambda.abs()))) {
      return null;
    }
  }

  if (v.x < -_eps || (v.x.abs() <= _eps && v.y < 0)) {
    v = EigenVec2(-v.x, -v.y);
  }
  return v;
}

EigenAlignment testEigenvector(
  Matrix2 a,
  EigenVec2 v, {
  double tolerance = 1e-3,
}) {
  final transformed = multiplyVector(a, v);
  final vNormSq = _dot(v, v);
  if (!vNormSq.isFinite || vNormSq <= _eps) {
    return EigenAlignment(
      isEigenvector: false,
      scalar: null,
      residual: double.infinity,
      transformed: transformed,
    );
  }
  final scalar = _dot(v, transformed) / vNormSq;
  final residual = _norm(
    EigenVec2(transformed.x - scalar * v.x, transformed.y - scalar * v.y),
  );
  final scale = math.max(
    1.0,
    math.max(_norm(transformed), scalar.abs() * math.sqrt(vNormSq)),
  );
  return EigenAlignment(
    isEigenvector: residual.isFinite && residual <= tolerance * scale,
    scalar: scalar.isFinite ? scalar : null,
    residual: residual,
    transformed: transformed,
  );
}

EigenVec2 normaliseVec(EigenVec2 v) {
  final n = _norm(v);
  return n <= _eps ? const EigenVec2(0, 0) : EigenVec2(v.x / n, v.y / n);
}

String formatEigenNum(double value, [int digits = 3]) {
  if (!value.isFinite) return '—';
  final clean = value.abs() < 0.5 * math.pow(10, -digits) ? 0.0 : value;
  if (clean == clean.roundToDouble()) return clean.toInt().toString();
  return clean
      .toStringAsFixed(digits)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
}

String determinantLabel(double det) {
  if (det.abs() <= _eps) return 'Singular (area collapses)';
  return det < 0 ? 'Orientation reverses' : 'Orientation preserved';
}
