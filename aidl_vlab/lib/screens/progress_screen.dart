import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/experiments.dart';
import '../data/models.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'experiment_screen.dart';
import 'path_screen.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final textScale = math.max(1.0, MediaQuery.textScalerOf(context).scale(12.0) / 12.0);
    final overall = experiments.isEmpty ? 0.0 : s.stepsDone / (experiments.length * 7);
    final badges = s.badges;
    final earned = badges.where((b) => b.earned).length;
    // dummy weekly activity (minutes); today = last
    const week = [25, 40, 10, 55, 30, 0, 35];
    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final today = DateTime.now().weekday - 1;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          Text('Your progress', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 16),
          AppCard(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                ProgressRing(
                  value: overall,
                  size: 108,
                  stroke: 11,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${(overall * 100).round()}%',
                            maxLines: 1,
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
                          ),
                          const Text(
                            'overall',
                            maxLines: 1,
                            style: TextStyle(color: AppColors.muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Line(Icons.check_circle_rounded, AppColors.right, '${s.completedCount} completed'),
                      _Line(Icons.timelapse_rounded, AppColors.gold, '${s.inProgressCount} in progress'),
                      _Line(Icons.grade_rounded, AppColors.tip, '${(s.averageScore * 100).round()}% avg. score'),
                      _Line(Icons.local_fire_department_rounded, const Color(0xFFF4511E), '${s.streak}-day streak'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Expanded(
                      child: Text(
                        'This week',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                      ),
                    ),
                    SizedBox(width: 8),
                    Text(
                      '195 min',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.maroon),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 128 + (textScale - 1.0) * 40,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < 7; i++)
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                week[i] == 0 ? '' : '${week[i]}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 10.5, color: AppColors.muted, fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              Expanded(
                                child: LayoutBuilder(
                                  builder: (_, constraints) {
                                    final barScale = math.min(1.0, math.max(4.0, constraints.maxHeight) / 72.0);
                                    return Align(
                                      alignment: Alignment.bottomCenter,
                                      child: TweenAnimationBuilder<double>(
                                        tween: Tween(begin: 0, end: week[i] / 60),
                                        duration: Duration(milliseconds: 600 + i * 80),
                                        curve: Curves.easeOutCubic,
                                        builder: (_, v, _) => Container(
                                          height: (4 + 68 * v) * barScale,
                                          margin: const EdgeInsets.symmetric(horizontal: 7),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(8),
                                            gradient: LinearGradient(
                                              begin: Alignment.bottomCenter,
                                              end: Alignment.topCenter,
                                              colors: i == today
                                                  ? [AppColors.maroon, AppColors.maroonLight]
                                                  : [AppColors.blush, const Color(0xFFF4C7C3)],
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                days[i],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: i == today ? FontWeight.w900 : FontWeight.w600,
                                  color: i == today ? AppColors.maroon : AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SectionHeaderInline('Learning stages'),
          for (final (i, p) in learningPaths.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PathScreen(path: p))),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Icon(p.icon, color: p.color),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text('Stage ${i + 1}: ${p.name}', style: const TextStyle(fontWeight: FontWeight.w800)),
                              ),
                              Text(
                                '${(s.pathProgress(p) * 100).round()}%',
                                style: TextStyle(fontWeight: FontWeight.w800, color: p.color),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          AnimatedBar(value: s.pathProgress(p), color: p.color),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          SectionHeaderInline('Badges', trailing: '$earned / ${badges.length}'),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: badges.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 12,
              crossAxisSpacing: 10,
              mainAxisExtent: 116.0 + (textScale - 1.0) * 44.0,
            ),
            itemBuilder: (_, i) => _BadgeTile(badges[i]),
          ),
          const SectionHeaderInline('Certificates'),
          for (final p in learningPaths) _CertificateTile(path: p, progress: s.pathProgress(p)),
          const SectionHeaderInline('Scores'),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Material(
              type: MaterialType.transparency,
              child: Column(
                children: [
                  for (final e in experiments.where((e) => s.of(e.slug).started)) ...[
                    Builder(
                      builder: (_) {
                        final p = s.of(e.slug);
                        final best = p.bestPost;
                        return ListTile(
                          onTap: () => openExperiment(context, e),
                          leading: ExperimentThumb(e, size: 38),
                          title: Text(e.shortTitle, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('${p.done.length}/7 steps · ${p.attempts} attempt(s)'),
                          trailing: Text(
                            best == null || e.postTest.isEmpty ? '—' : '$best/${e.postTest.length}',
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: AppColors.maroon),
                          ),
                        );
                      },
                    ),
                  ],
                  if (experiments.every((e) => !s.of(e.slug).started))
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Text('Start a lab to see your scores here.', style: TextStyle(color: AppColors.muted)),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SectionHeaderInline extends StatelessWidget {
  final String title;
  final String? trailing;
  const SectionHeaderInline(this.title, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(0, 24, 0, 10),
    child: Row(
      children: [
        Expanded(child: Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 19))),
        if (trailing != null)
          Text(
            trailing!,
            style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.muted),
          ),
      ],
    ),
  );
}

class _Line extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  const _Line(this.icon, this.color, this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    ),
  );
}

class _BadgeTile extends StatelessWidget {
  final Achievement b;
  const _BadgeTile(this.b);
  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: b.description,
      triggerMode: TooltipTriggerMode.tap,
      child: Column(
        children: [
          SizedBox(
            width: 56,
            height: 56,
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: b.earned
                    ? LinearGradient(
                        colors: [b.color.withValues(alpha: 0.75), b.color],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                color: b.earned ? null : AppColors.line,
                boxShadow: b.earned
                    ? [BoxShadow(color: b.color.withValues(alpha: 0.35), blurRadius: 12, offset: const Offset(0, 5))]
                    : null,
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(b.icon, color: b.earned ? Colors.white : AppColors.muted.withValues(alpha: 0.5), size: 26),
                  if (!b.earned) const Positioned(right: 4, bottom: 4, child: Icon(Icons.lock_rounded, size: 13, color: AppColors.muted)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: Text(
              b.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: b.earned ? AppColors.ink : AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _CertificateTile extends StatelessWidget {
  final LearningPath path;
  final double progress;
  const _CertificateTile({required this.path, required this.progress});
  @override
  Widget build(BuildContext context) {
    final unlocked = progress >= 1;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: unlocked ? const Color(0xFFFFF8E1) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: unlocked ? AppColors.gold : AppColors.line, width: unlocked ? 1.6 : 1),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 40,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: unlocked ? AppColors.gold : AppColors.line, width: 2),
                color: Colors.white,
              ),
              child: Icon(
                unlocked ? Icons.workspace_premium_rounded : Icons.lock_outline_rounded,
                color: unlocked ? AppColors.gold : AppColors.muted,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${path.name} certificate', style: const TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(
                    unlocked ? 'Unlocked · tap to download' : '${(progress * 100).round()}% of path complete',
                    style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            if (unlocked) const Icon(Icons.download_rounded, color: AppColors.gold),
          ],
        ),
      ),
    );
  }
}
