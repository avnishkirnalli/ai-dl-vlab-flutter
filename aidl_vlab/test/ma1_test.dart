import 'package:aidl_vlab/experiments/ma/ma_1_linear_algebra_visualizer.dart';
import 'package:aidl_vlab/experiments/ma/ma_1_math.dart';
import 'package:aidl_vlab/experiments/ma/ma_1_sim.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MA-1 math engine parity', () {
    test('Strang worked example properties and transform', () {
      const a = Matrix2x2(2, 1, 0, 1);
      expect(transformVector(a, const Vec2(1, 0)), const Vec2(2, 0));
      expect(transformVector(a, const Vec2(0, 1)), const Vec2(1, 1));
      expect(transformVector(a, const Vec2(1, 1)), const Vec2(3, 1));

      final props = getMatrixProperties(a);
      expect(props.det, 2.0);
      expect(props.absDet, 2.0);
      expect(props.trace, 3.0);
      expect(props.isInvertible, isTrue);
      expect(props.orientation, MatrixOrientation.preserved);
      expect(props.eigenvaluesPreview.hasRealEigenvalues, isTrue);
      expect(props.eigenvaluesPreview.lambda1, closeTo(2.0, 1e-6));
      expect(props.eigenvaluesPreview.lambda2, closeTo(1.0, 1e-6));

      final inv = calculateInverse(a)!;
      expect(multiplyMatrices(a, inv), Matrix2x2.identity);
    });

    test('Singular matrix collapse and reflection orientation', () {
      const singular = Matrix2x2(1, 1, 1, 1);
      final sProps = getMatrixProperties(singular);
      expect(sProps.det, 0.0);
      expect(sProps.isInvertible, isFalse);
      expect(sProps.inverse, isNull);
      expect(sProps.orientation, MatrixOrientation.collapsed);

      const refl = Matrix2x2(1, 0, 0, -1);
      final rProps = getMatrixProperties(refl);
      expect(rProps.det, -1.0);
      expect(rProps.orientation, MatrixOrientation.reversed);
    });

    test('Composition AB != BA and interpolation', () {
      const shear = Matrix2x2(1, 1, 0, 1);
      const rot90 = Matrix2x2(0, -1, 1, 0);
      expect(multiplyMatrices(shear, rot90), const Matrix2x2(1, -1, 1, 0));
      expect(multiplyMatrices(rot90, shear), const Matrix2x2(0, -1, 1, 1));

      expect(interpolateMatrix(shear, 0.0), Matrix2x2.identity);
      expect(interpolateMatrix(shear, 1.0), shear);
      expect(interpolateMatrix(shear, 0.5), const Matrix2x2(1, 0.5, 0, 1));
    });
  });

  group('MA-1 experiment curriculum & unit wiring', () {
    test('has live simulation, theory, procedure, 5 preTest, 10 postTest', () {
      expect(ma1Experiment.hasSimulation, isTrue);
      expect(ma1Experiment.theory, isNotEmpty);
      expect(ma1Experiment.procedure, isNotEmpty);
      expect(ma1Experiment.references, isNotEmpty);
      expect(ma1Experiment.preTest.length, 5);
      expect(ma1Experiment.postTest.length, 10);

      for (final q in [...ma1Experiment.preTest, ...ma1Experiment.postTest]) {
        expect(q.options.length, greaterThanOrEqualTo(2));
        expect(q.answer, inInclusiveRange(0, q.options.length - 1));
        expect(q.explanation, isNotEmpty);
      }
    });
  });

  group('MA-1 simulation widget & mobile layout', () {
    for (final size in [const Size(320, 568), const Size(412, 915)]) {
      testWidgets(
        'renders and interacts cleanly at ${size.width.toInt()}x${size.height.toInt()}',
        (tester) async {
          final errors = <FlutterErrorDetails>[];
          final prevOnError = FlutterError.onError;
          FlutterError.onError = (details) => errors.add(details);

          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(() {
            FlutterError.onError = prevOnError;
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          await tester.pumpWidget(
            MaterialApp(
              theme: buildTheme(),
              home: const Scaffold(
                body: SingleChildScrollView(
                  padding: EdgeInsets.all(12),
                  child: Ma1Simulation(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('det(A) = ad - bc'), findsOneWidget);
          expect(find.text('2'), findsWidgets);

          // Toggle Test Vector v chip
          await tester.ensureVisible(find.text('Test Vector v'));
          await tester.tap(find.text('Test Vector v'));
          await tester.pumpAndSettle();
          expect(find.text('Vector x'), findsOneWidget);

          // Switch to Composition (AB vs BA)
          await tester.ensureVisible(find.text('Composition (AB vs BA)'));
          await tester.tap(find.text('Composition (AB vs BA)'));
          await tester.pumpAndSettle();
          expect(find.text('Composition Comparison: AB vs BA'), findsOneWidget);
          expect(find.text('View BA'), findsOneWidget);

          await tester.ensureVisible(find.text('View BA'));
          await tester.tap(find.text('View BA'));
          await tester.pumpAndSettle();
          expect(find.text('Viewing BA'), findsOneWidget);

          expect(
            errors,
            isEmpty,
            reason: 'Unexpected Flutter/overflow errors: $errors',
          );
        },
      );
    }
  });
}
