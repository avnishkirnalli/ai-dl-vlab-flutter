import 'package:flutter/material.dart';

import '../../data/models.dart';

/// ML-10 — Independent experiment unit.
/// Planned experiment (Coming Soon). Add simulationBuilder when ready.
const Experiment ml10Experiment = Experiment(

  id: 31,
  code: 'ML-10',
  stage: StageId.ml,
  simStatus: SimStatus.comingSoon,
  slug: 'ml-10-unsupervised-clustering-k-means-dbscan-and-gmm',
  title: 'Unsupervised Clustering: K-Means, DBSCAN and GMM',
  tagline: 'Discover centroid, density, and mixture clusters',
  level: 'Intermediate',
  topic: 'Machine Learning',
  minutes: 25,
  icon: Icons.workspaces_rounded,
  gradient: [Color(0xFF558B2F), Color(0xFF33691E)],
  aim: 'Discover unlabeled structure using centroid-based K-Means, density-based DBSCAN, and probabilistic Gaussian Mixture Models (GMM).',
  outcomes: [
    'Choose K using elbow inertia and Silhouette scores in K-Means',
    'Use eps and minPts in DBSCAN to isolate non-convex clusters and noise',
    'Fit soft cluster responsibilities using Expectation-Maximization in GMM',
  ],
  prerequisites: ['ST-9', 'SC-5', 'ML-3'],
  unlocks: [],
  glossary: [
    GlossaryTerm('Inertia (WCSS)', 'Within-cluster sum of squared distances minimized by K-Means.'),
    GlossaryTerm('DBSCAN', 'Density-Based Spatial Clustering grouping core points and marking sparse outliers as noise.'),
    GlossaryTerm('Gaussian Mixture (GMM)', 'Probabilistic model representing data as a weighted sum of Gaussian components.'),
    GlossaryTerm('Silhouette Score', 'Cluster quality index in [-1, 1] comparing intra-cluster cohesion to nearest-cluster separation.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
