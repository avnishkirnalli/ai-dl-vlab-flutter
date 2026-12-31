import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'ai_5_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Ai5Simulation();

/// AI-5 — Independent experiment unit.
/// Aligned to website `QlearningSim.tsx` (Reinforcement Learning: Q-learning Gridworld).
const Experiment ai5Experiment = Experiment(
  id: 44,
  code: 'AI-5',
  stage: StageId.ai,
  simStatus: SimStatus.live,
  slug: 'ai-5-reinforcement-learning-q-learning-gridworld',
  title: 'Reinforcement Learning: Q-learning Gridworld',
  tagline: 'Learn optimal policies with epsilon-greedy TD updates',
  level: 'Advanced',
  topic: 'Artificial Intelligence',
  minutes: 25,
  icon: Icons.sports_esports_rounded,
  gradient: [Color(0xFF8E24AA), Color(0xFF4A148C)],
  aim: 'To train an agent by trial and error with Q-learning in a gridworld and to see how the learning rate, discount, exploration and slip probability shape the learned policy.',
  outcomes: [
    'Describe states, actions, rewards, policy, return and the Markov decision process.',
    'Apply the Q-learning update by hand.',
    'Explain exploration versus exploitation and the ε-greedy rule.',
    'Explain how reward information spreads back from the goal over repeated episodes.',
    'Explain the effect of α, γ, ε and slip probability on learning.',
  ],
  prerequisites: ['MA-3', 'ST-5', 'SC-4', 'AI-1'],
  unlocks: ['AI-8'],
  glossary: [
    GlossaryTerm('Q-Value', 'Expected discounted return Q(s,a) for taking action a in state s and following policy thereafter.'),
    GlossaryTerm('Discount Factor (γ)', 'Weight in [0,1) scaling future rewards relative to immediate rewards.'),
    GlossaryTerm('TD Error', 'r + γ·max Q(s′,a′) − Q(s,a) driving incremental Q-table updates.'),
    GlossaryTerm('ε-Greedy', 'Policy picking a random exploratory action with probability ε and argmax Q otherwise.'),
  ],
  theory: [
    TheorySection(
      '1. The reinforcement-learning setting',
      'In reinforcement learning (RL) an agent interacts with an environment. At each step the agent sees a state s, chooses an action a, receives a reward r and moves to a new state s′. There are no labelled examples; the agent must find good behaviour from rewards alone.\n\nThe problem is modelled as a Markov decision process (MDP): the next state and reward depend only on the current state and action.',
      equation: 'Gₜ = rₜ₊₁ + γrₜ₊₂ + γ²rₜ₊₃ + …   (0 ≤ γ < 1)',
    ),
    TheorySection(
      '2. Value functions and the Bellman equation',
      'A tabular method keeps one number Q(s, a) for every state-action pair. A 5 × 5 grid with 4 actions has 100 table entries.',
      equation: 'Q*(s, a) = E[ r + γ · maxₐ′ Q*(s′, a′) ]',
    ),
    TheorySection(
      '3. The Q-learning update',
      'Q-learning is model-free (does not need transition probabilities) and off-policy (learns about the greedy policy while exploring). At a terminal state s′ the target is just r (no max term).\n\n• α (learning rate, 0 < α ≤ 1): how far Q moves toward the target each update.\n• γ (discount, 0 ≤ γ < 1): near 0 is short-sighted; near 1 values far-away rewards.',
      equation: 'Q(s,a) ← Q(s,a) + α [ r + γ·max Q(s′,a′) − Q(s,a) ]',
    ),
    TheorySection(
      '4. Exploration and exploitation',
      'Exploitation chooses the best-known action; exploration tries other actions to find something better. The ε-greedy rule chooses a random action with probability ε and argmax Q(s, a) with probability 1 − ε. With 4 actions, the greedy action is taken with probability (1 − ε) + ε/4.',
    ),
    TheorySection(
      '5. How rewards spread back',
      'At first every Q is 0, so the agent wanders. When it first reaches the goal, only the last step before the goal updates. Over later episodes, value information spreads back roughly one cell per visit.',
      equation: 'Q*(k steps from goal) = R · γ^(k−1)',
    ),
    TheorySection(
      '6. Slip probability and stochastic worlds',
      'With slip probability p, the chosen action sometimes goes sideways. The agent must learn from noisy outcomes, so more episodes are needed and the optimal policy stays safer around pits.',
    ),
    TheorySection(
      'Assumptions and limitations',
      '• Tabular Q-learning only scales to small state spaces (curse of dimensionality).\n• Sparse rewards slow learning until the goal is discovered.\n• Results vary across random seeds, hyperparameters, and slip rates.',
    ),
    TheorySection(
      'Applications',
      '• Game-playing agents and robot navigation.\n• Traffic-light control, data-centre cooling, and resource scheduling.\n• Foundation for DQN, policy gradients, and RLHF.',
    ),
    TheorySection(
      'Worked example',
      'Two-step chain s1 → s2 → goal (+10), α = 0.5, γ = 0.9, all Q = 0.\n1. At s2 → goal: Q(s2,R) = 0 + 0.5(10 − 0) = 5.0.\n2. At s1 → s2: Q(s1,R) = 0 + 0.5(0 + 0.9·5 − 0) = 2.25.\n3. At s2 again: Q(s2,R) = 5 + 0.5(10 − 5) = 7.5.\n4. At s1 again: Q(s1,R) = 2.25 + 0.5(0 + 0.9·7.5 − 2.25) = 4.5.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'Set α = 0.1, γ = 0.9, ε = 0.1 and slip = 0.',
      'Or start with the defaults and tap Step 1 Move to inspect a single Q-update.',
    ),
    ProcedureStep(
      'Train 100 episodes and inspect the value shading, arrows, and return curve.',
      'Tap any cell to inspect its 4 action Q-values.',
    ),
    ProcedureStep(
      'Train 500 more episodes and observe the greedy path settle.',
      'Check how the maroon border traces from Start (0,0) to Goal (4,4).',
    ),
    ProcedureStep(
      'Reset, set ε = 0 and train.',
      'Notice whether the agent fails to discover the goal without exploration.',
    ),
    ProcedureStep(
      'Reset, set γ = 0.5 and compare value shading.',
      'Lower discount makes distant cells shrink rapidly in value.',
    ),
    ProcedureStep(
      'Reset, set slip = 0.2 and compare the policy and return curve.',
      'Observe noisier returns and safer routing around pits.',
    ),
  ],
  preTest: [
    Question(
      'A reinforcement-learning agent learns by',
      [
        'trial and error using rewards',
        'labelled examples only',
        'copying a teacher exactly',
        'clustering',
      ],
      0,
      'It improves from reward feedback.',
    ),
    Question(
      'The goal of an RL agent is to maximise',
      [
        'the number of states',
        'the cumulative (discounted) reward',
        'the table size',
        'the exploration rate',
      ],
      1,
      'It maximises the expected return.',
    ),
    Question(
      'In ε-greedy, ε is the probability of',
      ['choosing the best action', 'stopping', 'choosing a random action', 'resetting'],
      2,
      'ε controls exploration.',
    ),
    Question(
      'Q(s, a) represents',
      [
        'the number of states',
        'the reward only',
        'the learning rate',
        'the expected return of taking action a in state s',
      ],
      3,
      'It is the action value.',
    ),
    Question(
      'A policy is',
      ['a table of rewards', 'a type of reward', 'a mapping from states to actions', 'the learning rate'],
      2,
      'A policy says what to do in each state.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'The basic elements of RL are',
      ['inputs, outputs, labels', 'features, targets, loss', 'nodes, edges, weights', 'states, actions, rewards'],
      3,
      'These are the core signals.',
    ),
    Question(
      'A Q-table has size',
      ['number of states + number of actions', 'number of episodes', 'number of states × number of actions', 'number of rewards'],
      2,
      'One entry per state-action pair.',
    ),
    Question(
      'The learning rate α controls',
      ['how much each update moves Q toward the target', 'the number of states', 'the grid size', 'the reward size'],
      0,
      'A larger α means larger steps.',
    ),
    Question(
      'With γ = 0, an agent cares only about',
      ['the final reward', 'the immediate reward', 'the policy', 'exploration'],
      1,
      'Future rewards are multiplied by 0.',
    ),
    Question(
      'Exploration means',
      ['using the best known action', 'resetting the table', 'trying actions to gather information', 'reducing α'],
      2,
      'It is trying new actions.',
    ),
    Question(
      'Exploitation means',
      ['stopping early', 'always acting randomly', 'ignoring rewards', 'choosing the best-known action'],
      3,
      'It uses current knowledge.',
    ),
    Question(
      'Q-learning is',
      ['model-free and off-policy', 'model-based and on-policy', 'supervised', 'unsupervised clustering'],
      0,
      'It needs no transition model and learns the greedy policy.',
    ),
    Question(
      'In the lab, the Reset button',
      ['adds more states', 'clears the learned Q-values', 'increases the reward', 'changes the slip only'],
      1,
      'Training starts again from zero.',
    ),
    Question(
      'Reaching the goal state usually',
      ['ends the episode', 'doubles the reward', 'resets α', 'removes the walls'],
      0,
      'The goal is terminal.',
    ),
    Question(
      'The greedy path in the grid follows',
      ['random arrows', 'the longest route', 'the best-action arrow in each cell', 'the walls'],
      2,
      'It uses argmax Q.',
    ),
  ],
  references: [
    Reference('Sutton & Barto (2018). Reinforcement Learning: An Introduction, 2nd ed.', 'MIT Press'),
    Reference('Watkins & Dayan (1992). Q-learning.', 'Machine Learning 8:279–292'),
    Reference('Watkins (1989). Learning from Delayed Rewards.', 'PhD Thesis, Cambridge University'),
    Reference('Mnih et al. (2015). Human-level control through deep reinforcement learning.', 'Nature 518:529–533'),
    Reference('Bellman (1957). Dynamic Programming.', 'Princeton University Press'),
  ],
);
