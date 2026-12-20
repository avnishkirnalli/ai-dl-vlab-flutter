import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'ml_7_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Ml7Simulation();

/// ML-7 — Anomaly Detection.
const Experiment ml7Experiment = Experiment(
  id: 28,
  code: 'ML-7',
  stage: StageId.ml,
  simStatus: SimStatus.live,
  slug: 'ml-7-anomaly-detection',
  title: 'Anomaly Detection',
  tagline: 'Compare robust statistics with Isolation Forest',
  level: 'Intermediate',
  topic: 'Machine Learning',
  minutes: 25,
  icon: Icons.radar_rounded,
  gradient: [Color(0xFF3D7191), Color(0xFFD18B42)],
  aim: 'Compare robust statistical outlier scores with Isolation Forest path-length scores, then evaluate flagged samples against known injected anomaly labels.',
  outcomes: [
    'Calculate robust feature scores using median and scaled median absolute deviation',
    'Explain how short random-tree paths identify isolated observations',
    'Tune contamination and threshold controls while interpreting precision and recall',
  ],
  prerequisites: ['ML-4', 'ML-6'],
  unlocks: ['ML-8', 'ML-11', 'DL-2'],
  glossary: [
    GlossaryTerm(
      'OLS',
      'Ordinary Least Squares minimizing sum of squared residuals.',
    ),
    GlossaryTerm(
      'Ridge Regression',
      'Linear regression adding an L2 penalty lambda*||w||_2^2 to stabilize weights.',
    ),
    GlossaryTerm(
      'Lasso Regression',
      'Linear regression adding an L1 penalty lambda*||w||_1 that drives small weights to zero.',
    ),
    GlossaryTerm(
      'Multicollinearity',
      'High correlation among predictors inflating OLS coefficient variance.',
    ),
  ],
  theory: [
    TheorySection(
      'Robust Statistical Scores',
      'For each feature, the statistical rule centers values at their median and scales deviations by 1.4826 times the median absolute deviation (MAD). A point’s score is the largest absolute robust z-score across the two features. If MAD is zero, the simulation falls back to population standard deviation and then to a scale of one.',
      equation: 'zᵣ = (x − median(x)) / (1.4826 · MAD(x))',
      equationCaption: 'The point is flagged when either feature score meets the chosen threshold.',
    ),
    TheorySection(
      'Isolation Forest',
      'Isolation Forest repeatedly builds random partition trees from subsamples. Each internal node chooses a feature and a split between its observed minimum and maximum. Anomalies tend to be separated from the dense normal clusters in fewer splits, so their average path length is shorter.',
      equation: 's(x,n) = 2^(−E[h(x)] / c(n))',
      equationCaption:
          'Shorter average path length h gives a score closer to one.',
    ),
    TheorySection(
      'Path-Length Correction and Contamination',
      'A tree leaf may contain multiple observations, so the path score adds the expected unsuccessful-search length c(n) for that leaf size. The forest score averages path lengths across trees and normalizes by c(ψ), where ψ is the subsample size. In this lab, contamination sets both the injected anomaly share and the number of highest-scoring points flagged by Isolation Forest.',
      equation: 'c(n) = 2H(n−1) − 2(n−1)/n',
      equationCaption: 'H is a harmonic number; c(1)=0 and c(2)=1.',
    ),
    TheorySection(
      'Precision and Recall',
      'Known injected anomaly labels make it possible to measure the detector. Precision is the fraction of flagged points that are true anomalies; recall is the fraction of all anomalies that were found. A stricter statistical threshold usually flags fewer points, while contamination-based ranking fixes the Isolation Forest flag count.',
      equation: 'Precision = TP/(TP + FP);   Recall = TP/(TP + FN)',
      equationCaption: 'False alarms and missed anomalies represent different operational costs.',
    ),
  ],
  preTest: [
    Question(
      'What does a large anomaly score generally indicate for Isolation Forest?',
      [
        'The point was isolated by relatively short tree paths',
        'The point is nearest to the center of the normal cluster',
        'The point has the most common feature values',
        'The point was used as every tree root',
      ],
      0,
      'Isolation Forest assigns higher anomaly scores to observations with shorter average path lengths.',
    ),
    Question(
      'Why use the median and MAD in a robust statistical rule?',
      [
        'They are less influenced by extreme observations than mean and standard deviation',
        'They guarantee every feature is normally distributed',
        'They remove the need for a threshold',
        'They identify class labels directly',
      ],
      0,
      'Median and MAD are robust location and scale summaries.',
    ),
    Question(
      'What does the contamination setting control in the Isolation Forest view?',
      [
        'The expected anomaly share and how many top scores are flagged',
        'The number of input features',
        'The number of labels in the dataset',
        'The statistical z-score threshold',
      ],
      0,
      'The demonstration uses contamination for the injected anomaly fraction and forest flag count.',
    ),
    Question(
      'What does precision measure?',
      [
        'The fraction of flagged observations that are actual anomalies',
        'The fraction of all anomalies that were flagged',
        'The number of trees in the forest',
        'The distance to the nearest cluster center',
      ],
      0,
      'Precision is TP divided by TP plus FP.',
    ),
    Question(
      'What happens when the statistical threshold is raised?',
      [
        'A point must have a more extreme robust score to be flagged',
        'The forest grows more trees',
        'More points are always detected',
        'The injected labels are removed',
      ],
      0,
      'The statistical method flags points only when a robust z-score reaches the threshold.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Compare the default Isolation Forest rankings with the injected anomaly labels.',
      'Isolation scores come from an ensemble of random trees built on seeded subsamples.',
    ),
    ProcedureStep(
      'Switch to the robust statistical rule and compare flagged points and precision/recall.',
      'The rule uses median/MAD-scaled feature deviations and a configurable threshold.',
    ),
    ProcedureStep(
      'Adjust contamination and observe both the injected anomaly count and Isolation Forest flag count.',
      'The selected top-score count tracks the contamination percentage.',
    ),
    ProcedureStep(
      'Adjust the robust z threshold and note the resulting false alarms and missed anomalies.',
      'A threshold changes the statistical decision without changing the anomaly score itself.',
    ),
    ProcedureStep(
      'Tap within the scatter plot to add an injected anomaly, then regenerate to reset the dataset.',
      'The new labeled point participates in scoring; regeneration produces a new deterministic dataset version.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'What is the main idea behind Isolation Forest anomaly scoring?',
      [
        'Anomalies tend to require fewer random splits to isolate',
        'Anomalies always have the largest feature mean',
        'Anomalies have the longest distance to every point',
        'Anomalies are detected by supervised labels in each tree',
      ],
      0,
      'Isolation trees isolate rare, distinct points in shorter paths on average.',
    ),
    Question(
      'How does the simulation construct an Isolation Forest tree split?',
      [
        'Choose a feature and a random split between its sample minimum and maximum',
        'Choose the label with the highest frequency',
        'Split only at the global median of both features',
        'Use a fixed threshold independent of the sample',
      ],
      0,
      'Each node samples one feature and a split value within that feature’s current range.',
    ),
    Question(
      'Why is c(n) added to a path ending in a leaf with multiple samples?',
      [
        'To account for the expected remaining search length within that leaf',
        'To increase the number of anomaly labels',
        'To calculate the median absolute deviation',
        'To replace the tree depth limit',
      ],
      0,
      'The correction approximates additional path length for observations not separated before the leaf.',
    ),
    Question(
      'What is the robust scale used when MAD is nonzero?',
      [
        '1.4826 × MAD',
        'MAD divided by the number of trees',
        'The maximum feature value',
        'The mean of all anomaly scores',
      ],
      0,
      'The 1.4826 factor makes MAD comparable to standard deviation under normality.',
    ),
    Question(
      'What fallback does the statistical rule use if MAD is nearly zero?',
      [
        'Population standard deviation, then one if still zero',
        'Infinite scale',
        'The anomaly contamination count',
        'The median of the other feature',
      ],
      0,
      'The simulation falls back to population deviation and then one to avoid division by zero.',
    ),
    Question(
      'How many points does the Isolation Forest method flag?',
      [
        'The highest-scoring points up to the rounded contamination count, with at least one',
        'Every point with score above the robust z threshold',
        'Exactly one point for each tree',
        'All injected anomalies and no normal points',
      ],
      0,
      'Its decision selects the top contamination fraction of scores.',
    ),
    Question(
      'What is recall?',
      ['TP / (TP + FN)', 'TP / (TP + FP)', 'FP / (FP + TN)', '(TP + TN) / N'],
      0,
      'Recall measures how many actual anomalies were successfully found.',
    ),
    Question(
      'What is a false positive in this experiment?',
      [
        'A normal point flagged as anomalous',
        'An injected anomaly that was detected',
        'An injected anomaly that was missed',
        'A tree that reaches maximum depth',
      ],
      0,
      'A false positive is a normal sample incorrectly flagged by the detector.',
    ),
    Question(
      'Does changing the statistical threshold alter Isolation Forest ranking?',
      [
        'No; the threshold is used only by the statistical rule',
        'Yes; it changes every tree split',
        'Yes; it changes the contamination share',
        'No; both methods always flag the same points',
      ],
      0,
      'Isolation Forest flags by contamination ranking, independently of the robust z threshold.',
    ),
    Question(
      'How are manually added plot points labeled?',
      [
        'As known injected anomalies',
        'As unlabeled points excluded from scoring',
        'As normal points',
        'As training-only points',
      ],
      0,
      'The click interaction adds a point with its anomaly label set to true.',
    ),
  ],
  references: [
    Reference(
      'Isolation Forest',
      'Fei Tony Liu, Kai Ming Ting, and Zhi-Hua Zhou (2008), Proceedings of the 8th IEEE International Conference on Data Mining, 413–422.',
    ),
    Reference(
      'Robust Statistics: The Approach Based on Influence Functions',
      'Frank R. Hampel, Elvezio M. Ronchetti, Peter J. Rousseeuw, and Werner A. Stahel (1986), Wiley.',
    ),
    Reference(
      'Anomaly Detection: A Survey',
      'Varun Chandola, Arindam Banerjee, and Vipin Kumar (2009), ACM Computing Surveys, 41(3), Article 15.',
    ),
  ],
);
