import 'package:aidl_vlab/data/models.dart';
import 'package:aidl_vlab/experiments/ai/ai_1_math.dart';
import 'package:aidl_vlab/experiments/ai/ai_1_search_algorithms_visualizer_bfs_dfs_and_a_star.dart';
import 'package:aidl_vlab/experiments/ai/ai_1_sim.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AI-1 math parity', () {
    test('BFS, DFS, and A* all reach goal G in tree mode', () {
      for (final algo in Ai1Algo.values) {
        var state = initTreeSearch();
        var steps = 0;
        while (!state.done && steps < 30) {
          state = stepTreeSearch(state, algo);
          steps++;
        }
        expect(state.found, isTrue, reason: '$algo should find G');
        expect(state.path.first, 'S');
        expect(state.path.last, 'G');
      }
    });

    test('A* finds optimal tree path S -> B -> F -> G with cost 8', () {
      var state = initTreeSearch();
      while (!state.done) {
        state = stepTreeSearch(state, Ai1Algo.astar);
      }
      expect(state.path, ['S', 'B', 'F', 'G']);
      expect(state.gMap['G'], 8);
    });

    test('Manhattan and Euclidean heuristics match exact distances', () {
      const a = GridCoord(0, 0);
      const b = GridCoord(3, 4);
      expect(heuristicCost(a, b, Ai1Heuristic.manhattan), 7.0);
      expect(heuristicCost(a, b, Ai1Heuristic.euclidean), 5.0);
    });

    test('Grid A* with Manhattan finds shortest path around U-barrier', () {
      const start = GridCoord(4, 2);
      const goal = GridCoord(4, 13);
      final walls = makeBarrierPreset();

      var bfs = initGridSearch(start);
      while (!bfs.done) {
        bfs = stepGridSearch(bfs, Ai1Algo.bfs, Ai1Heuristic.manhattan, goal, walls);
      }
      var astar = initGridSearch(start);
      while (!astar.done) {
        astar = stepGridSearch(astar, Ai1Algo.astar, Ai1Heuristic.manhattan, goal, walls);
      }

      expect(bfs.found, isTrue);
      expect(astar.found, isTrue);
      expect(astar.path.length, bfs.path.length);
      expect(astar.explored.length, lessThanOrEqualTo(bfs.explored.length));
    });
  });

  group('AI-1 curriculum', () {
    test('experiment metadata and assessments match website parity', () {
      expect(ai1Experiment.code, 'AI-1');
      expect(ai1Experiment.simStatus, SimStatus.live);
      expect(ai1Experiment.theory.length, 8);
      expect(ai1Experiment.procedure.length, 6);
      expect(ai1Experiment.preTest.length, 5);
      expect(ai1Experiment.postTest.length, 10);
      expect(ai1Experiment.references.length, 5);
      expect(ai1Experiment.simulationBuilder, isNotNull);
    });
  });

  group('AI-1 widget responsive layout', () {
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
                child: Ai1Simulation(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Step 1 Node'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Grid Mode (Maze)'));
        await tester.pumpAndSettle();
        expect(find.text('U-Barrier'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
