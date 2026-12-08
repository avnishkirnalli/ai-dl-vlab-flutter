import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/ai/ai_2_constraint_satisfaction_problems.dart';
import 'package:aidl_vlab/experiments/ai/ai_2_math.dart';
import 'package:aidl_vlab/experiments/ai/ai_2_sim.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AI-2 CSP math & solver parity', () {
    test('solves Easy and Hard Sudoku with all three solvers', () {
      for (final preset in SudokuPreset.values) {
        final problem = sudokuProblem(sudokuPresets[preset]!);
        for (final solver in CspSolver.values) {
          final search = CspSearch(
            problem,
            CspOptions(solver: solver, mrv: true, degree: true),
          );
          search.advance(maxEvents: 500000);
          final snap = search.snapshot();
          expect(snap.status, CspStatus.solved, reason: '$preset / $solver');
          expect(snap.assignments.length, 81);

          for (var r = 0; r < 9; r++) {
            final rowVals = {
              for (var c = 0; c < 9; c++) snap.assignments[cellId(r, c)],
            };
            expect(rowVals, {1, 2, 3, 4, 5, 6, 7, 8, 9});
          }
          for (var c = 0; c < 9; c++) {
            final colVals = {
              for (var r = 0; r < 9; r++) snap.assignments[cellId(r, c)],
            };
            expect(colVals, {1, 2, 3, 4, 5, 6, 7, 8, 9});
          }
          for (var br = 0; br < 3; br++) {
            for (var bc = 0; bc < 3; bc++) {
              final boxVals = {
                for (var dr = 0; dr < 3; dr++)
                  for (var dc = 0; dc < 3; dc++)
                    snap.assignments[cellId(br * 3 + dr, bc * 3 + dc)],
              };
              expect(boxVals, {1, 2, 3, 4, 5, 6, 7, 8, 9});
            }
          }
        }
      }
    });

    test('solves Exam scheduling preset and respects all conflict pairs', () {
      final problem = schedulingProblem(
        schedulePresetExams,
        schedulePresetConflicts,
      );
      final search = CspSearch(
        problem,
        const CspOptions(solver: CspSolver.mac, mrv: true, degree: true),
      );
      search.advance(maxEvents: 10000);
      final snap = search.snapshot();
      expect(snap.status, CspStatus.solved);
      expect(snap.assignments.length, 5);
      for (final c in problem.binary) {
        expect(
          snap.assignments[c.left],
          isNot(snap.assignments[c.right]),
          reason: '${c.left} vs ${c.right}',
        );
      }
    });

    test('standalone AC-3 reaches consistent or unsatisfiable cleanly', () {
      final easy = sudokuProblem(sudokuPresets[SudokuPreset.easy]!);
      final ac3 = CspSearch(easy, const CspOptions(), propagationOnly: true);
      ac3.advance(maxEvents: 100000);
      expect(ac3.snapshot().status, CspStatus.consistent);

      // Unsatisfiable 2-variable mutual equality vs inequality or 3-coloring on K4
      const impossible = CspProblem(
        variables: [
          CspVariable(id: 'A', domain: [1, 2]),
          CspVariable(id: 'B', domain: [1, 2]),
          CspVariable(id: 'C', domain: [1, 2]),
        ],
        binary: [
          CspBinaryConstraint(left: 'A', right: 'B', accepts: _notEq),
          CspBinaryConstraint(left: 'B', right: 'C', accepts: _notEq),
          CspBinaryConstraint(left: 'A', right: 'C', accepts: _notEq),
        ],
      );
      // AC-3 alone sees 2 values each (consistent), whereas full search proves unsatisfiable.
      final ac3Only = CspSearch(
        impossible,
        const CspOptions(),
        propagationOnly: true,
      )..advance(maxEvents: 1000);
      expect(ac3Only.snapshot().status, CspStatus.consistent);

      final full = CspSearch(impossible, const CspOptions(solver: CspSolver.mac))
        ..advance(maxEvents: 1000);
      expect(full.snapshot().status, CspStatus.unsatisfiable);
    });

    test('cancel restores initial clues and domains', () {
      final easy = sudokuProblem(sudokuPresets[SudokuPreset.easy]!);
      final search = CspSearch(
        easy,
        const CspOptions(solver: CspSolver.forward),
      );
      search.advance(maxEvents: 15);
      expect(search.snapshot().status, CspStatus.running);
      search.cancel();
      final snap = search.snapshot();
      expect(snap.status, CspStatus.cancelled);
      expect(snap.domains['R1C3'], [1, 2, 3, 4, 5, 6, 7, 8, 9]);
      expect(snap.assignments.containsKey('R1C3'), isFalse);
      expect(snap.assignments['R1C1'], 5);
    });

    test('validates malformed Sudoku and scheduling inputs', () {
      expect(
        () => sudokuProblem('123'),
        throwsA(isA<CspValidationException>()),
      );
      expect(
        () => schedulingProblem('BadLineWithoutColon', ''),
        throwsA(isA<CspValidationException>()),
      );
      expect(revise([1, 2, 3], [2], _notEq), [2]);
    });
  });

  group('AI-2 experiment curriculum & unit wiring', () {
    test('has live simulation, theory, procedure, 5 preTest, 10 postTest', () {
      expect(ai2Experiment.simStatus, SimStatus.live);
      expect(ai2Experiment.hasSimulation, isTrue);
      expect(ai2Experiment.theory, isNotEmpty);
      expect(ai2Experiment.procedure, isNotEmpty);
      expect(ai2Experiment.references, isNotEmpty);
      expect(ai2Experiment.preTest.length, 5);
      expect(ai2Experiment.postTest.length, 10);

      for (final q in [...ai2Experiment.preTest, ...ai2Experiment.postTest]) {
        expect(q.options.length, greaterThanOrEqualTo(2));
        expect(q.answer, inInclusiveRange(0, q.options.length - 1));
        expect(q.explanation, isNotEmpty);
      }
    });
  });

  group('AI-2 simulation widget & mobile layout', () {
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
                  child: Ai2Simulation(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Puzzle setup'), findsOneWidget);
          expect(find.text('Easy Sudoku'), findsOneWidget);
          expect(find.text('Ready'), findsOneWidget);

          // Step once
          await tester.ensureVisible(find.text('Step'));
          await tester.tap(find.text('Step'));
          await tester.pumpAndSettle();
          expect(find.text('Paused'), findsOneWidget);
          expect(find.text('1'), findsWidgets);

          // Tap Sudoku cell (top-left R1C1) to inspect
          await tester.ensureVisible(find.byType(CustomPaint).first);
          await tester.tap(find.byType(CustomPaint).first);
          await tester.pumpAndSettle();

          // Reset, pick Maximum speed, and run standalone AC-3 propagation
          await tester.ensureVisible(find.text('Reset'));
          await tester.tap(find.text('Reset'));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Maximum'));
          await tester.tap(find.text('Maximum'));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Propagate only (AC-3)'));
          await tester.tap(find.text('Propagate only (AC-3)'));
          await tester.pump(const Duration(milliseconds: 200));
          await tester.pumpAndSettle();
          expect(find.text('Arc-consistent'), findsOneWidget);

          // Record observation from standalone AC-3
          await tester.ensureVisible(find.text('Record observation'));
          await tester.tap(find.text('Record observation'));
          await tester.pumpAndSettle();
          expect(find.text('Standalone AC-3'), findsWidgets);

          // Switch to Exam scheduling
          await tester.ensureVisible(find.text('Exam scheduling'));
          await tester.tap(find.text('Exam scheduling'));
          await tester.pumpAndSettle();
          expect(find.text('Exam timetable'), findsOneWidget);
          expect(find.text('Exam conflicts (6)'), findsOneWidget);

          // Compare all solvers on Exam timetable
          await tester.ensureVisible(find.text('Compare all solvers'));
          await tester.tap(find.text('Compare all solvers'));
          await tester.pump(const Duration(milliseconds: 200));
          await tester.pumpAndSettle();
          expect(find.text('Clear observations'), findsOneWidget);

          // Custom puzzle validation error handling
          await tester.ensureVisible(find.text('Edit custom puzzle'));
          await tester.tap(find.text('Edit custom puzzle'));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField).first, 'InvalidLine');
          await tester.ensureVisible(find.text('Apply puzzle'));
          await tester.tap(find.text('Apply puzzle'));
          await tester.pumpAndSettle();
          expect(find.text('Invalid'), findsOneWidget);
        },
      );
    }
  });
}

bool _notEq(Object a, Object b) => a != b;
