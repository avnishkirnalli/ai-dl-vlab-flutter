import 'dart:typed_data';

import 'package:aidl_vlab/data/experiments.dart';
import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/main.dart';
import 'package:aidl_vlab/screens/experiment_screen.dart';
import 'package:aidl_vlab/services/tflite_service.dart';
import 'package:aidl_vlab/state/app_state.dart';
import 'package:aidl_vlab/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Deterministic, shape-accurate TFLite stub for macOS/Linux host widget tests.
///
/// Returns output tensors in the exact non-sequential FlatBuffer order
/// inspected from the 15 bundled `.tflite` models (`simulations_dl.md` Part C),
/// so tensor-shape routing in `DL-3`, `DL-4`, `DL-5`, and `DL-7` is exercised.
class TestTfliteService implements TfliteService {
  final List<({String assetPath, Object input})> calls = [];
  final Set<String> releasedAssets = {};
  bool disposed = false;

  /// Optional override for `dl5` autoencoder MSE output.
  double? dl5MseOverride;

  /// Optional override for `dl9` vocabulary logits at `[MASK]`.
  List<double>? dl9LogitsOverride;

  void clearCalls() => calls.clear();

  @override
  Future<List<TfliteTensorOutput>> run(String assetPath, Object input) async {
    calls.add((assetPath: assetPath, input: input));

    if (assetPath.contains('dl5_ae_')) {
      return _runDl5(assetPath, input);
    }
    if (assetPath.contains('dl6_mobilenetv2')) {
      return _runDl6();
    }
    if (assetPath.contains('dl7_digit_c1')) {
      return _runDl7(numClasses: 10, layers: 1);
    }
    if (assetPath.contains('dl7_digit_c2')) {
      return _runDl7(numClasses: 10, layers: 2);
    }
    if (assetPath.contains('dl7_digit_c3')) {
      return _runDl7(numClasses: 10, layers: 3);
    }
    if (assetPath.contains('dl7_shape_c2')) {
      return _runDl7(numClasses: 3, layers: 2);
    }
    if (assetPath.contains('dl9_tiny_mlm')) {
      return _runDl9();
    }

    throw ArgumentError(
      'Unexpected TFLite assetPath in TestTfliteService: $assetPath',
    );
  }

  @override
  void release(String assetPath) {
    releasedAssets.add(assetPath);
  }

  @override
  void dispose() {
    disposed = true;
  }

  List<TfliteTensorOutput> _runDl5(String assetPath, Object input) {
    final latentDim = assetPath.contains('_b32_')
        ? 32
        : assetPath.contains('_b8_')
        ? 8
        : 2;

    final flat = _flattenDoubles(input);
    var borderEnergy = 0.0;
    if (flat.length >= 784) {
      for (var c = 0; c < 28; c++) {
        borderEnergy += flat[c].abs() + flat[27 * 28 + c].abs();
      }
      for (var r = 0; r < 28; r++) {
        borderEnergy += flat[r * 28].abs() + flat[r * 28 + 27].abs();
      }
    }

    // MNIST digits in dl5_demo_samples.json have borderEnergy == 0.0;
    // Fashion-MNIST unusual items have non-zero borderEnergy (>= 2.5).
    final isUnusual = borderEnergy > 0.5;
    final mse = dl5MseOverride ?? (isUnusual ? 0.145 : 0.0095);

    final latent = List<double>.generate(
      latentDim,
      (i) => ((i % 5) - 2) * 0.35 + (isUnusual ? 0.42 : -0.15),
    );

    final recon = Float32List(784);
    for (var i = 0; i < 784; i++) {
      final src = i < flat.length ? flat[i].clamp(0.0, 1.0) : 0.0;
      recon[i] = isUnusual ? (src * 0.45 + 0.1).clamp(0.0, 1.0) : src;
    }

    // Exact dl5 FlatBuffer order: [1, K], [1, 784], [1, 1]
    return [
      TfliteTensorOutput(
        name: 'StatefulPartitionedCall:1',
        shape: [1, latentDim],
        data: latent,
      ),
      TfliteTensorOutput(
        name: 'StatefulPartitionedCall:0',
        shape: [1, 784],
        data: recon,
      ),
      TfliteTensorOutput(
        name: 'StatefulPartitionedCall:2',
        shape: [1, 1],
        data: [mse],
      ),
    ];
  }

