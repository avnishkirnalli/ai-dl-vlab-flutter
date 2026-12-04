import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/experiments.dart';
import '../data/stages.dart';
import '../theme.dart';

Widget buildSimulation(Experiment exp) {
  final builder = exp.simulationBuilder;
  if (builder != null) {
    return Builder(builder: (context) => builder(context, exp));
  }
  return ComingSoonSimPlaceholder(exp: exp, isPendingBuild: exp.simStatus != SimStatus.comingSoon);
}

class ComingSoonSimPlaceholder extends StatelessWidget {
  final Experiment exp;
  final bool isPendingBuild;

  const ComingSoonSimPlaceholder({
    super.key,
    required this.exp,
    this.isPendingBuild = false,
  });

  @override
  Widget build(BuildContext context) {
    final stage = stageById[exp.stage]!;
    final badgeText = isPendingBuild ? 'Coming Soon · ${exp.simStatus.label}' : exp.simStatus.label;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
        boxShadow: const [BoxShadow(color: Color(0x0D000000), blurRadius: 18, offset: Offset(0, 6))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: exp.gradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(exp.icon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${exp.code} · ${stage.shortTitle}',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: stage.accentColor),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      exp.title,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: isPendingBuild ? AppColors.tipBg : const Color(0xFFF0ECE6),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isPendingBuild ? Icons.construction_rounded : Icons.schedule_rounded,
                  size: 14,
                  color: isPendingBuild ? AppColors.tip : AppColors.muted,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    badgeText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isPendingBuild ? AppColors.tip : AppColors.muted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: isPendingBuild ? AppColors.tipBg : AppColors.cream,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: isPendingBuild ? AppColors.tip.withValues(alpha: 0.2) : AppColors.line),
            ),
            child: Text(
              isPendingBuild
                  ? 'Simulation placeholder — the interactive ${exp.code} module is ready to be connected here.'
                  : 'Planned experiment — interactive simulation coming soon. Explore the overview, objectives, and prerequisites below.',
              style: TextStyle(
                fontSize: 13,
                height: 1.35,
                color: isPendingBuild ? const Color(0xFF174EA6) : AppColors.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            exp.aim,
            style: const TextStyle(fontSize: 14.5, height: 1.45, color: AppColors.ink),
          ),
          if (exp.outcomes.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text(
              'Learning Objectives',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.muted),
            ),
            const SizedBox(height: 6),
            for (final o in exp.outcomes)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check_circle_outline_rounded, size: 15, color: stage.accentColor),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(o, style: const TextStyle(fontSize: 13.5, height: 1.35)),
                    ),
                  ],
                ),
              ),
          ],
          if (exp.prerequisites.isNotEmpty || exp.unlocks.isNotEmpty) ...[
            const SizedBox(height: 12),
            if (exp.prerequisites.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  'Prerequisites: ${exp.prerequisites.map((c) => experimentByCode[c] != null ? '$c: ${experimentByCode[c]!.title}' : c).join(' · ')}',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.muted, height: 1.35),
                ),
              ),
            if (exp.unlocks.isNotEmpty)
              Text(
                'Unlocks: ${exp.unlocks.map((c) => experimentByCode[c] != null ? '$c: ${experimentByCode[c]!.title}' : c).join(' · ')}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.muted, height: 1.35),
              ),
          ],
        ],
      ),
    );
  }
}
