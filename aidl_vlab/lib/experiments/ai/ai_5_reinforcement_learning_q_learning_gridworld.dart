import 'package:flutter/material.dart';

import '../../data/models.dart';

/// AI-5 — Independent experiment unit.
/// Planned experiment (Coming Soon). Add simulationBuilder when ready.
const Experiment ai5Experiment = Experiment(

  id: 44,
  code: 'AI-5',
  stage: StageId.ai,
  simStatus: SimStatus.comingSoon,
  slug: 'ai-5-reinforcement-learning-q-learning-gridworld',
  title: 'Reinforcement Learning: Q-learning Gridworld',
  tagline: 'Learn optimal policies with epsilon-greedy TD updates',
  level: 'Advanced',
  topic: 'Artificial Intelligence',
  minutes: 25,
  icon: Icons.sports_esports_rounded,
  gradient: [Color(0xFF8E24AA), Color(0xFF4A148C)],
  aim: 'Train a tabular Q-learning agent in a stochastic Gridworld, tuning learning rate alpha, discount gamma, and exploration epsilon.',
  outcomes: [
    'Explain the Bellman optimality backup in temporal-difference Q-learning',
    'Balance epsilon-greedy exploration vs exploitation across episodes',
    'Observe how discount factor gamma shapes short- vs long-horizon policies',
  ],
  prerequisites: ['MA-3', 'ST-5', 'SC-4', 'AI-1'],
  unlocks: ['AI-8'],
  glossary: [
    GlossaryTerm('Q-Value', 'Expected discounted return Q(s,a) for taking action a in state s and following policy thereafter.'),
    GlossaryTerm('Discount Factor (gamma)', 'Weight in [0,1) scaling future rewards relative to immediate rewards.'),
    GlossaryTerm('TD Error', 'r + gamma*max_a\' Q(s\',a\') - Q(s,a) driving incremental Q-table updates.'),
    GlossaryTerm('Epsilon-Greedy', 'Policy picking a random exploratory action with probability epsilon and argmax Q otherwise.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
