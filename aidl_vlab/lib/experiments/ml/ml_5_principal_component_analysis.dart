import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'ml_5_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Ml5Simulation();

/// ML-5 — Principal Component Analysis.
const Experiment ml5Experiment = Experiment(
  id: 26,
  code: 'ML-5',
  stage: StageId.ml,
  simStatus: SimStatus.live,
  slug: 'ml-5-principal-component-analysis',
  title: 'Principal Component Analysis',
  tagline: 'Project a point cloud onto its principal directions',
  level: 'Intermediate',
  topic: 'Machine Learning',
  minutes: 25,
  icon: Icons.compress_rounded,
  gradient: [Color(0xFF3D7191), Color(0xFF74243A)],
  aim: 'Compute covariance eigenvectors for a controllable two-dimensional point cloud, then quantify variance retained and reconstruction error when projecting onto PC1.',
  outcomes: [
    'Center observations and calculate their sample covariance matrix',
    'Interpret covariance eigenvectors, eigenvalues, and explained-variance ratios',
    'Measure the information lost by one-component projection using reconstruction error',
  ],
  prerequisites: ['ML-3'],
  unlocks: ['DL-5'],
  glossary: [
    GlossaryTerm(
      'Isolation Forest',
      'Tree ensemble scoring anomalies by how few random splits isolate a point.',
    ),
    GlossaryTerm(
      'Local Outlier Factor',
      'Density-ratio score flagging points sparser than their k nearest neighbors.',
    ),
    GlossaryTerm(
      'Contamination Rate',
      'Expected fraction of anomalies used to calibrate decision thresholds.',
    ),
    GlossaryTerm(
      'False Alarm Rate',
      'Proportion of normal observations erroneously flagged as anomalies.',
    ),
  ],
  theory: [
    TheorySection(
      'Centering and Covariance',
      'PCA finds orthogonal directions that explain variation in centered observations. For this two-feature lab, the sample covariance matrix records each feature variance on the diagonal and their covariance off-diagonal. The matrix is symmetric, so its eigenvectors are orthogonal.',
      equation: 'Σ = (1/(n−1)) Σᵢ (xᵢ − x̄)(xᵢ − x̄)ᵀ',
      equationCaption: 'The mean is removed before covariance is computed.',
    ),
    TheorySection(
      'Principal Components',
      'Eigenvectors of the covariance matrix give principal-component directions. The eigenvalue associated with a direction is the variance along that component. PC1 is the direction with the largest eigenvalue; PC2 is the perpendicular direction that captures the remaining variance in two dimensions.',
      equation: 'Σvⱼ = λⱼvⱼ,   λ₁ ≥ λ₂ ≥ 0',
      equationCaption: 'Each principal direction is a unit eigenvector of the covariance matrix.',
    ),
    TheorySection(
      'Explained Variance',
      'The explained-variance ratio divides a component eigenvalue by the sum of all eigenvalues. The ratios sum to one when total variance is positive. Retaining PC1 compresses two features to one score while retaining the fraction of total variance represented by its eigenvalue.',
      equation: 'rⱼ = λⱼ / Σₖ λₖ',
      equationCaption: 'For a two-component representation, r₁ + r₂ = 1.',
    ),
    TheorySection(
      'Projection and Reconstruction Error',
      'To project a centered observation onto PC1, take its dot product with the first unit eigenvector. The projected point lies on the PC1 axis through the mean. Reconstruction error is the average squared Euclidean residual between original and projected points; for PCA it equals the variance discarded by omitting PC2.',
      equation: 'zᵢ = (xᵢ − x̄) · v₁,   x̂ᵢ = x̄ + zᵢv₁',
      equationCaption:
          'The displayed reconstruction error averages ||xᵢ − x̂ᵢ||².',
    ),
  ],
  preTest: [
    Question(
      'Why does PCA center data before finding principal directions?',
      [
        'Covariance describes variation around the feature means',
        'Centering converts every feature into a class label',
        'It guarantees that all eigenvalues are equal',
        'It removes the need to calculate covariance',
      ],
      0,
      'PCA analyzes variation around the mean, so observations are centered first.',
    ),
    Question(
      'What does the first principal component represent?',
      [
        'The direction of maximum variance in the data',
        'The feature with the smallest numeric value',
        'A random line through the origin',
        'The class label with the most samples',
      ],
      0,
      'PC1 is the covariance eigenvector associated with the largest eigenvalue.',
    ),
    Question(
      'What does an eigenvalue of a covariance matrix measure along its eigenvector?',
      [
        'Variance in that component direction',
        'The number of input rows',
        'The classification accuracy',
        'The angle of the coordinate axes',
      ],
      0,
      'The eigenvalue gives the variance represented along its principal direction.',
    ),
    Question(
      'What does a large PC1 explained-variance ratio indicate?',
      [
        'A one-dimensional projection retains much of the total variance',
        'The data has no variance',
        'PC1 is unrelated to the covariance matrix',
        'The reconstruction error must be infinite',
      ],
      0,
      'A large ratio means the first component accounts for a large fraction of total variance.',
    ),
    Question(
      'What is reconstruction error after projecting onto PC1?',
      [
        'Average squared distance between original and projected points',
        'The number of principal components',
        'The mean of all feature values',
        'The sum of covariance matrix entries',
      ],
      0,
      'It measures the information lost as squared residual distance after projection.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Inspect the default rotated cloud and note the PC1 and PC2 axes through its mean.',
      'The components are calculated from the sample covariance matrix of the displayed points.',
    ),
    ProcedureStep(
      'Change the cloud angle and observe how the eigenvector directions rotate.',
      'The cloud shape and covariance change with the angle, while the seed keeps samples reproducible.',
    ),
    ProcedureStep(
      'Reduce the spread ratio to make the cloud more elongated and compare both explained-variance ratios.',
      'A narrow cloud usually concentrates a larger fraction of its variance along PC1.',
    ),
    ProcedureStep(
      'Hide and show the PC1 projection lines, then compare projected points with the original samples.',
      'Each line connects a point to its orthogonal projection on the first-component axis.',
    ),
    ProcedureStep(
      'Add a sample and compare the covariance, eigenvalues, explained variance, and reconstruction error.',
      'The new point participates in the recomputed analysis; changing cloud controls resets added samples.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'How is the sample covariance matrix formed?',
      [
        'From centered observations using the factor 1/(n−1)',
        'By summing uncentered coordinates and dividing by two',
        'By sorting observations by their labels',
        'By multiplying each feature by its class name',
      ],
      0,
      'The sample covariance averages centered outer products with denominator n−1.',
    ),
    Question(
      'What property distinguishes principal-component directions?',
      [
        'They are orthogonal eigenvectors of the covariance matrix',
        'They are always the original coordinate axes',
        'They are chosen independently of the data',
        'They are class boundaries',
      ],
      0,
      'The covariance matrix eigenvectors define orthogonal directions ordered by variance.',
    ),
    Question(
      'Which component is PC1?',
      [
        'The eigenvector paired with the largest eigenvalue',
        'The eigenvector paired with the smallest sample ID',
        'The component with the lowest explained variance',
        'A fixed axis chosen before observing the data',
      ],
      0,
      'PC1 captures the maximum variance and is paired with the largest eigenvalue.',
    ),
    Question(
      'How is a component’s explained-variance ratio calculated?',
      [
        'Its eigenvalue divided by the sum of all eigenvalues',
        'Its eigenvalue multiplied by the number of points',
        'Its direction vector divided by the feature mean',
        'Its reconstruction error divided by sample count',
      ],
      0,
      'The ratio is the component variance divided by total variance.',
    ),
    Question(
      'What coordinate is used to project a centered observation onto a unit PC1 vector v₁?',
      ['(x − x̄) · v₁', 'x̄ · v₁', '||x||² + v₁', 'The covariance determinant'],
      0,
      'The dot product of the centered point with the unit direction gives its component score.',
    ),
    Question(
      'Where does the PC1 projection line lie?',
      [
        'On the PC1 axis passing through the data mean',
        'On the PC2 axis through the origin',
        'At the furthest data point',
        'On a line parallel to every feature',
      ],
      0,
      'The projected coordinate is reconstructed from the mean plus its PC1 score times the direction.',
    ),
    Question(
      'What does the PC1 reconstruction error quantify?',
      [
        'Mean squared residual distance from original points to their projections',
        'The variance explained by both components combined',
        'The distance between PC1 and PC2 eigenvalues',
        'The number of samples added to the cloud',
      ],
      0,
      'The lab averages squared residuals after reconstructing points from PC1 only.',
    ),
    Question(
      'If a two-dimensional cloud becomes narrower across PC2, what usually happens?',
      [
        'PC1 explains a greater fraction of total variance',
        'PC2 becomes the only component',
        'Both eigenvalues must increase equally',
        'The sample mean becomes undefined',
      ],
      0,
      'Less variance in the second direction means a larger relative share is retained by PC1.',
    ),
    Question(
      'Why are the two principal directions perpendicular in this simulation?',
      [
        'The covariance matrix is symmetric and its distinct eigenvectors are orthogonal',
        'The points are all on a circle',
        'The algorithm forces both eigenvalues to zero',
        'The projection removes the sample mean',
      ],
      0,
      'A real symmetric covariance matrix has orthogonal eigenvectors for distinct eigenvalues.',
    ),
    Question(
      'What happens when all observations have zero total variance?',
      [
        'The explained-variance ratios use the defined fallback of 0.5 each',
        'PC1 is assigned infinite variance',
        'The covariance matrix becomes a class label',
        'The dataset is automatically expanded',
      ],
      0,
      'The implementation avoids division by zero and reports equal fallback ratios for zero total variance.',
    ),
  ],
  references: [
    Reference(
      'On Lines and Planes of Closest Fit to Systems of Points in Space',
      'Karl Pearson (1901), Philosophical Magazine, Series 6, 2(11), 559–572.',
    ),
    Reference(
      'Analysis of a Complex of Statistical Variables into Principal Components',
      'Harold Hotelling (1933), Journal of Educational Psychology, 24(6), 417–441.',
    ),
    Reference(
      'Principal Component Analysis',
      'I. T. Jolliffe (2002), 2nd edition, Springer Series in Statistics.',
    ),
  ],
);
