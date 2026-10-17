import 'package:flutter/material.dart';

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
  const TheorySection(this.heading, this.body, {this.equation, this.equationCaption});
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

class Experiment {
  final int id;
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
  // 2. Theory
  final List<TheorySection> theory;
  final List<String> keyTerms;
  // 3. Pre-test
  final List<Question> preTest;
  // 4. Procedure
  final List<ProcedureStep> procedure;
  // 6. Post-test
  final List<Question> postTest;
  // 7. References
  final List<Reference> references;

  const Experiment({
    required this.id,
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
    required this.theory,
    required this.keyTerms,
    required this.preTest,
    required this.procedure,
    required this.postTest,
    required this.references,
  });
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
    'Read + watch',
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
  String get shortTitle =>
      const {
        'linear-regression': 'Linear Regression',
        'knn': 'KNN',
        'svm': 'SVM',
        'kmeans': 'K-Means',
        'cnn': 'CNN',
        'ocr': 'OCR',
        'yolo': 'YOLO',
      }[slug] ??
      title;
}