  List<TfliteTensorOutput> _runDl6() {
    Float32List fmap(int h, int w, int c) {
      final data = Float32List(h * w * c);
      for (var i = 0; i < data.length; i++) {
        data[i] = ((i * 17) % 100) / 100.0;
      }
      return data;
    }

    // Realistic ImageNet scores summing ~1.0 (school_bus=779, labrador=208, etc.)
    final scores = Float32List(1000);
    for (var i = 0; i < 1000; i++) {
      scores[i] = 0.00003;
    }
    scores[779] = 0.62; // school_bus
    scores[208] = 0.18; // Labrador_retriever
    scores[949] = 0.09; // strawberry
    scores[963] = 0.05; // pizza
    scores[967] = 0.03; // espresso

    // Exact dl6 FlatBuffer order:
    // [1,14,14,64], [1,112,112,32], [1,7,7,320], [1,28,28,32], [1,1000], [1,56,56,24]
    return [
      TfliteTensorOutput(
        name: 'StatefulPartitionedCall:4',
        shape: const [1, 14, 14, 64],
        data: fmap(14, 14, 64),
      ),
      TfliteTensorOutput(
        name: 'StatefulPartitionedCall:1',
        shape: const [1, 112, 112, 32],
        data: fmap(112, 112, 32),
      ),
      TfliteTensorOutput(
        name: 'StatefulPartitionedCall:5',
        shape: const [1, 7, 7, 320],
        data: fmap(7, 7, 320),
      ),
      TfliteTensorOutput(
        name: 'StatefulPartitionedCall:3',
        shape: const [1, 28, 28, 32],
        data: fmap(28, 28, 32),
      ),
      TfliteTensorOutput(
        name: 'StatefulPartitionedCall:0',
        shape: const [1, 1000],
        data: scores,
      ),
      TfliteTensorOutput(
        name: 'StatefulPartitionedCall:2',
        shape: const [1, 56, 56, 24],
        data: fmap(56, 56, 24),
      ),
    ];
  }

  List<TfliteTensorOutput> _runDl7({
    required int numClasses,
    required int layers,
  }) {
    Float32List fmap(int h, int w, int c) {
      final data = Float32List(h * w * c);
      for (var i = 0; i < data.length; i++) {
        data[i] = ((i * 13 + 7) % 97) / 97.0;
      }
      return data;
    }

    final probs = numClasses == 3
        ? <double>[0.85, 0.10, 0.05] // Circle > Square > Triangle
        : <double>[0.01, 0.02, 0.03, 0.78, 0.02, 0.02, 0.02, 0.03, 0.05, 0.02];

    final outputs = <TfliteTensorOutput>[
      TfliteTensorOutput(
        name: 'StatefulPartitionedCall:1',
        shape: const [1, 28, 28, 8],
        data: fmap(28, 28, 8),
      ),
    ];

    if (layers == 3) {
      // Exact dl7_digit_c3 FlatBuffer order: [1,28,28,8], [1,7,7,32], [1,10], [1,14,14,16]
      outputs.add(
        TfliteTensorOutput(
          name: 'StatefulPartitionedCall:3',
          shape: const [1, 7, 7, 32],
          data: fmap(7, 7, 32),
        ),
      );
      outputs.add(
        TfliteTensorOutput(
          name: 'StatefulPartitionedCall:0',
          shape: [1, numClasses],
          data: probs,
        ),
      );
      outputs.add(
        TfliteTensorOutput(
          name: 'StatefulPartitionedCall:2',
          shape: const [1, 14, 14, 16],
          data: fmap(14, 14, 16),
        ),
      );
    } else if (layers == 2) {
      // Exact dl7_digit_c2 / dl7_shape_c2 order: [1,28,28,8], [1,C], [1,14,14,16]
      outputs.add(
        TfliteTensorOutput(
          name: 'StatefulPartitionedCall:0',
          shape: [1, numClasses],
          data: probs,
        ),
      );
      outputs.add(
        TfliteTensorOutput(
          name: 'StatefulPartitionedCall:2',
          shape: const [1, 14, 14, 16],
          data: fmap(14, 14, 16),
        ),
      );
    } else {
      // Exact dl7_digit_c1 order: [1,28,28,8], [1,10]
      outputs.add(
        TfliteTensorOutput(
          name: 'StatefulPartitionedCall:0',
          shape: [1, numClasses],
          data: probs,
        ),
      );
    }

    return outputs;
  }

