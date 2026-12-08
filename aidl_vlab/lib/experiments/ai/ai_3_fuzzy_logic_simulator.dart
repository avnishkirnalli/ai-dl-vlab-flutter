import 'package:flutter/material.dart';

import '../../data/models.dart';
import 'ai_3_sim.dart';

Widget _buildSimulation(BuildContext context, Experiment exp) =>
    const Ai3Simulation();

/// AI-3 — Independent experiment unit.
const Experiment ai3Experiment = Experiment(
  id: 42,
  code: 'AI-3',
  stage: StageId.ai,
  simStatus: SimStatus.live,
  slug: 'ai-3-fuzzy-logic-simulator',
  title: 'Fuzzy Logic Simulator',
  tagline: 'Membership functions, Mamdani rules, and defuzzification',
  level: 'Intermediate',
  topic: 'Artificial Intelligence',
  minutes: 20,
  icon: Icons.waves_rounded,
  gradient: [Color(0xFF8E24AA), Color(0xFF4A148C)],
  aim: 'Build and inspect a Mamdani fuzzy fan controller by adjusting temperature, triangular or trapezoidal membership breakpoints, IF-THEN rules, and centroid defuzzification.',
  outcomes: [
    'Fuzzify crisp inputs using triangular and trapezoidal membership curves',
    'Combine rule antecedents with fuzzy AND, OR, and NOT operators',
    'Convert aggregated fuzzy outputs back to crisp actions via centroid defuzzification',
  ],
  prerequisites: ['ST-1', 'SC-6'],
  unlocks: [],
  glossary: [
    GlossaryTerm(
      'Membership Function',
      'Curve mapping crisp values into partial truth degrees in [0, 1].',
    ),
    GlossaryTerm(
      'Fuzzification',
      'Evaluating membership degrees for crisp sensor inputs across linguistic terms.',
    ),
    GlossaryTerm(
      'Mamdani Inference',
      'Rule evaluation clipping or scaling output fuzzy sets by rule firing strength.',
    ),
    GlossaryTerm(
      'Defuzzification',
      'Computing a single crisp output (e.g., center of gravity) from an aggregated fuzzy set.',
    ),
  ],
  theory: [
    TheorySection(
      'Fuzzification and Membership Shapes',
      'Unlike crisp sets where an element is strictly in or out, a fuzzy set assigns every crisp value x a membership degree mu(x) in [0, 1]. A triangular membership function is defined by breakpoints [a, b, c] peaking at b, while a trapezoidal function [a, b, c, d] has a flat plateau of degree 1 across [b, c]. Breakpoints must stay finite, ascending, and span a positive width.',
      equation: 'mu_trap(x; a, b, c, d) = max(0, min((x-a)/(b-a), 1, (d-x)/(d-c)))',
      equationCaption:
          'At T = 15 °C with default Cold [0, 0, 20] and Warm [10, 20, 30], Cold = 0.25 and Warm = 0.50.',
    ),
    TheorySection(
      'Fuzzy Logical Operators and Rule Firing',
      'Mamdani rules map linguistic temperature terms to fan-speed consequents using IF-THEN clauses. Compound antecedents combine degrees via Zadeh operators: AND takes the minimum, OR takes the maximum, and NOT negates a degree as 1 - mu(x). Each rule\'s resulting firing strength w_k in [0, 1] determines how strongly its output set activates.',
      equation: 'AND: min(a, b),   OR: max(a, b),   NOT: 1 - a',
      equationCaption:
          'Multiple rules can fire simultaneously when input sets overlap.',
    ),
    TheorySection(
      'Mamdani Clipping and Upper-Envelope Aggregation',
      'In Mamdani implication, each rule clips its output membership function at height w_k, flattening any portion above w_k. All clipped output shapes are then aggregated across the output universe by taking their pointwise maximum (the upper envelope). If all rules fire with strength 0, the aggregate area is 0 and no output is produced.',
      equation: 'mu_agg(y) = max_k min(w_k, mu_{B_k}(y))',
      equationCaption:
          'The aggregate curve is piecewise linear across the fan-speed universe [0, 100]%.',
    ),
    TheorySection(
      'Exact Centroid Defuzzification',
      'To command a physical fan, the aggregate fuzzy set is converted back to a crisp percentage via Center of Gravity (centroid) defuzzification. Integrating each piecewise linear segment [x_0, x_1] exactly yields total area A and first moment M, giving centroid y* = M / A whenever A > 0.',
      equation: 'y* = (integral y * mu_agg(y) dy) / (integral mu_agg(y) dy)',
      equationCaption:
          'Exact trapezoidal integration avoids discretization error near steep breakpoints.',
    ),
  ],
  preTest: [
    Question(
      'What range of values can a fuzzy membership degree mu(x) take?',
      [
        'Any real number from -infinity to +infinity',
        'Only 0 or 1',
        'Any real number in [0, 1]',
        'Only negative integers',
      ],
      2,
      'Fuzzy sets generalize crisp sets by allowing partial membership in the closed unit interval [0, 1].',
    ),
    Question(
      'With default Cold [0, 0, 20] and Warm [10, 20, 30], what are the membership degrees at T = 15 °C?',
      [
        'Cold = 0.250, Warm = 0.500, Hot = 0.000',
        'Cold = 0.750, Warm = 0.250, Hot = 0.000',
        'Cold = 0.000, Warm = 1.000, Hot = 0.000',
        'Cold = 0.500, Warm = 0.500, Hot = 0.500',
      ],
      0,
      'Cold falls linearly from 1 at 0 to 0 at 20 -> (20-15)/20 = 0.25; Warm rises from 10 to 20 -> (15-10)/10 = 0.50.',
    ),
    Question(
      'Using Zadeh operators, what is the value of (0.25 AND 0.50) and (NOT 0.25)?',
      [
        'AND = 0.50, NOT = 0.25',
        'AND = 0.25, NOT = 0.75',
        'AND = 0.125, NOT = -0.25',
        'AND = 0.75, NOT = 0.50',
      ],
      1,
      'Standard fuzzy AND uses min(0.25, 0.50) = 0.25, and fuzzy NOT uses 1 - 0.25 = 0.75.',
    ),
    Question(
      'What does Mamdani clipping do to an output fuzzy set when a rule fires with strength 0.5?',
      [
        'Deletes the output set completely',
        'Caps the output membership curve at height 0.5',
        'Shifts the output curve right by 50%',
        'Multiplies the x-axis breakpoints by 0.5',
      ],
      1,
      'Mamdani min-implication truncates (clips) the output membership function at the rule\'s firing strength.',
    ),
    Question(
      'Why is defuzzification needed at the end of a fuzzy controller pipeline?',
      [
        'To turn linguistic degrees back into a single crisp control value such as fan speed %',
        'To erase the rule base after every step',
        'To convert trapezoidal sets into triangles',
        'To guarantee all rules fire with strength 1',
      ],
      0,
      'Actuators like a fan motor require a single scalar command rather than a fuzzy distribution.',
    ),
  ],
  procedure: [
    ProcedureStep(
      'At the default 15 °C, inspect the Temperature membership legend, Clipped Low/Medium curves, Aggregate area, and Fan speed readout.',
      'Cold = 0.250 and Warm = 0.500 fire Rules 1 and 2, producing an asymmetric aggregate area with a crisp centroid near 38.46%.',
    ),
    ProcedureStep(
      'Drag the Temperature slider across 0 °C, 20 °C, 30 °C, and 40 °C while watching the vertical marker and clipped output shapes.',
      'At 20 °C only Warm fires (1.000), centering the output cleanly at 50.00%; above 30 °C only Hot fires and fan speed climbs toward ~83.33%.',
    ),
    ProcedureStep(
      'Drag a circular breakpoint handle directly on the Temperature membership or Fan-speed output plot (or expand Edit breakpoints and switch a term to Trapezoid).',
      'Both the curve and the crisp Fan speed centroid update live; entering out-of-order or zero-width breakpoints triggers a validation error notice.',
    ),
    ProcedureStep(
      'In Rule base, add a new rule combining two terms with AND/OR and toggle NOT on one predicate, then compare firing strength.',
      'AND uses min, OR uses max, and NOT uses 1 - mu; removing all active rules leaves zero output area and displays "Undefined" fan speed.',
    ),
    ProcedureStep(
      'Tap Record observation across several temperatures or rule edits, then inspect View settings in the Observations table.',
      'Each row logs temperature, input membership degrees, defuzzified fan speed %, and the exact rule/breakpoint configuration.',
    ),
  ],
  simulationBuilder: _buildSimulation,
  postTest: [
    Question(
      'At T = 20 °C with the default controller, why is the Fan speed exactly 50.00%?',
      [
        'Only Warm fires (1.000), activating symmetric Medium [25, 50, 75] whose centroid is 50%',
        'All three rules fire equally at 0.333',
        'Cold and Hot cancel each other out',
        'Because 20 / 40 = 0.50 directly without using rules',
      ],
      0,
      'At 20 °C, Cold = 0, Hot = 0, Warm = 1, so only Medium [25, 50, 75] contributes and its centroid is 50%.',
    ),
    Question(
      'How does a trapezoidal membership function [a, b, c, d] differ from a triangular one [a, b, c]?',
      [
        'It has a flat plateau of membership 1.0 across the interval [b, c] instead of a single peak at b',
        'It can take values greater than 1.0',
        'It has negative membership outside [a, d]',
        'It cannot be clipped by Mamdani inference',
      ],
      0,
      'Setting b < c creates a plateau where all values in [b, c] belong with full degree 1.0.',
    ),
    Question(
      'What happens when you set all rules to fire with strength 0 (or remove every rule)?',
      [
        'Fan speed defaults to 50.00%',
        'Aggregate area is 0, so the centroid is Undefined',
        'Fan speed becomes 0.00%',
        'The simulator crashes with division by zero',
      ],
      1,
      'Centroid y* = M / A is undefined when total aggregate area A = 0.',
    ),
    Question(
      'Why does the upper-envelope aggregation take the pointwise maximum across clipped rules?',
      [
        'Because the fuzzy rules act disjunctively (if Rule 1 OR Rule 2 OR ... applies)',
        'Because minimum would always give 1.0',
        'To ignore the largest firing rule',
        'To double the area of overlapping regions',
      ],
      0,
      'Mamdani rule aggregation models "any rule can contribute" via union (max) without double-counting overlap.',
    ),
    Question(
      'Suppose Rule A says "IF Cold OR Warm THEN Medium" at T = 15 °C (Cold = 0.25, Warm = 0.50). What is Rule A\'s firing strength?',
      ['0.250', '0.500', '0.750', '0.125'],
      1,
      'Fuzzy OR takes max(0.25, 0.50) = 0.500.',
    ),
    Question(
      'In the same scenario (Cold = 0.25, Warm = 0.50), what is the firing strength of "IF NOT Cold AND Warm"?',
      ['0.250', '0.500', '0.750', '0.000'],
      1,
      'NOT Cold = 1 - 0.25 = 0.75; then min(0.75, 0.50) = 0.500.',
    ),
    Question(
      'Why do valid membership breakpoints [a, b, c] require a <= b <= c and a < c?',
      [
        'Non-ascending breakpoints invert slopes and a == c gives a zero-width set with undefined ramp slopes',
        'Because breakpoints must always be multiples of 10',
        'So that centroid is always an integer',
        'To prevent Warm from overlapping Cold',
      ],
      0,
      'Ascending points with positive total width keep the piecewise linear membership well-defined.',
    ),
    Question(
      'At T = 40 °C with default High [50, 100, 100], why is the Fan speed 83.33% rather than 100%?',
      [
        'The centroid of a right triangle from 50 to 100 peaking at 100 lies at 50 + (2/3)*(100 - 50) = 83.33%',
        'Because Hot only fires at 0.833',
        'Because Low still fires at 40 °C',
        'Due to rounding error in the slider',
      ],
      0,
      'A triangle [50, 100, 100] has area across [50, 100], so its center of gravity sits 2/3 of the way from 50 to 100.',
    ),
    Question(
      'What advantage does exact piecewise-linear trapezoidal integration have over coarse grid sampling for centroid calculation?',
      [
        'It computes exact area and first moment without sensitivity to grid step size or missed sharp peaks',
        'It makes all outputs equal to 50%',
        'It eliminates the need for clipping',
        'It only works for 2 rules',
      ],
      0,
      'Splitting at line intersections and integrating analytically gives exact moments even for narrow spikes.',
    ),
    Question(
      'If you narrow the Medium output set from [25, 50, 75] to [40, 50, 60] at T = 15 °C, what happens to the centroid?',
      [
        'Medium has smaller area relative to Low, shifting the centroid slightly toward Low',
        'Medium has larger area, shifting the centroid to 100%',
        'The centroid never depends on output set widths',
        'The temperature degrees Cold and Warm change',
      ],
      0,
      'Centroid weights each clipped region by its area, so narrowing Medium reduces its pull relative to clipped Low.',
    ),
  ],
  references: [
    Reference(
      'Fuzzy Sets',
      'Lotfi A. Zadeh (1965) — Information and Control, 8(3), 338–353',
    ),
    Reference(
      'Application of Fuzzy Algorithms for Control of Simple Dynamic Plant',
      'Ebrahim H. Mamdani (1974) — Proceedings of the IEE, 121(12)',
    ),
    Reference(
      'Fuzzy Logic with Engineering Applications',
      'Timothy J. Ross — Wiley (4th ed.)',
    ),
    Reference(
      'SPIT AI-DL Virtual Lab: AI-3 Reference Simulation',
      'AI-DL-Virtual-Lab (complete-project)',
    ),
  ],
);
