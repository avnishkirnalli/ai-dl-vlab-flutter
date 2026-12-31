import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'ma_1_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Ma1Simulation();

/// MA-1 — Independent experiment unit.
const Experiment ma1Experiment = Experiment(

  id: 1,
  code: 'MA-1',
  stage: StageId.ma,
  simStatus: SimStatus.live,
  slug: 'ma-1-linear-algebra-visualizer',
  title: 'Linear Algebra Visualizer',
  tagline: 'Transform 2D space with 2x2 matrices',
  level: 'Beginner',
  topic: 'Mathematics',
  minutes: 20,
  icon: Icons.grid_4x4_rounded,
  gradient: [Color(0xFF1E88E5), Color(0xFF0D47A1)],
  aim: 'Visualize 2x2 matrix transformations on 2D basis vectors, area scaling (determinant), invertibility, and non-commutative composition AB vs BA.',
  outcomes: [
    'Interpret columns of a 2x2 matrix as transformed basis vectors e1\' and e2\'',
    'Relate det(A) to signed area scaling, orientation flip, and singularity',
    'Verify empirically why matrix multiplication AB != BA in general',
  ],
  prerequisites: [],
  unlocks: ['MA-4', 'ST-9', 'SC-1', 'SC-3', 'SC-5', 'DL-4', 'DL-7'],
  glossary: [
    GlossaryTerm('Basis Vector', 'Unit vector along a coordinate axis (e1=(1,0), e2=(0,1)) whose transformed images define the matrix columns.'),
    GlossaryTerm('Determinant', 'ad - bc for a 2x2 matrix; gives signed area scaling factor and equals 0 when space collapses.'),
    GlossaryTerm('Linear Transformation', 'Map T(u+cv)=T(u)+cT(v) preserving origin and straight lines, represented by matrix multiplication.'),
    GlossaryTerm('Singular Matrix', 'Matrix with determinant 0 that flattens 2D space onto a line or point and has no inverse.'),
  ],
  theory: [
    TheorySection(
      '1. Vectors and matrices',
      'A vector in the plane is an ordered pair v = (x, y). It can be read as a point, or as an arrow from the origin. In machine learning a data point with n features is a vector in n dimensions, and a data set of m points is an m × n matrix.\n\nIn plain words: A vector is just a list of numbers. Two numbers locate a spot on a page; ten numbers locate a spot in ten-dimensional space. A matrix is a spreadsheet: each row is one item and each column is one measurement.',
      diagramId: 'ma1-fig1',
    ),
    TheorySection(
      '2. A matrix is a transformation',
      'A 2×2 matrix A transforms every vector v into a new vector T(v) = Av. The transformation is linear: T(u + v) = T(u) + T(v) and T(cv) = cT(v). The key idea is that the columns of A are where the basis vectors land.\n\nBecause the grid is carried along with the basis vectors, a linear transformation keeps the origin fixed, maps straight lines to straight lines, and keeps parallel lines parallel and evenly spaced.',
      equation: 'e₁ = (1, 0) → Ae₁ = (a, c),   e₂ = (0, 1) → Ae₂ = (b, d)',
      equationCaption:
          'Av = x·(column 1) + y·(column 2). Example: [2 1; 0 1](3, 2) = 3(2,0) + 2(1,1) = (8, 2).',
      diagramId: 'ma1-fig2',
    ),
    TheorySection(
      '3. Standard transformations',
      '• Scaling [sx 0; 0 sy]: stretches horizontally by sx and vertically by sy.\n• Rotation [cos θ −sin θ; sin θ cos θ]: rotates about the origin; area unchanged.\n• Shear [1 k; 0 1]: slants the square into a parallelogram; area unchanged.\n• Reflection [1 0; 0 −1]: flips across the x-axis; orientation reverses.',
    ),
    TheorySection(
      '4. Determinant and trace',
      '• Determinant: the signed factor by which areas change. |det A| = 2 doubles area; negative flips orientation; 0 collapses the plane onto a line or point (no inverse).\n• Trace: the sum of the diagonal entries. Together, det A and tr A equal the product and sum of the eigenvalues (linking directly to MA-4).',
      equation: 'det A = ad − bc,   tr A = a + d',
      diagramId: 'ma1-fig4',
    ),
    TheorySection(
      '5. Composition and inverse',
      'Applying B first and then A gives the single matrix AB. Matrix multiplication is not commutative in general, so AB and BA usually differ. Determinants multiply: det(AB) = det(A)·det(B). The inverse undoes a transformation and exists only if det A ≠ 0.',
      equation: 'A⁻¹ = (1 / (ad − bc)) · [d  −b;  −c  a]',
      diagramId: 'ma1-fig6',
    ),
    TheorySection(
      'Assumptions and limitations',
      '• Only linear maps are shown. A translation (shift) is not linear because it moves the origin; neural network layers use Wx + b to add a shift.\n• The simulation uses 2×2 real matrices so the transformation can be drawn directly; the same rules hold in higher dimensions.',
    ),
    TheorySection(
      'Applications',
      '• Computer graphics: rotation, scaling and shearing of images and 3D models.\n• Machine learning: data matrices, PCA (ML-5), and neural network weight matrices (DL-2, DL-4, DL-5).',
    ),
    TheorySection(
      'Worked example',
      'Let A = [2 1; 0 1]. Then Ae₁ = (2, 0) and Ae₂ = (1, 1). The unit square becomes a parallelogram of area 2, matching det A = 2·1 − 1·0 = 2 and tr A = 3.\n\nOrder matters: shear A = [1 1; 0 1] and 90° rotation B = [0 −1; 1 0] give AB = [1 −1; 1 0] but BA = [0 −1; 1 1].',
    ),
  ],
  preTest: [
    Question(
      'In a 2x2 matrix A = [[a, b], [c, d]], what does the first column [a, c]^T represent geometrically?',
      [
        'The image of the standard basis vector e1 = (1, 0)',
        'The image of the standard basis vector e2 = (0, 1)',
        'The inverse of the matrix A',
        'The trace of the matrix A',
      ],
      0,
      'Multiplying A by e1 = (1, 0) extracts the first column [a, c]^T.',
    ),
    Question(
      'Which property MUST hold for a transformation T: R^2 -> R^2 to be linear?',
      [
        'Every point moves by the same distance',
        'The origin stays fixed and grid lines remain straight and parallel',
        'All areas must stay equal to 1',
        'The matrix must be symmetric',
      ],
      1,
      'Linear transformations preserve vector addition and scalar multiplication, keeping the origin at (0, 0) and lines straight and parallel.',
    ),
    Question(
      'What is the determinant of the 2x2 identity matrix I = [[1, 0], [0, 1]]?',
      ['0', '1', '2', '-1'],
      1,
      'det(I) = 1*1 - 0*0 = 1, meaning areas and orientation are unchanged.',
    ),
    Question(
      'If det(A) = 0 for a 2x2 matrix A, what happens to the unit square?',
      [
        'It rotates by 90 degrees counterclockwise',
        'It doubles in area',
        'It collapses onto a line or a single point (area 0)',
        'It reflects across the y-axis',
      ],
      2,
      'When det(A) = 0, the columns are linearly dependent, so 2D space flattens to 1D or 0D and A is singular.',
    ),
    Question(
      'If you apply transformation B first and then transformation A to a vector v, which matrix product represents the combined map?',
      ['B * A', 'A * B', 'A + B', 'A^-1 * B'],
      1,
      'Function composition acts right-to-left: A(Bv) = (AB)v.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Select the Strang Worked Example preset A = [2 1; 0 1] in Single Matrix (A) mode and press Play.',
      'Space animates smoothly from I to A, sending e1\' to (2, 0) and e2\' to (1, 1) with det(A) = 2 and tr(A) = 3.',
    ),
    ProcedureStep(
      'Drag the blue (e1\') or purple (e2\') vector arrowheads directly on the canvas (toggle Snap 0.5 if desired).',
      'Matrix A entries, the transformed grid, det(A), tr(A), and the Mapping Table update in real time.',
    ),
    ProcedureStep(
      'Choose the Reflection across X-Axis preset [1 0; 0 -1] and then the Singular Collapse preset [1 1; 1 1].',
      'Reflection shows det(A) = -1 (red parallelogram, Reversed orientation); Collapse shows det(A) = 0 and Invertible: No.',
    ),
    ProcedureStep(
      'Enable Test Vector v, set (vx, vy) = (1, 1), and compare Av on the canvas and in the Mapping Table.',
      'Av matches x*(Col 1) + y*(Col 2), confirming linearity visually and numerically.',
    ),
    ProcedureStep(
      'Switch to Composition (AB vs BA) mode with A = [1 1; 0 1] (Shear) and B = [0 -1; 1 0] (90 deg Rotation), then toggle View AB vs View BA.',
      'AB = [1 -1; 1 0] differs visibly from BA = [0 -1; 1 1], proving matrix multiplication is non-commutative.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'For A = [[2, 1], [0, 1]], where does the unit square land and what is its new area?',
      [
        'A parallelogram spanned by (2, 0) and (1, 1) with area 2',
        'A square of side length 2 with area 4',
        'A line segment of area 0',
        'A parallelogram spanned by (2, 1) and (0, 1) with area 3',
      ],
      0,
      'Column 1 is Ae1 = (2, 0), Column 2 is Ae2 = (1, 1), and |det(A)| = |2*1 - 1*0| = 2.',
    ),
    Question(
      'What does a negative determinant (det(A) < 0) signify geometrically in 2D?',
      [
        'The transformation has no inverse',
        'The transformation shrinks all vectors to zero',
        'Spatial orientation is reversed (flipped like a mirror)',
        'The matrix must be a pure rotation',
      ],
      2,
      'A negative determinant flips the relative orientation of e1\' and e2\' (counterclockwise becomes clockwise).',
    ),
    Question(
      'Which matrix corresponds to a horizontal shear by factor k?',
      [
        '[[k, 0], [0, k]]',
        '[[1, k], [0, 1]]',
        '[[1, 0], [k, 1]]',
        '[[0, -k], [k, 0]]',
      ],
      1,
      'A horizontal shear keeps e1=(1,0) fixed and shifts e2=(0,1) to (k,1), giving [[1, k], [0, 1]] with det = 1.',
    ),
    Question(
      'Given A = [[1.5, 0], [0, 0.8]], what are det(A) and tr(A)?',
      [
        'det(A) = 1.2, tr(A) = 2.3',
        'det(A) = 2.3, tr(A) = 1.2',
        'det(A) = 0.7, tr(A) = 1.2',
        'det(A) = 1.2, tr(A) = 0',
      ],
      0,
      'det(A) = 1.5 * 0.8 - 0 = 1.2, and tr(A) = 1.5 + 0.8 = 2.3.',
    ),
    Question(
      'Why does A = [[1, 1], [1, 1]] have no matrix inverse?',
      [
        'Its trace is zero',
        'Its entries are all positive',
        'Its determinant is 0, collapsing 2D space onto the line x = y',
        'It is a rotation matrix',
      ],
      2,
      'Multiple distinct 2D points map to the same point on y = x, so the transformation cannot be uniquely undone.',
    ),
    Question(
      'Let A = [[1, 1], [0, 1]] and B = [[0, -1], [1, 0]]. What is the product AB?',
      [
        '[[0, -1], [1, 1]]',
        '[[1, -1], [1, 0]]',
        '[[1, 1], [-1, 0]]',
        '[[0, 1], [1, -1]]',
      ],
      1,
      'AB = [[1*0 + 1*1, 1*(-1) + 1*0], [0*0 + 1*1, 0*(-1) + 1*0]] = [[1, -1], [1, 0]].',
    ),
    Question(
      'For any two 2x2 matrices A and B, how does det(AB) relate to det(A) and det(B)?',
      [
        'det(AB) = det(A) + det(B)',
        'det(AB) = det(A) * det(B)',
        'det(AB) = det(A) - det(B)',
        'det(AB) is unrelated to det(A) and det(B)',
      ],
      1,
      'Area scaling factors multiply under composition: det(AB) = det(A) * det(B) = det(BA).',
    ),
    Question(
      'If a 2x2 matrix has tr(A) = 5 and det(A) = 6, what are its eigenvalues?',
      ['1 and 6', '2 and 3', '-2 and -3', '5 and 6'],
      1,
      'lambda1 + lambda2 = tr(A) = 5 and lambda1 * lambda2 = det(A) = 6, which gives 2 and 3.',
    ),
    Question(
      'For a 90 degree counterclockwise rotation R = [[0, -1], [1, 0]], why are there no real eigenvalues?',
      [
        'det(R) = 0',
        'No non-zero vector stays on its own span after a 90 degree rotation',
        'The trace is 2',
        'The matrix is singular',
      ],
      1,
      'Every non-zero vector changes direction by 90 degrees, and discriminant tr^2 - 4*det = 0 - 4 = -4 < 0.',
    ),
    Question(
      'If Ae1 = (3, 1) and Ae2 = (-1, 2), what is Av for v = (2, -1)?',
      ['(7, 0)', '(5, 4)', '(2, 3)', '(6, -2)'],
      0,
      'By linearity, Av = 2*(3, 1) + (-1)*(-1, 2) = (6 + 1, 2 - 2) = (7, 0).',
    ),
  ],
  references: [
    Reference(
      'Introduction to Linear Algebra (5th ed.)',
      'Gilbert Strang — Wellesley-Cambridge Press',
    ),
    Reference(
      'Essence of Linear Algebra (Chapters 1-4)',
      '3Blue1Brown — Linear Transformations, Matrices & Determinants',
    ),
    Reference(
      'Linear Algebra Done Right',
      'Sheldon Axler — Springer',
    ),
  ],
);
