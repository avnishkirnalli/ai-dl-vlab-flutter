import 'package:flutter/material.dart';

import 'models.dart';

const stages = <Stage>[
  Stage(
    id: StageId.ma,
    number: 1,
    codePrefix: 'MA',
    title: 'Stage 1: Mathematics',
    shortTitle: 'Mathematics',
    description: 'Vectors, matrices, root-finding, eigenvalues, and optimization foundations.',
    accentColor: Color(0xFF1565C0),
    gradient: [Color(0xFF1E88E5), Color(0xFF0D47A1)],
    icon: Icons.functions_rounded,
  ),
  Stage(
    id: StageId.st,
    number: 2,
    codePrefix: 'ST',
    title: 'Stage 2: Statistics',
    shortTitle: 'Statistics',
    description: 'Probability, sampling, inference, Bayesian updates, DOE, and forecasting.',
    accentColor: Color(0xFF00796B),
    gradient: [Color(0xFF00897B), Color(0xFF004D40)],
    icon: Icons.analytics_rounded,
  ),
  Stage(
    id: StageId.sc,
    number: 3,
    codePrefix: 'SC',
    title: 'Stage 3: Soft Computing',
    shortTitle: 'Soft Computing',
    description: 'Perceptrons, activations, backpropagation, SOMs, and hybrid systems.',
    accentColor: Color(0xFFD84315),
    gradient: [Color(0xFFE64A19), Color(0xFFBF360C)],
    icon: Icons.hub_rounded,
  ),
  Stage(
    id: StageId.ml,
    number: 4,
    codePrefix: 'ML',
    title: 'Stage 4: Machine Learning',
    shortTitle: 'Machine Learning',
    description: 'Classical supervised, unsupervised, evaluation, and ensemble methods.',
    accentColor: Color(0xFF2E7D32),
    gradient: [Color(0xFF43A047), Color(0xFF1B5E20)],
    icon: Icons.model_training_rounded,
  ),
  Stage(
    id: StageId.dl,
    number: 5,
    codePrefix: 'DL',
    title: 'Stage 5: Deep Learning',
    shortTitle: 'Deep Learning',
    description: 'Optimizers, regularization, autoencoders, CNNs, and transformers.',
    accentColor: Color(0xFF990000),
    gradient: [Color(0xFFC62828), Color(0xFF6B0000)],
    icon: Icons.layers_rounded,
  ),
  Stage(
    id: StageId.ai,
    number: 6,
    codePrefix: 'AI',
    title: 'Stage 6: Artificial Intelligence',
    shortTitle: 'Artificial Intelligence',
    description: 'Search, CSPs, fuzzy systems, evolutionary algorithms, logic, and RL.',
    accentColor: Color(0xFF6A1B9A),
    gradient: [Color(0xFF8E24AA), Color(0xFF4A148C)],
    icon: Icons.psychology_rounded,
  ),
];

final stageById = <StageId, Stage>{for (final s in stages) s.id: s};