  List<TfliteTensorOutput> _runDl9() {
    // Attention [1, 4, 12, 12]
    final attn = Float32List(4 * 12 * 12);
    for (var h = 0; h < 4; h++) {
      for (var r = 0; r < 12; r++) {
        for (var c = 0; c < 12; c++) {
          final base = (h * 144) + (r * 12) + c;
          attn[base] = (c == (r + h) % 12)
              ? 3.2
              : (0.1 + ((r + c + h) % 4) * 0.2);
        }
      }
    }

    // Logits [1, 12, 56] — give real verbs in dl9_vocab.json high logits at every pos
    // Indices in dl9_vocab.json: 17=chase, 18=chases, 23=follow, 45=see, 54=watch, 55=watches
    final logits = Float32List(12 * 56);
    for (var pos = 0; pos < 12; pos++) {
      final offset = pos * 56;
      if (dl9LogitsOverride != null && dl9LogitsOverride!.length == 56) {
        for (var v = 0; v < 56; v++) {
          logits[offset + v] = dl9LogitsOverride![v];
        }
      } else {
        for (var v = 0; v < 56; v++) {
          logits[offset + v] = -1.5;
        }
        logits[offset + 17] = 8.5; // chase
        logits[offset + 54] = 7.4; // watch
        logits[offset + 45] = 6.2; // see
        logits[offset + 23] = 5.1; // follow
        logits[offset + 18] = 4.0; // chases
        logits[offset + 55] = 3.2; // watches
      }
    }

    // Exact dl9 FlatBuffer order: [1, 4, 12, 12], [1, 12, 56]
    return [
      TfliteTensorOutput(
        name: 'StatefulPartitionedCall:1',
        shape: const [1, 4, 12, 12],
        data: attn,
      ),
      TfliteTensorOutput(
        name: 'StatefulPartitionedCall:0',
        shape: const [1, 12, 56],
        data: logits,
      ),
    ];
  }

  static List<double> _flattenDoubles(Object input) {
    final out = <double>[];
    void walk(Object? node) {
      if (node == null) return;
      if (node is num) {
        out.add(node.toDouble());
      } else if (node is Iterable) {
        for (final item in node) {
          walk(item);
        }
      }
    }

    walk(input);
    return out;
  }
}

/// Sets up a clean zero-progress [AppState] backed by mocked SharedPreferences.
Future<AppState> setupCleanAppState() async {
  SharedPreferences.setMockInitialValues({'aidl_progress_v1': '{}'});
  final state = AppState();
  await state.load();
  return state;
}

/// Sets up a default first-launch [AppState] with empty mocked SharedPreferences.
Future<AppState> setupDefaultAppState() async {
  SharedPreferences.setMockInitialValues({});
  final state = AppState();
  await state.load();
  return state;
}

/// Looks up an [Experiment] from the 47-lab catalogue by stage code (e.g. 'MA-1').
Experiment expByCode(String code) =>
    experiments.firstWhere((e) => e.code == code);

