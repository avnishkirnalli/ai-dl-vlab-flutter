import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets/common.dart';

/// About screen mirroring `AI-DL-Virtual-Lab/app/about/page.tsx`.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(title: const Text('About the Lab')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  colors: [Color(0xFFB71C1C), AppColors.maroon, AppColors.maroonDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'ABOUT THE LAB',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Make difficult ideas observable.',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'AI-DL Virtual Lab is an educational companion for exploring Mathematics, Statistics, Soft Computing, Machine Learning, Deep Learning, and AI through guided concepts and interactive experiments.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 13.5,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _SectionCard(
              kicker: 'PROJECT OVERVIEW',
              title: 'A virtual laboratory for the questions behind the models.',
              body:
                  'AI topics can feel abstract when learners only encounter formulas, definitions, or finished outputs. This project makes the reasoning visible: what a method assumes, which inputs matter, and how a change affects its behaviour.',
            ),
            const SizedBox(height: 12),
            _SectionCard(
              kicker: 'VISION & MISSION',
              title: 'More confident, more curious technical learners.',
              body:
                  'Create a clear, approachable space where students can build intuition about AI and data concepts by moving between explanation, experimentation, and reflection.',
            ),
            const SizedBox(height: 12),
            const _SectionTitle('LEARNING APPROACH'),
            const SizedBox(height: 8),
            const _StepTile(
              number: '01',
              title: 'Theory',
              copy: 'A concise concept frame gives each investigation its vocabulary and assumptions.',
            ),
            const SizedBox(height: 8),
            const _StepTile(
              number: '02',
              title: 'Experiment',
              copy: 'Interactive simulations let learners change inputs and observe behaviour directly.',
            ),
            const SizedBox(height: 8),
            const _StepTile(
              number: '03',
              title: 'Reflection',
              copy: 'Pre- and post-tests help learners compare expectations with observations.',
            ),
            const SizedBox(height: 16),
            const _SectionTitle('WHAT EXISTS TODAY'),
            const SizedBox(height: 8),
            const _FeatureTile(
              badge: 'Implemented',
              isCurrent: true,
              title: 'Guided experiment structure',
              copy: 'Consistent flow through aim, theory, pre-test, procedure, simulation, post-test, and references.',
            ),
            const SizedBox(height: 8),
            const _FeatureTile(
              badge: 'Implemented',
              isCurrent: true,
              title: 'Supabase Email Authentication & Profile',
              copy: 'Sign in with Email & Password to manage your lab profile linked with the shared web project.',
            ),
            const SizedBox(height: 8),
            const _FeatureTile(
              badge: 'Planned',
              isCurrent: false,
              title: 'Cross-device progress sync',
              copy: 'Lab progress, quiz scores, and bookmarks are stored locally on this device until backend progress tables are added.',
            ),
            const SizedBox(height: 16),
            _SectionCard(
              kicker: 'INSTITUTION',
              title: 'Sardar Patel Institute of Technology',
              body: 'AIDL Virtual Lab Fellowship 2026 · Mumbai, India.',
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11.5,
          letterSpacing: 1.2,
          fontWeight: FontWeight.w800,
          color: AppColors.muted,
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String kicker;
  final String title;
  final String body;
  const _SectionCard({
    required this.kicker,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            kicker,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              color: AppColors.maroon,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: const TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.muted,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  final String number;
  final String title;
  final String copy;
  const _StepTile({
    required this.number,
    required this.title,
    required this.copy,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.blush,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Text(
              number,
              style: const TextStyle(
                color: AppColors.maroon,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  copy,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.muted,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  final String badge;
  final bool isCurrent;
  final String title;
  final String copy;
  const _FeatureTile({
    required this.badge,
    required this.isCurrent,
    required this.title,
    required this.copy,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: isCurrent ? AppColors.rightBg : AppColors.cream,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              badge.toUpperCase(),
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: isCurrent ? AppColors.right : AppColors.muted,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 3),
          Text(
            copy,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.muted,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
