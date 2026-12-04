import 'package:flutter/material.dart';

import '../../data/models.dart';

/// AI-8 — Independent experiment unit.
/// Planned experiment (Coming Soon). Add simulationBuilder when ready.
const Experiment ai8Experiment = Experiment(

  id: 47,
  code: 'AI-8',
  stage: StageId.ai,
  simStatus: SimStatus.comingSoon,
  slug: 'ai-8-deep-reinforcement-learning-and-autonomous-agents',
  title: 'Deep Reinforcement Learning and Autonomous Agents',
  tagline: 'Scale RL with DQN replay and tool-using agents',
  level: 'Advanced',
  topic: 'Artificial Intelligence',
  minutes: 30,
  icon: Icons.smart_toy_rounded,
  gradient: [Color(0xFF5E35B1), Color(0xFF311B92)],
  aim: 'Bridge tabular RL and Transformers into Deep Q-Networks (experience replay, target networks) and tool-augmented autonomous agents.',
  outcomes: [
    'Explain why experience replay and target networks stabilize DQN training',
    'Contrast value-based DQN with policy-gradient Actor-Critic methods',
    'Trace observation-thought-action loops in tool-using autonomous agents',
  ],
  prerequisites: ['DL-1', 'DL-7', 'AI-5'],
  unlocks: [],
  glossary: [
    GlossaryTerm('Experience Replay', 'Buffer storing transitions to break temporal correlation in mini-batch RL updates.'),
    GlossaryTerm('Target Network', 'Slowly updated Q-network copy stabilizing Bellman bootstrap targets.'),
    GlossaryTerm('Policy Gradient', 'Direct optimization of parameterized action probabilities via expected return.'),
    GlossaryTerm('ReAct Agent Loop', 'Interleaved reasoning and external tool execution cycle in LLM-based agents.'),
  ],
  theory: [],
  preTest: [],
  procedure: [],
  simulationBuilder: null,
  postTest: [],
  references: [],
);
