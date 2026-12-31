import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/ai/ai_8_deep_reinforcement_learning_and_autonomous_agents.dart';
import 'package:aidl_vlab/experiments/ai/ai_8_math.dart';
import 'package:aidl_vlab/experiments/ai/ai_8_sim.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AI-8 math parity', () {
    test('IoU matches worked example and boundary cases', () {
      final res = computeIoU(
        const Ai8Rect(x: 0, y: 0, w: 4, h: 4),
        const Ai8Rect(x: 2, y: 2, w: 4, h: 4),
      );
      expect(res.inter, 4.0);
      expect(res.union, 28.0);
      expect(res.iou, closeTo(4.0 / 28.0, 1e-9));

      final same = computeIoU(
        const Ai8Rect(x: 1, y: 1, w: 4, h: 4),
        const Ai8Rect(x: 1, y: 1, w: 4, h: 4),
      );
      expect(same.iou, 1.0);

      final disjoint = computeIoU(
        const Ai8Rect(x: 0, y: 0, w: 2, h: 2),
        const Ai8Rect(x: 5, y: 5, w: 2, h: 2),
      );
      expect(disjoint.iou, 0.0);
    });

    test('YOLO confidence filtering and NMS keep one box per overlapping group', () {
      final street = ai8Scenes.first;
      final res = runYoloPipeline(
        scene: street,
        confThresh: 0.35,
        iouThresh: 0.50,
      );
      expect(res.rawCount, 7);
      expect(res.confCount, 6); // B7 (0.24) dropped
      expect(res.kept.map((b) => b.id).toSet(), {'B1', 'B4', 'B6'});
    });
  });

  group('AI-8 curriculum', () {
    test('experiment metadata and assessments match website parity', () {
      expect(ai8Experiment.code, 'AI-8');
      expect(ai8Experiment.simStatus, SimStatus.live);
      expect(ai8Experiment.title, 'Object Detection with YOLO');
      expect(ai8Experiment.theory.length, 7);
      expect(ai8Experiment.procedure.length, 5);
      expect(ai8Experiment.preTest.length, 5);
      expect(ai8Experiment.postTest.length, 10);
      expect(ai8Experiment.references.length, 5);
      expect(ai8Experiment.simulationBuilder, isNotNull);
    });
  });

  group('AI-8 widget responsive layout', () {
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
                child: Ai8Simulation(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final alignBtn = find.text('Align (IoU=1)');
        await tester.ensureVisible(alignBtn);
        await tester.pumpAndSettle();
        await tester.tap(alignBtn);
        await tester.pumpAndSettle();
        expect(find.text('1.000'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