/// Configures a mobile viewport on [tester] and resets it in `addTearDown`.
void setMobileViewport(WidgetTester tester, Size viewport) {
  tester.view.physicalSize = viewport;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

/// Pumps bounded frames without hanging on infinite animations or timers.
Future<void> pumpFrames(
  WidgetTester tester, {
  int count = 6,
  Duration step = const Duration(milliseconds: 50),
}) async {
  for (var i = 0; i < count; i++) {
    await tester.pump(step);
  }
}

/// Intercepts [FlutterError.onError] and fails on any RenderFlex overflow or layout/runtime error.
Future<void> withOverflowGuard(
  WidgetTester tester,
  Future<void> Function() body,
) async {
  final captured = <FlutterErrorDetails>[];
  final prevOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    captured.add(details);
  };
  try {
    await body();
  } finally {
    FlutterError.onError = prevOnError;
  }

  final layoutErrors = captured.where((d) {
    final msg = d.exceptionAsString();
    return msg.contains('RenderFlex overflowed') ||
        msg.contains('overflowed by') ||
        msg.contains('RenderBox was not laid out');
  }).toList();

  expect(
    layoutErrors,
    isEmpty,
    reason:
        'Layout/RenderFlex overflow detected:\n${layoutErrors.map((e) => e.exceptionAsString()).join('\n')}',
  );
  expect(
    captured,
    isEmpty,
    reason:
        'Unexpected FlutterError(s):\n${captured.map((e) => e.exceptionAsString()).join('\n')}',
  );
  expect(tester.takeException(), isNull);
}

/// Pumps the full [AidlApp] wrapped in [TfliteServiceScope] at [viewport].
Future<void> pumpApp(
  WidgetTester tester, {
  required AppState state,
  required TfliteService tflite,
  Size viewport = const Size(360, 780),
}) async {
  setMobileViewport(tester, viewport);
  await tester.pumpWidget(
    TfliteServiceScope(
      service: tflite,
      child: AidlApp(state: state),
    ),
  );
  await pumpFrames(tester);
}

/// Pumps a single [ExperimentScreen] wrapped in [TfliteServiceScope] and [AppScope].
Future<ExperimentScreenScope> pumpExperiment(
  WidgetTester tester,
  Experiment exp, {
  LabStep initialStep = LabStep.simulation,
  AppState? state,
  TfliteService? tflite,
  Size viewport = const Size(360, 780),
}) async {
  setMobileViewport(tester, viewport);
  final resolvedState = state ?? await setupCleanAppState();
  final resolvedTflite = tflite ?? TestTfliteService();

  await tester.pumpWidget(
    TfliteServiceScope(
      service: resolvedTflite,
      child: AppScope(
        state: resolvedState,
        child: MaterialApp(
          theme: buildTheme(),
          home: ExperimentScreen(exp: exp, initialStep: initialStep),
        ),
      ),
    ),
  );
  await pumpFrames(tester, count: 8);
  return ExperimentScreenScope(state: resolvedState, tflite: resolvedTflite);
}

class ExperimentScreenScope {
  final AppState state;
  final TfliteService tflite;
  const ExperimentScreenScope({required this.state, required this.tflite});
}

/// Switches bottom navigation tab inside [AppShell] scoped strictly to [NavigationBar].
Future<void> switchTab(WidgetTester tester, String label) async {
  final navBar = find.byType(NavigationBar);
  expect(navBar, findsOneWidget);
  final dest = find.descendant(of: navBar, matching: find.text(label));
  expect(dest, findsOneWidget);
  await tester.tap(dest);
  await pumpFrames(tester);
}

/// Opens [exp] from the Labs tab using search so the full navigation path is exercised.
Future<void> openExperimentFromLabs(WidgetTester tester, Experiment exp) async {
  await switchTab(tester, 'Labs');
  final searchField = find.byType(TextField).hitTestable();
  expect(searchField, findsWidgets);
  await tester.enterText(searchField.first, exp.title);
  await pumpFrames(tester, count: 6);

  var cardText = find.text(exp.title).hitTestable();
  if (cardText.evaluate().isEmpty) {
    cardText = find.textContaining(exp.title).hitTestable();
  }
  if (cardText.evaluate().isEmpty) {
    final scrollable = find.byType(Scrollable).hitTestable();
    if (scrollable.evaluate().isNotEmpty) {
      await tester.scrollUntilVisible(
        find.textContaining(exp.title),
        200,
        scrollable: scrollable.first,
      );
      await pumpFrames(tester);
      cardText = find.textContaining(exp.title).hitTestable();
    }
  }
  expect(
    cardText,
    findsWidgets,
    reason: 'Expected to find card for ${exp.code} (${exp.title}) in Labs',
  );
  await tester.ensureVisible(cardText.first);
  await tester.tap(cardText.first);
  await pumpFrames(tester, count: 10);
}

