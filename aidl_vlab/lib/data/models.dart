import 'package:flutter/material.dart';

enum StageId { ma, st, sc, ml, dl, ai }

class Stage {
  final StageId id;
  final int number;
  final String codePrefix;
  final String title;
  final String shortTitle;
  final String description;
  final Color accentColor;
  final List<Color> gradient;
  final IconData icon;

  const Stage({
    required this.id,
    required this.number,
    required this.codePrefix,
    required this.title,
    required this.shortTitle,
    required this.description,
    required this.accentColor,
    required this.gradient,
    required this.icon,
  });
}

enum SimStatus { live, precomputed, comingSoon }

extension SimStatusX on SimStatus {
  String get label => switch (this) {
    SimStatus.live => 'Live simulation',
    SimStatus.precomputed => 'Precomputed demonstration',
    SimStatus.comingSoon => 'Coming Soon',
  };
}

class GlossaryTerm {
  final String term;
  final String definition;
  const GlossaryTerm(this.term, this.definition);
}

class Question {
  final String text;
  final List<String> options;
  final int answer;
  final String explanation;
  const Question(this.text, this.options, this.answer, this.explanation);
}

class TheorySection {
  final String heading;
  final String body;
  final String? equation;
  final String? equationCaption;
  final String? diagramId;
  const TheorySection(
    this.heading,
    this.body, {
    this.equation,
    this.equationCaption,
    this.diagramId,
  });
}

class ProcedureStep {
  final String action;
  final String expected;
  const ProcedureStep(this.action, this.expected);
}

class Reference {
  final String title;
  final String source;
  const Reference(this.title, this.source);
}

class LabContent {
  final List<String> outcomes;
  final List<TheorySection> theory;
  final List<GlossaryTerm> glossary;
  final List<Question> preTest;
  final List<ProcedureStep> procedure;
  final List<Question> postTest;
  final List<Reference> references;

  const LabContent({
    this.outcomes = const [],
    this.theory = const [],
    this.glossary = const [],
    this.preTest = const [],
    this.procedure = const [],
    this.postTest = const [],
    this.references = const [],
  });
}

typedef SimBuilder = Widget Function(BuildContext context, Experiment exp);

class Experiment {
  final int id;
  final String code;
  final StageId stage;
  final SimStatus simStatus;
  final String slug;
  final String title;
  final String tagline;
  final String level;
  final String topic;
  final int minutes;
  final IconData icon;
  final List<Color> gradient;
  final bool usesCamera;

  // 1. Aim
  final String aim;
  final List<String> outcomes;
  final List<String> prerequisites;
  final List<String> unlocks;
  // 2. Theory
  final List<TheorySection> theory;
  final List<GlossaryTerm> glossary;
  // 3. Pre-test
  final List<Question> preTest;
  // 4. Procedure
  final List<ProcedureStep> procedure;
  // 5. Simulation
  final SimBuilder? simulationBuilder;
  // 6. Post-test
  final List<Question> postTest;
  // 7. References
  final List<Reference> references;

  List<String> get keyTerms => glossary.map((g) => g.term).toList();
  bool get hasSimulation => simulationBuilder != null;

  const Experiment({
    required this.id,
    required this.code,
    required this.stage,
    required this.simStatus,
    required this.slug,
    required this.title,
    required this.tagline,
    required this.level,
    required this.topic,
    required this.minutes,
    required this.icon,
    required this.gradient,
    this.usesCamera = false,
    required this.aim,
    required this.outcomes,
    required this.prerequisites,
    required this.unlocks,
    this.theory = const [],
    required this.glossary,
    this.preTest = const [],
    this.procedure = const [],
    this.simulationBuilder,
    this.postTest = const [],
    this.references = const [],
  });

  Experiment copyWithContent(LabContent content) => Experiment(
    id: id,
    code: code,
    stage: stage,
    simStatus: simStatus,
    slug: slug,
    title: title,
    tagline: tagline,
    level: level,
    topic: topic,
    minutes: minutes,
    icon: icon,
    gradient: gradient,
    usesCamera: usesCamera,
    aim: aim,
    outcomes: content.outcomes.isNotEmpty ? content.outcomes : outcomes,
    prerequisites: prerequisites,
    unlocks: unlocks,
    theory: content.theory.isNotEmpty ? content.theory : theory,
    glossary: content.glossary.isNotEmpty ? content.glossary : glossary,
    preTest: content.preTest.isNotEmpty ? content.preTest : preTest,
    procedure: content.procedure.isNotEmpty ? content.procedure : procedure,
    simulationBuilder: simulationBuilder,
    postTest: content.postTest.isNotEmpty ? content.postTest : postTest,
    references: content.references.isNotEmpty ? content.references : references,
  );
}

class LearningPath {
  final String name;
  final String level;
  final String blurb;
  final IconData icon;
  final List<String> slugs;
  final Color color;
  const LearningPath(this.name, this.level, this.blurb, this.icon, this.slugs, this.color);
}

/// The fixed 7-step format every experiment follows.
enum LabStep { aim, theory, preTest, procedure, simulation, postTest, references }

extension LabStepX on LabStep {
  String get label => const ['Aim', 'Theory', 'Pre-test', 'Procedure', 'Simulation', 'Post-test', 'References'][index];

  String get hint => const [
    'What you\'ll learn',
    'Read + study',
    '5 quick Qs',
    'Steps to follow',
    'Do it yourself',
    'Test + explanations',
    'Learn more',
  ][index];

  IconData get icon => const [
    Icons.flag_rounded,
    Icons.menu_book_rounded,
    Icons.quiz_outlined,
    Icons.format_list_numbered_rounded,
    Icons.science_rounded,
    Icons.fact_check_rounded,
    Icons.library_books_rounded,
  ][index];
}

extension ExperimentX on Experiment {
  String get shortTitle => title;
}
