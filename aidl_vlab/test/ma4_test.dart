import 'package:aidl_vlab/experiments/ma/ma_4_eigenvalues_and_eigenvectors.dart';
import 'package:aidl_vlab/experiments/ma/ma_4_math.dart';
import 'package:aidl_vlab/experiments/ma/ma_4_sim.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MA-4 eigenmath parity', () {
    test('symmetric, diagonal, shear, rotation, and singular analysis', () {
      const sym = Matrix2(2, 1, 1, 3);
      final sRes = analyseMatrix(sym);
      expect(sRes.real, isTrue);
      expect(sRes.eigenvalues.length, 2);
      expect(sRes.trace, 5);
      expect(sRes.determinant, 5);
      final v0 = sRes.pairs[0].vector!;
      final v1 = sRes.pairs[1].vector!;
      expect(v0.x * v1.x + v0.y * v1.y, closeTo(0.0, 1e-6));

      const diag = Matrix2(2, 0, 0, 0.5);
      expect(testEigenvector(diag, const EigenVec2(2, 0)).isEigenvector, isTrue);
      expect(testEigenvector(diag, const EigenVec2(0, 2)).isEigenvector, isTrue);
      expect(
        testEigenvector(diag, const EigenVec2(1, 1)).isEigenvector,
        isFalse,
      );

      const rot90 = Matrix2(0, -1, 1, 0);
      final rRes = analyseMatrix(rot90);
      expect(rRes.real, isFalse);
      expect(rRes.eigenvalues, isEmpty);

      const shear = Matrix2(1, 1.5, 0, 1);
      final shRes = analyseMatrix(shear);
      expect(shRes.real, isTrue);
      expect(shRes.eigenvalues, [1.0]);
      expect(shRes.pairs.first.multiplicity, 2);

      const scalar = Matrix2(3, 0, 0, 3);
      expect(analyseMatrix(scalar).scalarMatrix, isTrue);
    });
  });

  group('MA-4 experiment curriculum & unit wiring', () {
    test('has live simulation, theory, procedure, 5 preTest, 10 postTest', () {
      expect(ma4Experiment.hasSimulation, isTrue);
      expect(ma4Experiment.theory, isNotEmpty);
      expect(ma4Experiment.procedure, isNotEmpty);
      expect(ma4Experiment.references, isNotEmpty);
      expect(ma4Experiment.preTest.length, 5);
      expect(ma4Experiment.postTest.length, 10);

      for (final q in [...ma4Experiment.preTest, ...ma4Experiment.postTest]) {
        expect(q.options.length, greaterThanOrEqualTo(2));
        expect(q.answer, inInclusiveRange(0, q.options.length - 1));
        expect(q.explanation, isNotEmpty);
      }
    });
  });

  group('MA-4 simulation widget & mobile layout', () {
    for (final size in [const Size(320, 568), const Size(412, 915)]) {
      testWidgets(
        'renders and interacts cleanly at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(
            MaterialApp(
              theme: buildTheme(),
              home: const Scaffold(
                body: SingleChildScrollView(
                  padding: EdgeInsets.all(12),
                  child: Ma4Simulation(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Real Eigenvalues'), findsOneWidget);
          expect(find.text('Not an eigenvector direction yet'), findsOneWidget);

          await tester.ensureVisible(find.text('Rotate +15°'));
          await tester.tap(find.text('Rotate +15°'));
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
