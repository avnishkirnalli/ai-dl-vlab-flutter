import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'ma_4_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Ma4Simulation();

/// MA-4 — Independent experiment unit.
const Experiment ma4Experiment = Experiment(

  id: 4,
  code: 'MA-4',
  stage: StageId.ma,
  simStatus: SimStatus.live,
  slug: 'ma-4-eigenvalues-and-eigenvectors',
  title: 'Eigenvalues and Eigenvectors',
  tagline: 'Align v with Av to uncover invariant axes',
  level: 'Intermediate',
  topic: 'Mathematics',
  minutes: 20,
  icon: Icons.straighten_rounded,
  gradient: [Color(0xFF3949AB), Color(0xFF1A237E)],
  aim: 'Discover real eigenvectors and eigenvalues of 2x2 matrices by rotating a test vector v until it aligns with Av.',
  outcomes: [
    'Identify eigenvector directions where Av is parallel to v',
    'Compute eigenvalues from trace, determinant, and characteristic discriminant',
    'Distinguish symmetric matrices (real orthogonal eigenbases) from pure rotations',
  ],
  prerequisites: ['MA-1'],
  unlocks: ['MA-6', 'ST-9', 'ML-3'],
  glossary: [
    GlossaryTerm('Eigenvector', 'Non-zero vector v whose direction stays unchanged (up to sign) under A: Av = lambda*v.'),
    GlossaryTerm('Eigenvalue', 'Scalar factor lambda by which an eigenvector is stretched or flipped by A.'),
    GlossaryTerm('Characteristic Discriminant', 'tr(A)^2 - 4*det(A); determines whether real eigenvalues are distinct, repeated, or complex.'),
    GlossaryTerm('Symmetric Matrix', 'Matrix equal to its transpose (b = c in 2x2), guaranteed to have real eigenvalues.'),
  ],
  theory: [
    TheorySection(
      'Invariant Directions: Av = lambda * v',
      'Most vectors change both length and direction when multiplied by a matrix A. A non-zero vector v is an eigenvector of A if Av stays on the exact same line as v, scaled by a scalar eigenvalue lambda.',
      equation: 'Av = lambda * v   <=>   (A - lambda * I)v = 0',
      equationCaption:
          'lambda > 0 stretches along v; lambda < 0 reverses direction; lambda = 0 collapses v to the origin.',
    ),
    TheorySection(
      'Characteristic Polynomial for 2x2 Matrices',
      'Non-zero solutions exist when det(A - lambda*I) = 0. Expanding gives a quadratic equation whose coefficients depend only on tr(A) = a + d and det(A) = ad - bc.',
      equation: 'lambda^2 - tr(A)*lambda + det(A) = 0',
      equationCaption:
          'Discriminant Delta = tr(A)^2 - 4*det(A): Delta > 0 gives 2 real eigenvalues, Delta = 0 repeated, Delta < 0 complex.',
    ),
    TheorySection(
      'Symmetric Matrices and Spectral Theorem',
      'If A is symmetric (b = c in 2x2), its discriminant (a - d)^2 + 4b^2 >= 0 is always non-negative, guaranteeing real eigenvalues and orthogonal eigenvectors for distinct eigenvalues — the foundation of PCA.',
      equation: 'A = A^T  =>  Delta = (a - d)^2 + 4b^2 >= 0',
      equationCaption:
          'Example: [[2, 1], [1, 3]] has tr = 5, det = 5, and orthogonal eigen-axes.',
    ),
  ],
  preTest: [
    Question(
      'What defines a non-zero vector v as an eigenvector of matrix A?',
      [
        'Av is always perpendicular to v',
        'Av = lambda * v for some scalar lambda (same line)',
        'Av has unit length 1',
        'A + v = 0',
      ],
      1,
      'An eigenvector\'s image Av lies on the same span as v, scaled by eigenvalue lambda.',
    ),
    Question(
      'For any 2x2 matrix A, what do lambda_1 + lambda_2 and lambda_1 * lambda_2 equal?',
      [
        'det(A) and tr(A)',
        'tr(A) and det(A)',
        'a + b and c + d',
        '0 and 1',
      ],
      1,
      'From lambda^2 - tr(A)*lambda + det(A) = 0, sum of roots is tr(A) and product of roots is det(A).',
    ),
    Question(
      'If an eigenvector v has eigenvalue lambda = -2, what happens to v under A?',
      [
        'It rotates by 90 degrees',
        'It reverses direction and doubles in length',
        'It shrinks to zero',
        'It stays unchanged',
      ],
      1,
      'Negative lambda flips the direction by 180 degrees while scaling magnitude by |lambda| = 2.',
    ),
    Question(
      'Which matrix is symmetric?',
      [
        '[[1, 2], [0, 3]]',
        '[[2, 1], [1, 3]]',
        '[[0, -1], [1, 0]]',
        '[[1, 1], [0, 1]]',
      ],
      1,
      'A 2x2 matrix [[a, b], [c, d]] is symmetric when b = c.',
    ),
    Question(
      'If det(A) = 0, what must be true about at least one eigenvalue of A?',
      [
        'At least one eigenvalue is 1',
        'At least one eigenvalue is 0',
        'All eigenvalues are complex',
        'The trace must be 0',
      ],
      1,
      'Since det(A) = lambda_1 * lambda_2 = 0, at least one eigenvalue must be zero.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Start with the Symmetric matrix preset [[2, 1], [1, 3]] and rotate the Angle slider (or tap the plane) until v aligns with Av.',
      'When v turns green, Av ~ lambda*v along one of the two orthogonal purple eigenvector lines.',
    ),
    ProcedureStep(
      'Select Diagonal scaling [[2, 0], [0, 0.5]] and test angles 0 deg and 90 deg.',
      'The coordinate axes are eigenvectors with eigenvalues lambda_1 = 2 and lambda_2 = 0.5.',
    ),
    ProcedureStep(
      'Select Reflection across x-axis [[1, 0], [0, -1]] and point v along the y-axis (90 deg).',
      'Av points straight down (-y), confirming an eigenvector with negative eigenvalue lambda = -1.',
    ),
    ProcedureStep(
      'Select Rotation by 90 deg [[0, -1], [1, 0]] and rotate v all the way around [-180, 180].',
      'No real eigenvector lines appear (Delta = -4 < 0), and Av always stays 90 deg ahead of v.',
    ),
    ProcedureStep(
      'Select Shear [[1, 1.5], [0, 1]] and Singular / projection-style [[1, 1], [0, 0]].',
      'Shear has a single repeated eigenvalue lambda = 1; Singular has det(A) = 0 and eigenvalues 1 and 0.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'For the diagonal matrix A = [[2, 0], [0, 0.5]], what are its eigenvalues and eigenvector directions?',
      [
        'lambda = 2 along x-axis, lambda = 0.5 along y-axis',
        'lambda = 2.5 along y = x only',
        'Complex eigenvalues with no real eigenvectors',
        'lambda = 1 along both axes',
      ],
      0,
      'Ae1 = 2*e1 and Ae2 = 0.5*e2, so the standard axes are eigenvectors with eigenvalues 2 and 0.5.',
    ),
    Question(
      'Why does a 90 degree rotation R = [[0, -1], [1, 0]] have no real eigenvectors?',
      [
        'Its determinant is 0',
        'Every non-zero vector rotates by 90 degrees, so Rv is never parallel to v',
        'Its trace is 2',
        'It is a symmetric matrix',
      ],
      1,
      'tr(R)^2 - 4*det(R) = 0 - 4 = -4 < 0, giving complex eigenvalues +/- i.',
    ),
    Question(
      'For the reflection matrix [[1, 0], [0, -1]], what is the eigenvalue for v = (0, 3)?',
      ['+1', '0', '-1', '-3'],
      2,
      'A*(0, 3) = (0, -3) = -1 * (0, 3), so lambda = -1.',
    ),
    Question(
      'Which property holds for every 2x2 real symmetric matrix [[a, b], [b, d]]?',
      [
        'It always has determinant 0',
        'Its eigenvalues are always real',
        'Its trace is always 0',
        'It can never be invertible',
      ],
      1,
      'The discriminant is (a - d)^2 + 4b^2 >= 0, which guarantees real eigenvalues.',
    ),
    Question(
      'For A = [[2, 1], [1, 3]], what are tr(A), det(A), and the product of its eigenvalues?',
      [
        'tr = 5, det = 5, product = 5',
        'tr = 5, det = 6, product = 6',
        'tr = 2, det = 5, product = 2',
        'tr = 6, det = 5, product = 5',
      ],
      0,
      'tr(A) = 2 + 3 = 5, det(A) = 2*3 - 1*1 = 5 = lambda_1 * lambda_2.',
    ),
    Question(
      'In the shear matrix [[1, 1.5], [0, 1]], how many linearly independent eigenvector directions exist?',
      ['0', '1 (along the x-axis)', '2 orthogonal directions', 'Infinitely many'],
      1,
      'Discriminant is 2^2 - 4*1 = 0 (repeated lambda = 1), and only multiples of (1, 0) stay fixed.',
    ),
    Question(
      'What happens when A is a scalar multiple of the identity, e.g., A = [[3, 0], [0, 3]]?',
      [
        'No vector is an eigenvector',
        'Only (1, 0) and (0, 1) are eigenvectors',
        'Every non-zero vector is an eigenvector with lambda = 3',
        'Its eigenvalues are 3 and -3',
      ],
      2,
      'Since Av = 3v for every v in R^2, every non-zero direction is an eigenvector.',
    ),
    Question(
      'For the projection-style singular matrix [[1, 1], [0, 0]], what are its eigenvalues?',
      ['1 and 1', '1 and 0', '0 and 0', '2 and -1'],
      1,
      'tr(A) = 1 and det(A) = 0, so lambda^2 - lambda = 0 gives lambda = 1 and lambda = 0.',
    ),
    Question(
      'Why are orthogonal eigenvectors of symmetric matrices important in PCA (Principal Component Analysis)?',
      [
        'They allow uncorrelated principal axes that capture variance independently',
        'They make the covariance matrix singular',
        'They force all eigenvalues to be negative',
        'They eliminate the need for matrix multiplication',
      ],
      0,
      'Orthogonal eigenvectors form perpendicular coordinate axes along which variance decomposes cleanly.',
    ),
    Question(
      'If v = (2, 1) and Av = (6, 3), is v an eigenvector of A and what is lambda?',
      [
        'No, because (6, 3) != (2, 1)',
        'Yes, with lambda = 3',
        'Yes, with lambda = 1/3',
        'Only if det(A) = 0',
      ],
      1,
      'Av = (6, 3) = 3 * (2, 1) = 3v, so v is an eigenvector with eigenvalue 3.',
    ),
  ],
  references: [
    Reference(
      'Introduction to Linear Algebra (5th ed., Ch. 6)',
      'Gilbert Strang — Wellesley-Cambridge Press',
    ),
    Reference(
      'Essence of Linear Algebra: Eigenvectors and Eigenvalues',
      '3Blue1Brown — Geometric Intuition',
    ),
    Reference(
      'Mathematics for Machine Learning (Ch. 4: Matrix Decompositions)',
      'Deisenroth, Faisal & Ong — Cambridge University Press',
    ),
  ],
);
