import '../experiments/ai/ai_stage.dart';
import '../experiments/dl/dl_stage.dart';
import '../experiments/ma/ma_stage.dart';
import '../experiments/ml/ml_stage.dart';
import '../experiments/sc/sc_stage.dart';
import '../experiments/st/st_stage.dart';
import 'models.dart';
import 'stages.dart';

final List<Experiment> experiments = List<Experiment>.unmodifiable([
  ...maExperiments,
  ...stExperiments,
  ...scExperiments,
  ...mlExperiments,
  ...dlExperiments,
  ...aiExperiments,
]);

final Map<String, Experiment> experimentBySlug = Map<String, Experiment>.unmodifiable({
  for (final e in experiments) e.slug: e,
});

final Map<String, Experiment> experimentByCode = Map<String, Experiment>.unmodifiable({
  for (final e in experiments) e.code: e,
});

List<Experiment> experimentsForStage(StageId stage) =>
    experiments.where((e) => e.stage == stage).toList(growable: false);

List<Experiment> get implementedExperiments =>
    experiments.where((e) => e.simStatus != SimStatus.comingSoon).toList(growable: false);

/// 6-stage compatibility projection for UI widgets transitioning from the old 4-path model.
final List<LearningPath> learningPaths = List<LearningPath>.unmodifiable([
  for (final s in stages)
    LearningPath(
      s.shortTitle,
      switch (s.id) {
        StageId.ma || StageId.st => 'Beginner · Advanced',
        StageId.sc || StageId.ml => 'Beginner · Intermediate',
        StageId.dl => 'Intermediate · Advanced',
        StageId.ai => 'Beginner · Advanced',
      },
      s.description,
      s.icon,
      [for (final e in experimentsForStage(s.id)) e.slug],
      s.accentColor,
    ),
]);

const dailyBytes = [
  ('Did you know?', 'A 2x2 matrix is completely determined by where it sends the two unit basis vectors e1 = (1,0) and e2 = (0,1).'),
  ('Quick tip', 'With Polyak momentum, gradient descent can roll right over shallow local minima that trap vanilla SGD.'),
  ('Fun fact', 'In MobileNetV2, depthwise separable convolutions cut multiply-adds by ~8–9× compared to standard 3×3 convolutions.'),
  ('Viva prep', 'Always check whether an experiment uses live on-device TFLite inference or precomputed layer montages!'),
];
