import 'dart:math' as math;

import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/ai/ai_5_math.dart';
import 'package:aidl_vlab/experiments/ai/ai_5_reinforcement_learning_q_learning_gridworld.dart';
import 'package:aidl_vlab/experiments/ai/ai_5_sim.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AI-5 math parity', () {
    test('worked example Q-learning updates match exact values', () {
      final qS2 = computeQUpdate(
        oldQ: 0.0,
        reward: 10.0,
        maxNextQ: 0.0,
        alpha: 0.5,
        gamma: 0.9,
        terminal: true,
      );
      expect(qS2, closeTo(5.0, 1e-9));

      final qS1 = computeQUpdate(
        oldQ: 0.0,
        reward: 0.0,
        maxNextQ: qS2,
        alpha: 0.5,
        gamma: 0.9,
        terminal: false,
      );
      expect(qS1, closeTo(2.25, 1e-9));
    });

    test('training 200 episodes updates Q-table and records returns', () {
      final res = trainQlearningEpisodes(
        currentQ: createEmptyQTable(),
        count: 200,
        alpha: 0.5,
        gamma: 0.9,
        epsilon: 0.2,
        slip: 0.0,
        rng: math.Random(42),
      );
      expect(res.newReturns.length, 200);
      expect(res.lastUpdate, isNotNull);
      expect(maxQValue(res.qTable[4][3]), greaterThan(0.0));
    });
  });

  group('AI-5 curriculum', () {
    test('experiment metadata and assessments match website parity', () {
      expect(ai5Experiment.code, 'AI-5');
      expect(ai5Experiment.simStatus, SimStatus.live);
      expect(ai5Experiment.theory.length, 9);
      expect(ai5Experiment.procedure.length, 6);
      expect(ai5Experiment.preTest.length, 5);
      expect(ai5Experiment.postTest.length, 10);
      expect(ai5Experiment.references.length, 5);
      expect(ai5Experiment.simulationBuilder, isNotNull);
    });
  });

  group('AI-5 widget responsive layout', () {
    for (final size in const [Size(320, 568), Size(412, 915)]) {
      testWidgets('renders without overflow at ${size.width}x${size.height}', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.all(12),
                child: Ai5Simulation(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final trainBtn = find.text('Train 100 Episodes');
        await tester.ensureVisible(trainBtn);
        await tester.pumpAndSettle();
        await tester.tap(trainBtn);
        await tester.pumpAndSettle();

        expect(find.text('100'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
