import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/ai/ai_7_math.dart';
import 'package:aidl_vlab/experiments/ai/ai_7_propositional_logic_and_bayesian_belief_networks.dart';
import 'package:aidl_vlab/experiments/ai/ai_7_sim.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AI-7 math parity', () {
    test('heat-map grid size and modelPoint decoding match PoseNet formulas', () {
      expect(heatMapSize(257, 16), 17);
      expect(heatMapSize(513, 16), 33);
      final pt = modelPoint(8, 5, 16, 6, -4);
      expect(pt.$1, 134);
      expect(pt.$2, 76);
    });

    test('joint angle matches worked examples (90° and 45°)', () {
      final a90 = angleDegrees((0, -4), (0, 0), (3, 0));
      expect(a90, closeTo(90.0, 1e-6));

      final a45 = angleDegrees((1, 0), (0, 0), (1, 1));
      expect(a45, closeTo(45.0, 1e-6));
    });

    test('presets contain 17 COCO keypoints with valid scores', () {
      for (final preset in Ai7PosePreset.values) {
        final kps = buildPosePreset(preset);
        expect(kps.length, 17);
        for (final kp in kps) {
          expect(kp.score, inInclusiveRange(0.0, 1.0));
        }
      }
    });
  });

  group('AI-7 curriculum', () {
    test('experiment metadata and assessments match website parity', () {
      expect(ai7Experiment.code, 'AI-7');
      expect(ai7Experiment.simStatus, SimStatus.live);
      expect(ai7Experiment.title, 'Pose Estimation (PoseNet)');
      expect(ai7Experiment.theory.length, 6);
      expect(ai7Experiment.procedure.length, 5);
      expect(ai7Experiment.preTest.length, 5);
      expect(ai7Experiment.postTest.length, 10);
      expect(ai7Experiment.references.length, 5);
      expect(ai7Experiment.simulationBuilder, isNotNull);
    });
  });

  group('AI-7 widget responsive layout', () {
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
                child: Ai7Simulation(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Squat'));
        await tester.pumpAndSettle();
        expect(find.text('17 / 17'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
