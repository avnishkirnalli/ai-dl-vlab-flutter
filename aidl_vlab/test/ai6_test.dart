import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/ai/ai_6_adversarial_search_minimax_and_alpha_beta_pruning.dart';
import 'package:aidl_vlab/experiments/ai/ai_6_math.dart';
import 'package:aidl_vlab/experiments/ai/ai_6_sim.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AI-6 math parity', () {
    test('Levenshtein distance and CER match worked example', () {
      expect(levenshteinDistance('HELLO WORLD', 'HELL0 W0RLD'), 2);
      expect(levenshteinDistance('CAT', 'CT'), 1);
      final clean = simulateOcrRecognition(
        reference: 'HELLO WORLD',
        noise: 0,
        blur: 0,
        skew: 0,
        threshold: 128,
      );
      expect(clean.cer, 0.0);
      expect(clean.wer, 0.0);
      expect(clean.output, 'HELLO WORLD');
    });

    test('heavy degradation increases CER above clean baseline', () {
      final noisy = simulateOcrRecognition(
        reference: 'HELLO WORLD',
        noise: 38,
        blur: 2.7,
        skew: 4.5,
        threshold: 128,
      );
      expect(noisy.cer, greaterThan(0.0));
      expect(noisy.charEdits, greaterThan(0));
    });
  });

  group('AI-6 curriculum', () {
    test('experiment metadata and assessments match website parity', () {
      expect(ai6Experiment.code, 'AI-6');
      expect(ai6Experiment.simStatus, SimStatus.live);
      expect(ai6Experiment.title, 'Optical Character Recognition (OCR)');
      expect(ai6Experiment.theory.length, 7);
      expect(ai6Experiment.procedure.length, 5);
      expect(ai6Experiment.preTest.length, 5);
      expect(ai6Experiment.postTest.length, 10);
      expect(ai6Experiment.references.length, 5);
      expect(ai6Experiment.simulationBuilder, isNotNull);
    });
  });

  group('AI-6 widget responsive layout', () {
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
                child: Ai6Simulation(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('OCR LAB 2026'), findsOneWidget);
        await tester.tap(find.text('OCR LAB 2026'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
