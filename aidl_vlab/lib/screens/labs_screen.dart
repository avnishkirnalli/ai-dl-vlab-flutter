import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/experiments.dart';
import '../data/models.dart';
import '../data/stages.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'experiment_screen.dart';

class LabsScreen extends StatefulWidget {
  const LabsScreen({super.key});
  @override
  State<LabsScreen> createState() => _LabsScreenState();
}

class _LabsScreenState extends State<LabsScreen> {
  String query = '';
  StageId? selectedStage;
  String filter = 'All';
  bool byStage = true;
  static const filters = [
    'All',
    'Live simulation',
    'Precomputed demonstration',
    'Coming Soon',
    'Beginner',
    'Intermediate',
    'Advanced',
    '≤ 20 min',
  ];

  bool _match(Experiment e) {
    final q = query.trim().toLowerCase();
    if (q.isNotEmpty) {
      final stage = stageById[e.stage]!;
      final matchesText =
          e.title.toLowerCase().contains(q) ||
          e.code.toLowerCase().contains(q) ||
          e.tagline.toLowerCase().contains(q) ||
          stage.title.toLowerCase().contains(q) ||
          stage.shortTitle.toLowerCase().contains(q) ||
          e.keyTerms.any((k) => k.toLowerCase().contains(q));
      if (!matchesText) return false;
    }
    if (selectedStage != null && e.stage != selectedStage) return false;
    return switch (filter) {
      'All' => true,
      'Live simulation' => e.simStatus == SimStatus.live,
      'Precomputed demonstration' => e.simStatus == SimStatus.precomputed,
      'Coming Soon' => e.simStatus == SimStatus.comingSoon,
      'Beginner' || 'Intermediate' || 'Advanced' => e.level == filter,
      '≤ 20 min' => e.minutes <= 20,
      _ => true,
    };
  }

  List<Widget> _stageSlivers(List<Experiment> list) => [
    for (final stage in stages)
      if (list.any((e) => e.stage == stage.id))
        SliverList.list(
          children: [
            Builder(
              builder: (_) {
                final stageExps = list.where((e) => e.stage == stage.id).toList();
                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  child: Row(
                    children: [
                      Icon(stage.icon, color: stage.accentColor, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          stage.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${stageExps.length} ${stageExps.length == 1 ? 'lab' : 'labs'}',
                        style: const TextStyle(color: AppColors.muted, fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                );
              },
            ),
            for (final (i, exp) in list.where((e) => e.stage == stage.id).indexed)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                child: ExperimentCard(exp: exp, order: i + 1),
              ),
          ],
        ),
    const SliverToBoxAdapter(child: SizedBox(height: 16)),
  ];

  @override
  Widget build(BuildContext context) {
    final list = experiments.where(_match).toList();
    final textScale = math.max(1.0, MediaQuery.textScalerOf(context).scale(12.0) / 12.0);
    final chipRailHeight = 46 + (textScale - 1.0) * 18;
    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
              child: Row(
                children: [
                  Expanded(child: Text('Experiments', style: Theme.of(context).textTheme.headlineMedium)),
                  IconButton(
                    tooltip: byStage ? 'Show as list' : 'Group by stage',
                    onPressed: () => setState(() => byStage = !byStage),
                    icon: Icon(byStage ? Icons.view_agenda_rounded : Icons.route_rounded, color: AppColors.maroon),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: TextField(
                onChanged: (v) => setState(() => query = v),
                decoration: InputDecoration(
                  hintText: 'Search ${experiments.length} labs, codes, stages, terms…',
                  prefixIcon: const Icon(Icons.search_rounded),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: AppColors.maroon, width: 1.6),
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: chipRailHeight,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
                scrollDirection: Axis.horizontal,
                itemCount: stages.length + 1,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  if (i == 0) {
                    final sel = selectedStage == null;
                    return ChoiceChip(
                      label: const Text('All stages'),
                      selected: sel,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => selectedStage = null),
                      selectedColor: AppColors.ink,
                      backgroundColor: Colors.white,
                      labelStyle: TextStyle(color: sel ? Colors.white : AppColors.ink, fontWeight: FontWeight.w700, fontSize: 13),
                      side: BorderSide(color: sel ? AppColors.ink : AppColors.line),
                    );
                  }
                  final stage = stages[i - 1];
                  final sel = selectedStage == stage.id;
                  return ChoiceChip(
                    label: Text('${stage.codePrefix} · ${stage.shortTitle}'),
                    selected: sel,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => selectedStage = sel ? null : stage.id),
                    selectedColor: stage.accentColor,
                    backgroundColor: Colors.white,
                    labelStyle: TextStyle(color: sel ? Colors.white : stage.accentColor, fontWeight: FontWeight.w700, fontSize: 13),
                    side: BorderSide(color: sel ? stage.accentColor : stage.accentColor.withValues(alpha: 0.35)),
                  );
                },
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: chipRailHeight,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
                scrollDirection: Axis.horizontal,
                itemCount: filters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final f = filters[i];
                  final sel = f == filter;
                  return ChoiceChip(
                    label: Text(f),
                    selected: sel,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => filter = f),
                    selectedColor: AppColors.maroon,
                    backgroundColor: Colors.white,
                    labelStyle: TextStyle(color: sel ? Colors.white : AppColors.maroon, fontWeight: FontWeight.w700, fontSize: 13),
                    side: BorderSide(color: sel ? AppColors.maroon : AppColors.maroon.withValues(alpha: 0.35)),
                  );
                },
              ),
            ),
          ),
          if (list.isEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.search_off_rounded, size: 48, color: AppColors.muted),
                    SizedBox(height: 8),
                    Text('No labs match your search', style: TextStyle(color: AppColors.muted)),
                  ],
                ),
              ),
            )
          else if (byStage)
            ..._stageSlivers(list)
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
              sliver: SliverList.separated(
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, i) => FadeSlideIn(
                  index: i.clamp(0, 6),
                  child: ExperimentCard(exp: list[i]),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class ExperimentCard extends StatelessWidget {
  final Experiment exp;
  final int? order;
  const ExperimentCard({super.key, required this.exp, this.order});

  @override
  Widget build(BuildContext context) {
    final p = AppScope.of(context).of(exp.slug);
    final stage = stageById[exp.stage]!;
    final statusColor = switch (exp.simStatus) {
      SimStatus.live => AppColors.right,
      SimStatus.precomputed => AppColors.tip,
      SimStatus.comingSoon => AppColors.muted,
    };
    return AppCard(
      onTap: () => openExperiment(context, exp, step: p.started && !p.completed ? p.lastStep : null),
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              ExperimentThumb(exp, size: 62, heroTag: 'thumb-${exp.slug}'),
              if (order != null)
                Positioned(
                  left: -6,
                  top: -6,
                  child: CircleAvatar(
                    radius: 11,
                    backgroundColor: AppColors.ink,
                    child: Text(
                      '$order',
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exp.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                ),
                const SizedBox(height: 2),
                Text(
                  exp.tagline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Pill(exp.code, color: stage.accentColor),
                    Pill(
                      exp.hasSimulation ? exp.simStatus.label : 'Coming Soon',
                      color: exp.hasSimulation ? statusColor : AppColors.muted,
                    ),
                    LevelPill(exp.level),
                    Pill('${exp.minutes} min', color: AppColors.muted, icon: Icons.schedule_rounded),
                    StatusText(fraction: p.fraction, completed: p.completed),
                  ],
                ),
              ],
            ),
          ),
          if (p.bookmarked) const Icon(Icons.bookmark_rounded, color: AppColors.maroon, size: 20),
          const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
        ],
      ),
    );
  }
}
