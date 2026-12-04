import 'package:aidl_vlab/data/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/e2e_harness.dart';

void main() {
  Future<void> tapFirstMatching(
    WidgetTester tester,
    List<String> candidates,
  ) async {
    for (final text in candidates) {
      final f = find.textContaining(text, findRichText: true).hitTestable();
      if (f.evaluate().isNotEmpty) {
        await tester.ensureVisible(f.first);
        await tester.tap(f.first);
        await pumpFrames(tester);
        return;
      }
    }
    fail('None of the expected controls were found: $candidates');
  }

  bool anyTextVisible(List<String> candidates) {
    for (final text in candidates) {
      if (find.textContaining(text, findRichText: true).evaluate().isNotEmpty) {
        return true;
      }
    }
    return false;
  }

  Future<void> assertLiveSimShell(WidgetTester tester, String code) async {
    final exp = expByCode(code);
    expect(exp.simStatus, SimStatus.live);
    await pumpExperiment(tester, exp, initialStep: LabStep.simulation);
    expect(find.textContaining('Simulation coming soon'), findsNothing);
    expect(find.textContaining('Coming Soon'), findsNothing);
    expect(find.byType(CustomPaint), findsWidgets);
  }

  group('Tier 1 — Mathematics Simulations (MA-1..MA-5)', () {
    testWidgets(
      'MA-1 Linear Algebra Visualizer: presets, composition AB vs BA, playback & readouts',
      (tester) async {
        await withOverflowGuard(tester, () async {
          await assertLiveSimShell(tester, 'MA-1');

          // Readouts: determinant, trace, mapping table
          expect(anyTextVisible(['det', 'Determinant']), isTrue);
          expect(anyTextVisible(['tr(', 'Trace']), isTrue);
          expect(anyTextVisible(['Orientation', 'Invertible', 'Area']), isTrue);

          // Toggle Reference / Transformed grid checkboxes or custom vector
          final checkboxes = find.byType(Checkbox).hitTestable();
          if (checkboxes.evaluate().isNotEmpty) {
            await tester.tap(checkboxes.first);
            await pumpFrames(tester);
            await tester.tap(checkboxes.first);
            await pumpFrames(tester);
          }

          // Playback controls: Step / Play / Identity
          await tapFirstMatching(tester, ['Step', '+0.1']);
          await tapFirstMatching(tester, ['Identity', 'Reset']);

          // Switch to Composition mode (AB vs BA)
          await tapFirstMatching(tester, ['Composition', 'AB vs BA']);
          expect(anyTextVisible(['AB', 'BA']), isTrue);
          expect(anyTextVisible(['Commutative', 'commute', 'det(AB)']), isTrue);
        });
      },
    );

    testWidgets(
      'MA-2 Numerical Methods: equations, mode filter, tolerance, step playback & plots',
      (tester) async {
        await withOverflowGuard(tester, () async {
          await assertLiveSimShell(tester, 'MA-2');

          // FunctionPlot + ErrorPlot custom painters
          expect(
            find.byType(CustomPaint).evaluate().length,
            greaterThanOrEqualTo(2),
          );
          expect(anyTextVisible(['Bisection']), isTrue);
          expect(anyTextVisible(['Newton']), isTrue);

          // Step forward several iterations and check root approximation for x^2 - 2 (~1.414)
          for (var i = 0; i < 4; i++) {
            await tapFirstMatching(tester, ['Step']);
          }
          expect(anyTextVisible(['1.41', 'error', 'Error']), isTrue);

          // Toggle method display filter (Bisection / Newton-Raphson / Both)
          await tapFirstMatching(tester, ['Bisection']);
          await tapFirstMatching(tester, ['Both']);

          // Reset playback
          await tapFirstMatching(tester, ['Reset']);
          expect(find.byType(Slider), findsWidgets);
        });
      },
    );

    testWidgets(
      'MA-3 Calculus & Gradient Descent: scenarios, curvature 2/L, momentum & step',
      (tester) async {
        await withOverflowGuard(tester, () async {
          await assertLiveSimShell(tester, 'MA-3');

          expect(
            anyTextVisible(['x₀', 'Start', 'Learning rate', 'Momentum']),
            isTrue,
          );
          expect(
            anyTextVisible(['2/L', 'curvature', 'Curvature', 'Global']),
            isTrue,
          );

          // Advance gradient descent iterations
          for (var i = 0; i < 5; i++) {
            await tapFirstMatching(tester, ['Step']);
          }
          expect(anyTextVisible(['f(x)', 'Loss', 'loss']), isTrue);

          // Reset and exercise sliders (learning rate / momentum)
          await tapFirstMatching(tester, ['Reset']);
          final sliders = find.byType(Slider).hitTestable();
          expect(sliders, findsWidgets);
          await tester.drag(sliders.first, const Offset(40, 0));
          await pumpFrames(tester);
        });
      },
    );

    testWidgets(
      'MA-4 Eigenvalues & Eigenvectors: symmetric toggle, rotate +15°, alignment & readouts',
      (tester) async {
        await withOverflowGuard(tester, () async {
          await assertLiveSimShell(tester, 'MA-4');

          expect(anyTextVisible(['det(A)', 'det', 'tr(A)', 'tr']), isTrue);
          expect(
            anyTextVisible([
              'eigenvector',
              'Eigenvector',
              'eigenvalue',
              'Eigenvalue',
            ]),
            isTrue,
          );

          // Rotate test vector multiple times via +15° button
          await tapFirstMatching(tester, ['Rotate +15', '+15°']);
          await tapFirstMatching(tester, ['Rotate +15', '+15°']);

          // Toggle symmetric mode checkbox
          final checkboxes = find.byType(Checkbox).hitTestable();
          expect(checkboxes, findsWidgets);
          await tester.tap(checkboxes.first);
          await pumpFrames(tester);
          await tester.tap(checkboxes.first);
          await pumpFrames(tester);

          // Reset vector
          await tapFirstMatching(tester, ['Reset']);
        });
      },
    );

    testWidgets(
      'MA-5 Convex & Non-Convex Optimization: surfaces, optimizers, 5-start compare & run',
      (tester) async {
        await withOverflowGuard(tester, () async {
          await assertLiveSimShell(tester, 'MA-5');

          expect(
            find.byType(CustomPaint).evaluate().length,
            greaterThanOrEqualTo(2),
          );
          expect(
            anyTextVisible([
              'Bowl',
              'GD',
              'Gradient Descent',
              'Optimizer',
              'Objective',
            ]),
            isTrue,
          );

          // Step and Run optimization
          await tapFirstMatching(tester, ['Step']);
          await tapFirstMatching(tester, ['Run']);
          await pumpFrames(tester, count: 8);

          // Toggle Compare five starting points
          final compareText = find
              .textContaining('five starting', findRichText: true)
              .hitTestable();
          if (compareText.evaluate().isNotEmpty) {
            await tester.ensureVisible(compareText.first);
            await tester.tap(compareText.first);
            await pumpFrames(tester, count: 6);
          }

          await tapFirstMatching(tester, ['Reset']);
          expect(
            anyTextVisible([
              'Gradient',
              'gradient',
              'f(x, y)',
              'f(x,y)',
              'Distance',
            ]),
            isTrue,
          );
        });
      },
    );
  });

  group('Tier 1 — Statistics Simulations (ST-1..ST-8)', () {
    testWidgets(
      'ST-1 Probability Distributions: all 4 distributions, sliders & calculation table',
      (tester) async {
        await withOverflowGuard(tester, () async {
          await assertLiveSimShell(tester, 'ST-1');

          // Default Normal distribution readouts
          expect(anyTextVisible(['Normal']), isTrue);
          expect(anyTextVisible(['Mean', 'Variance']), isTrue);
          expect(anyTextVisible(['P(']), isTrue);

          // Adjust a slider and ensure chart + calculation remain healthy
          final sliders = find.byType(Slider).hitTestable();
          expect(sliders, findsWidgets);
          await tester.drag(sliders.first, const Offset(30, 0));
          await pumpFrames(tester);

          // Cycle through Binomial, Poisson, Exponential via dropdown or chips
          final dropdown = find.byType(DropdownButton<String>).hitTestable();
          if (dropdown.evaluate().isNotEmpty) {
            for (final dist in ['Binomial', 'Poisson', 'Exponential']) {
              await tester.tap(dropdown.first);
              await pumpFrames(tester);
              final item = find.text(dist).last;
              await tester.tap(item);
              await pumpFrames(tester);
              expect(anyTextVisible(['Mean', 'Variance']), isTrue);
            }
          } else {
            for (final dist in ['Binomial', 'Poisson', 'Exponential']) {
              await tapFirstMatching(tester, [dist]);
              expect(anyTextVisible(['Mean', 'Variance']), isTrue);
            }
          }
        });
      },
    );

    testWidgets(
      'ST-2 Sampling Distribution & CLT: populations, sample sizes, +100 samples & theoretical curve',
      (tester) async {
        await withOverflowGuard(tester, () async {
          await assertLiveSimShell(tester, 'ST-2');

          expect(
            anyTextVisible([
              'Population Mean',
              'Empirical Mean',
              'Theoretical SE',
              'Empirical SE',
            ]),
            isTrue,
          );

          // Draw 1 sample, +100 samples, +1,000 samples
          await tapFirstMatching(tester, ['Draw 1']);
          await tapFirstMatching(tester, ['+100']);
          await tapFirstMatching(tester, ['+1,000', '+1000']);

          // Switch sample size pill (e.g., 10 -> 100)
          await tapFirstMatching(tester, ['100']);
          expect(anyTextVisible(['SE', 'Skewness']), isTrue);

          // Toggle theoretical normal overlay
          final cb = find.byType(Checkbox).hitTestable();
          if (cb.evaluate().isNotEmpty) {
            await tester.tap(cb.first);
            await pumpFrames(tester);
            await tester.tap(cb.first);
            await pumpFrames(tester);
          }
        });
      },
    );

    testWidgets(
      'ST-3 Hypothesis Testing & Power: full 5-step café workflow & 100 studies',
      (tester) async {
        await withOverflowGuard(tester, () async {
          await assertLiveSimShell(tester, 'ST-3');

          // Step 1 -> Step 2
          await tapFirstMatching(tester, ["Let's test it", 'Test it', 'Start']);
          // Step 2: pick sample size 50 and Ask them
          await tapFirstMatching(tester, ['50']);
          await tapFirstMatching(tester, ['Ask them', 'Draw sample']);
          await pumpFrames(tester, count: 10);

          // Step 3: make gut call + strictness + Check my call
          await tapFirstMatching(tester, ['I doubt the claim', 'Doubt']);
          await tapFirstMatching(tester, ['5%', 'Normal']);
          await tapFirstMatching(tester, ['Check my call', 'Check']);
          await pumpFrames(tester, count: 6);

          // Step 4: Reveal the truth
          await tapFirstMatching(tester, ['Show the real town', 'Reveal']);
          await pumpFrames(tester, count: 6);

          // Step 5: Repeat 100 times (either automatically visible or button)
          if (anyTextVisible(['Run 100', '100 studies'])) {
            await tapFirstMatching(tester, ['Run 100', '100 studies']);
            await pumpFrames(tester, count: 8);
            expect(
              anyTextVisible(['Power', 'Type I', 'studies', '100']),
              isTrue,
            );
          }
        });
      },
    );

    testWidgets(
      'ST-4 Bootstrap & Permutation: dual mode, statistic pills & batch resampling',
      (tester) async {
        await withOverflowGuard(tester, () async {
          await assertLiveSimShell(tester, 'ST-4');

          // Mode 1: Bootstrap
          expect(anyTextVisible(['Bootstrap']), isTrue);
          await tapFirstMatching(tester, ['Draw 1']);
          await tapFirstMatching(tester, ['1000', '1,000']);
          expect(anyTextVisible(['95%', 'CI', 'Confidence', 'SE']), isTrue);

          // Change statistic pill
          await tapFirstMatching(tester, ['Median', 'Δ Median']);

          // Mode 2: Permutation Test
          await tapFirstMatching(tester, ['Permutation']);
          await pumpFrames(tester, count: 6);
          expect(
            anyTextVisible(['p-value', 'p =', 'Exact', 'Permutation']),
            isTrue,
          );
        });
      },
    );

    testWidgets(
      'ST-5 Bayesian Inference: prior presets, +1 head/+1 tail & posterior CI',
      (tester) async {
        await withOverflowGuard(tester, () async {
          await assertLiveSimShell(tester, 'ST-5');

          expect(
            anyTextVisible([
              'Posterior',
              'Prior',
              'credible interval',
              'Credible',
            ]),
            isTrue,
          );

          // Presets + quick coin flips
          await tapFirstMatching(tester, ['Weak']);
          await tapFirstMatching(tester, ['Strong']);
          await tapFirstMatching(tester, ['Flat']);
          await tapFirstMatching(tester, ['+1 head']);
          await tapFirstMatching(tester, ['+1 tail']);
          expect(anyTextVisible(['Posterior mean', 'Prior share']), isTrue);
        });
      },
    );

    testWidgets(
      'ST-6 Statistical Quality Control: Xbar/R charts, subgroup size, shift & run',
      (tester) async {
        await withOverflowGuard(tester, () async {
          await assertLiveSimShell(tester, 'ST-6');

          expect(
            find.byType(CustomPaint).evaluate().length,
            greaterThanOrEqualTo(2),
          );
          expect(anyTextVisible(['ARL', 'CONTROL', 'Control', 'UCL']), isTrue);

          // Change subgroup size & shift pills, then generate new run
          await tapFirstMatching(tester, ['7']);
          await tapFirstMatching(tester, ['1.5']);
          await tapFirstMatching(tester, [
            'Generate New Subgroups',
            'New Run',
            'Generate',
          ]);
          await pumpFrames(tester, count: 6);
          expect(anyTextVisible(['UCL', 'LCL']), isTrue);
        });
      },
    );

    testWidgets(
      'ST-7 Design of Experiments: 2^k factors, replicates, ANOVA F-table & plots',
      (tester) async {
        await withOverflowGuard(tester, () async {
          await assertLiveSimShell(tester, 'ST-7');

          expect(anyTextVisible(['ANOVA', 'SS', 'df', 'p-value']), isTrue);
          expect(find.byType(CustomPaint), findsWidgets);

          // Regenerate with new seed
          await tapFirstMatching(tester, ['Regenerate', 'New seed']);
          await pumpFrames(tester, count: 6);

          // Toggle higher-order or adjust replicates slider
          final sliders = find.byType(Slider).hitTestable();
          expect(sliders, findsWidgets);
          await tester.drag(sliders.first, const Offset(30, 0));
          await pumpFrames(tester);

          await tapFirstMatching(tester, ['Reset']);
        });
      },
    );

    testWidgets(
      'ST-8 Time Series Analysis & Forecasting: diagnostics, ARIMA & Stage 4 LSTM notice',
      (tester) async {
        await withOverflowGuard(tester, () async {
          await assertLiveSimShell(tester, 'ST-8');

          // Tab 1: Series & diagnostics
          expect(
            anyTextVisible(['Decomposition', 'Additive', 'ACF', 'ADF']),
            isTrue,
          );
          await tapFirstMatching(tester, ['Generate series', 'Generate']);
          await pumpFrames(tester, count: 6);

          // Tab 2: ARIMA forecasting + Stage 4 LSTM notice
          await tapFirstMatching(tester, ['ARIMA forecasting', 'ARIMA']);
          await pumpFrames(tester, count: 8);
          expect(anyTextVisible(['Forecast', 'AIC', '80%', '95%']), isTrue);
          expect(anyTextVisible(['LSTM']), isTrue);
          expect(anyTextVisible(['Stage 4', 'Not active']), isTrue);
        });
      },
    );
  });
}