/// Switches step inside [ExperimentScreen] via the horizontal step rail.
Future<void> selectLabStep(WidgetTester tester, LabStep step) async {
  final stepFinder = find.text(step.label).hitTestable();
  if (stepFinder.evaluate().isNotEmpty) {
    await tester.ensureVisible(stepFinder.first);
    await tester.tap(stepFinder.first);
    await pumpFrames(tester, count: 8);
    return;
  }

  // Bring step chip into view inside horizontal step rail ListView
  final horizontalScroll = find.byWidgetPredicate(
    (w) => w is ListView && w.scrollDirection == Axis.horizontal,
  );
  if (horizontalScroll.evaluate().isNotEmpty) {
    await tester.scrollUntilVisible(
      find.text(step.label),
      120,
      scrollable: find.descendant(
        of: horizontalScroll.first,
        matching: find.byType(Scrollable),
      ),
    );
    await pumpFrames(tester);
  }
  final target = find.text(step.label).hitTestable();
  expect(
    target,
    findsWidgets,
    reason: 'Step rail label ${step.label} not found',
  );
  await tester.tap(target.first);
  await pumpFrames(tester, count: 8);
}

/// Completes a visible [QuizView] deterministically despite random question & option shuffling.
Future<int> completeVisibleQuiz(
  WidgetTester tester,
  List<Question> questions, {
  bool allCorrect = true,
}) async {
  var answeredCorrect = 0;
  for (var i = 0; i < questions.length; i++) {
    Question? matched;
    for (final q in questions) {
      if (find.text(q.text).hitTestable().evaluate().isNotEmpty) {
        matched = q;
        break;
      }
    }
    expect(
      matched,
      isNotNull,
      reason: 'Could not match visible quiz question #$i from question bank',
    );
    final q = matched!;

    final targetIndex = allCorrect
        ? q.answer
        : (q.answer + 1) % q.options.length;
    if (targetIndex == q.answer) answeredCorrect++;

    final optionFinder = find.text(q.options[targetIndex]).hitTestable();
    await tester.ensureVisible(optionFinder.first);
    await tester.tap(optionFinder.first);
    await pumpFrames(tester, count: 4);

    final checkBtn = find.text('Check').hitTestable();
    await tester.ensureVisible(checkBtn.first);
    await tester.tap(checkBtn.first);
    await pumpFrames(tester, count: 5);

    // Verify feedback banner + explanation
    if (targetIndex == q.answer) {
      expect(find.textContaining('Correct!'), findsWidgets);
    } else {
      expect(find.textContaining('Not quite.'), findsWidgets);
    }
    expect(find.text(q.explanation), findsWidgets);

    final nextLabel = i < questions.length - 1
        ? 'Next question'
        : 'See results';
    final nextBtn = find.text(nextLabel).hitTestable();
    await tester.ensureVisible(nextBtn.first);
    await tester.tap(nextBtn.first);
    await pumpFrames(tester, count: 6);
  }
  return answeredCorrect;
}

/// Ensures [finder] is visible in the active scrollable (scrolling vertically if needed) and taps it.
Future<void> scrollAndTap(WidgetTester tester, Finder finder) async {
  if (finder.hitTestable().evaluate().isEmpty) {
    final scrollables = find.byType(Scrollable).hitTestable();
    if (scrollables.evaluate().isNotEmpty) {
      await tester.scrollUntilVisible(
        finder,
        220,
        scrollable: scrollables.first,
      );
      await pumpFrames(tester, count: 4);
    }
  }
  final target = finder.hitTestable();
  expect(
    target,
    findsWidgets,
    reason: 'Target widget not found/tappable: $finder',
  );
  await tester.ensureVisible(target.first);
  await tester.tap(target.first);
  await pumpFrames(tester, count: 5);
}
