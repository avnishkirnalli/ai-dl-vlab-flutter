import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'ml_3_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Ml3Simulation();

/// ML-3 — K-Means Clustering.
const Experiment ml3Experiment = Experiment(
  id: 24,
  code: 'ML-3',
  stage: StageId.ml,
  simStatus: SimStatus.live,
  slug: 'ml-3-k-means-clustering',
  title: 'K-Means Clustering',
  tagline: 'Step through assignments and centroid updates',
  level: 'Intermediate',
  topic: 'Machine Learning',
  minutes: 25,
  icon: Icons.compress_rounded,
  gradient: [Color(0xFF43A047), Color(0xFF1B5E20)],
  aim: 'Partition data into k clusters by alternating nearest-centroid assignments with centroid-mean updates, then compare clustering quality and inertia.',
  outcomes: [
    'Compare random and K-means++ centroid initialization',
    'Trace cluster assignments, centroid updates, and inertia to convergence',
    'Use elbow and silhouette diagnostics while recognizing K-means shape assumptions',
  ],
  prerequisites: ['ML-2'],
  unlocks: ['ML-5', 'ML-10', 'DL-5'],
  glossary: [
    GlossaryTerm(
      'Principal Component',
      'Orthogonal unit direction maximizing projected data variance.',
    ),
    GlossaryTerm(
      'Explained Variance Ratio',
      'Fraction of total dataset variance captured by a principal component.',
    ),
    GlossaryTerm(
      'Scree Plot',
      'Line chart of eigenvalues vs component index used to pick dimensionality k.',
    ),
    GlossaryTerm(
      'Orthogonal Projection',
      'Linear mapping onto a lower-dimensional subspace minimizing squared residual distance.',
    ),
  ],
  theory: [
    TheorySection(
      'K-Means Objective',
      'K-Means partitions n observations into k clusters. Each point is assigned to its closest centroid, and the objective is the total squared Euclidean distance to those assigned centers. The algorithm alternates assignment and update steps to reduce this objective.',
      equation: 'J = Σᵢ ||xᵢ - μcᵢ||²',
      equationCaption: 'cᵢ is the assigned cluster and μcᵢ is its centroid.',
    ),
    TheorySection(
      'Centroid Initialization',
      'Random initialization selects k data points as initial centers. K-Means++ chooses a first point randomly and samples later centers with probability proportional to each point’s squared distance from its nearest existing center. Better-spread starting centers often improve the optimization path, but do not guarantee a global optimum.',
      equation: 'P(x is next center) = D(x)² / Σⱼ D(xⱼ)²',
      equationCaption:
          'D(x) is the distance from x to its nearest chosen center.',
    ),
    TheorySection(
      'Assignment and Mean Update',
      'The assignment step sends each observation to the nearest centroid. The update step replaces every non-empty cluster center with its members’ coordinate-wise mean. Empty clusters retain their previous center in this demonstration. Iteration stops when the largest center movement is below a tolerance or the iteration limit is reached.',
      equation: 'cᵢ = argminⱼ ||xᵢ - μⱼ||²,   μⱼ = (1/|Cⱼ|) Σₓ∈Cⱼ x',
      equationCaption: 'Each update is followed by a fresh assignment and inertia calculation.',
    ),
    TheorySection(
      'Choosing k and Assessing Cluster Shape',
      'The elbow plot compares final inertia across cluster counts; look for diminishing returns rather than a mathematically unique elbow. The silhouette score compares within-cluster distance a with the nearest alternative-cluster distance b. K-Means works best for compact, similarly scaled groups and uses straight Voronoi boundaries, so curved or differently sized groups can be poorly represented.',
      equation: 's = (b - a) / max(a, b)',
      equationCaption: 'Silhouette values near 1 indicate separated clusters; values near 0 indicate overlap.',
    ),
  ],
  preTest: [
    Question(
      'What does the K-Means assignment step do?',
      [
        'Assigns each point to its nearest centroid',
        'Moves every point to the origin',
        'Sorts points by their labels',
        'Computes a principal component',
      ],
      0,
      'Each observation is assigned to the cluster whose centroid has the smallest squared Euclidean distance.',
    ),
    Question(
      'How is a centroid updated after assignments are made?',
      [
        'It becomes the mean of the points assigned to its cluster',
        'It becomes the farthest point from the cluster',
        'It is chosen from the test set',
        'It is moved to the global origin',
      ],
      0,
      'The K-Means update step replaces each non-empty cluster center with the coordinate-wise mean of its members.',
    ),
    Question(
      'What quantity does K-Means inertia sum?',
      [
        'Squared distances from each point to its assigned centroid',
        'Distances between every pair of centroids',
        'The number of empty clusters',
        'The number of dataset features',
      ],
      0,
      'Inertia is the within-cluster sum of squared distances to the assigned centers.',
    ),
    Question(
      'What distinguishes K-Means++ from random-point initialization?',
      [
        'It favors choosing later centers far from already selected centers',
        'It always starts every centroid at the origin',
        'It does not use any data points',
        'It guarantees the global minimum inertia',
      ],
      0,
      'K-Means++ samples with probability proportional to squared distance from the nearest chosen centroid.',
    ),
    Question(
      'Why can K-Means struggle on two-moons data?',
      [
        'Its centroid-based Voronoi regions cannot represent the curved groups well',
        'It only accepts categorical features',
        'It has no distance calculation',
        'Its centroids must be class labels',
      ],
      0,
      'K-Means creates straight-line nearest-centroid regions, which do not match curved moons.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Start with Three compact blobs, k = 3, and K-means++ initialization.',
      'The plot displays initial assignments and centroids, together with the starting inertia and silhouette score.',
    ),
    ProcedureStep(
      'Tap Step algorithm and compare the updated centroid markers, cluster colors, and inertia.',
      'Each iteration assigns points to the nearest centers and moves centers to the means of their assigned points.',
    ),
    ProcedureStep(
      'Tap Run to convergence, then inspect the inertia-over-iterations chart.',
      'Inertia should decrease or stay level as the alternating updates approach a stable assignment.',
    ),
    ProcedureStep(
      'Change initialization to Random data points and reset; then compare the trajectory and final score.',
      'Different starting centers can lead to different local solutions and convergence paths.',
    ),
    ProcedureStep(
      'Try Unequal-sized clusters and Two moons, and vary k while comparing the elbow and silhouette diagnostics.',
      'The diagnostics help compare choices, while the two-moons shape illustrates a limitation of centroid-based clusters.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'What is the objective optimized by the usual K-Means assignment/update iterations?',
      [
        'The sum of squared point-to-assigned-centroid distances',
        'The sum of distances from all points to the origin',
        'The number of samples in the largest cluster',
        'The silhouette score for every possible k',
      ],
      0,
      'The algorithm minimizes within-cluster squared Euclidean distance, called inertia.',
    ),
    Question(
      'If a point is equally distant from two centers during assignment, which cluster is selected in this simulation?',
      [
        'The first centroid in the list',
        'A new cluster is created',
        'The point is removed',
        'The last centroid is always selected',
      ],
      0,
      'The implementation updates the closest cluster only for a strictly smaller distance, so ties remain with the earliest centroid.',
    ),
    Question(
      'What is the K-Means++ probability of choosing a point as the next center proportional to?',
      [
        'Its squared distance from the nearest selected center',
        'Its current cluster size',
        'Its x coordinate',
        'Its distance from the global mean only',
      ],
      0,
      'The sampling weight D(x)² spreads initial centers across the data.',
    ),
    Question(
      'Why can inertia never increase during an exact assignment step with fixed centroids?',
      [
        'Each point is assigned to a nearest centroid, minimizing its squared distance among the available centers',
        'The number of centroids is reduced',
        'The points are standardized after assignment',
        'The test set is excluded from the objective',
      ],
      0,
      'Reassigning each point to its nearest fixed center cannot give it a larger squared distance than its previous assignment.',
    ),
    Question(
      'How does the update step handle an empty cluster in this simulation?',
      [
        'It keeps that cluster’s previous centroid',
        'It replaces the center with the origin',
        'It deletes the cluster immediately',
        'It copies the farthest point from another cluster',
      ],
      0,
      'The source implementation returns the previous centroid when a cluster has no assigned members.',
    ),
    Question(
      'What is a common convergence condition used by the simulation?',
      [
        'The maximum centroid movement falls below a small tolerance',
        'The silhouette score equals exactly 1',
        'Every cluster has the same number of points',
        'Inertia reaches exactly zero',
      ],
      0,
      'The algorithm stops early when the greatest center movement is less than 1e-4, or when its iteration limit is reached.',
    ),
    Question(
      'What does the elbow analysis compare?',
      [
        'Final inertia values for different cluster counts',
        'Silhouette values for each individual sample',
        'Centroid movement for different feature scales',
        'The number of observations in each fold',
      ],
      0,
      'The chart plots final inertia for k values 1 through 8 to help identify diminishing returns.',
    ),
    Question(
      'For a point, what do a and b represent in the silhouette formula?',
      [
        'a is average distance within its own cluster; b is the nearest other-cluster average distance',
        'a is its centroid x value; b is its centroid y value',
        'a is inertia; b is the number of clusters',
        'a and b are the two largest cluster sizes',
      ],
      0,
      'Silhouette compares within-cluster cohesion with separation from the nearest alternative cluster.',
    ),
    Question(
      'What does a silhouette score close to zero usually suggest?',
      [
        'The point lies near a boundary between clusters',
        'The clustering is guaranteed optimal',
        'Every cluster is empty',
        'The point has zero coordinates',
      ],
      0,
      'A score near zero indicates that within-cluster and nearest-other-cluster distances are similar.',
    ),
    Question(
      'Why are two moons a useful K-Means limitation example?',
      [
        'The curved groups do not match K-Means’ straight Voronoi decision regions',
        'The data has no coordinates',
        'The algorithm cannot compute means',
        'K-Means requires a different label for every point',
      ],
      0,
      'Nearest-centroid assignments form straight boundaries and cannot naturally follow the curved moon shapes.',
    ),
  ],
  references: [
    Reference(
      'Some Methods for Classification and Analysis of Multivariate Observations',
      'James MacQueen (1967), Proceedings of the Fifth Berkeley Symposium on Mathematical Statistics and Probability.',
    ),
    Reference(
      'Least Squares Quantization in PCM',
      'Stuart P. Lloyd (1982), IEEE Transactions on Information Theory, 28(2), 129–137.',
    ),
    Reference(
      'Silhouettes: A Graphical Aid to the Interpretation and Validation of Cluster Analysis',
      'Peter J. Rousseeuw (1987), Journal of Computational and Applied Mathematics, 20, 53–65.',
    ),
  ],
);
