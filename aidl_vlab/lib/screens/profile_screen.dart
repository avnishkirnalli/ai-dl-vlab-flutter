import 'package:flutter/material.dart';

import '../data/experiments.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'experiment_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool offline = true;
  bool reminders = true;
  String lang = 'EN';

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final bookmarks = experiments.where((e) => s.of(e.slug).bookmarked).toList();
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        children: [
          Text('Profile', style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: const LinearGradient(
                colors: [Color(0xFFB71C1C), AppColors.maroon, AppColors.maroonDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: Colors.white,
                  child: Text(
                    s.userName[0],
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.maroon),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${s.userName} Sharma',
                        style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                      ),
                      Text('priya.sharma@spit.ac.in', style: TextStyle(color: Colors.white.withValues(alpha: 0.8))),
                      const SizedBox(height: 6),
                      const Wrap(
                        spacing: 6,
                        children: [
                          Pill('Student', color: Colors.white, icon: Icons.school_rounded),
                          Pill('TE Comps · Sem 5', color: Colors.white),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(color: AppColors.cream, borderRadius: BorderRadius.circular(10)),
                  alignment: Alignment.center,
                  child: const Text(
                    'G',
                    style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.tip, fontSize: 18),
                  ),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Signed in with Google', style: TextStyle(fontWeight: FontWeight.w700)),
                      Text('Progress syncs with vlab.spit.ac.in', style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
                    ],
                  ),
                ),
                const Icon(Icons.cloud_done_rounded, color: AppColors.right),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _Group(
            title: 'Bookmarks',
            children: [
              if (bookmarks.isEmpty)
                const ListTile(
                  leading: Icon(Icons.bookmark_border_rounded),
                  title: Text('No bookmarks yet'),
                  subtitle: Text('Tap the bookmark icon inside any lab'),
                ),
              for (final e in bookmarks)
                ListTile(
                  onTap: () => openExperiment(context, e),
                  leading: ExperimentThumb(e, size: 36),
                  title: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                ),
            ],
          ),
          _Group(
            title: 'Settings',
            children: [
              SwitchListTile.adaptive(
                value: offline,
                onChanged: (v) => setState(() => offline = v),
                activeTrackColor: AppColors.maroon,
                secondary: const Icon(Icons.download_for_offline_rounded, color: AppColors.maroon),
                title: const Text('Offline mode', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(offline ? 'Theory + tests for 13 labs · 4.2 MB' : 'Download theory and tests'),
              ),
              SwitchListTile.adaptive(
                value: reminders,
                onChanged: (v) => setState(() => reminders = v),
                activeTrackColor: AppColors.maroon,
                secondary: const Icon(Icons.notifications_active_rounded, color: AppColors.maroon),
                title: const Text('Study reminders', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Daily at 7:00 PM'),
              ),
              ListTile(
                leading: const Icon(Icons.translate_rounded, color: AppColors.maroon),
                title: const Text('Language', style: TextStyle(fontWeight: FontWeight.w700)),
                trailing: SegmentedButton<String>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    selectedBackgroundColor: AppColors.maroon,
                    selectedForegroundColor: Colors.white,
                    visualDensity: VisualDensity.compact,
                  ),
                  segments: const [
                    ButtonSegment(value: 'EN', label: Text('EN')),
                    ButtonSegment(value: 'HI', label: Text('हि')),
                  ],
                  selected: {lang},
                  onSelectionChanged: (v) => setState(() => lang = v.first),
                ),
              ),
            ],
          ),
          _Group(
            title: 'Help',
            children: [
              ListTile(
                leading: const Icon(Icons.info_outline_rounded, color: AppColors.maroon),
                title: const Text('About AI-DL Virtual Lab', style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () => showAboutDialog(
                  context: context,
                  applicationName: 'AI-DL Virtual Lab',
                  applicationVersion: '0.1.0 (demo)',
                  applicationIcon: const Icon(Icons.science_rounded, color: AppColors.maroon, size: 40),
                  children: const [Text('AIDL Virtual Lab Fellowship 2026 · Sardar Patel Institute of Technology, Mumbai.')],
                ),
              ),
              ListTile(
                leading: const Icon(Icons.flag_outlined, color: AppColors.maroon),
                title: const Text('Report a problem', style: TextStyle(fontWeight: FontWeight.w700)),
                onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Report form coming soon'))),
              ),
              ListTile(
                leading: const Icon(Icons.restart_alt_rounded, color: AppColors.wrong),
                title: const Text(
                  'Reset progress',
                  style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.wrong),
                ),
                onTap: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('Reset all progress?'),
                      content: const Text('This clears steps, scores and bookmarks on this device.'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
                        FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Reset')),
                      ],
                    ),
                  );
                  if (ok == true) s.resetAll();
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Center(
            child: Text('Made with ♥ at SPIT · v0.1.0', style: TextStyle(color: AppColors.muted, fontSize: 12.5)),
          ),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Group({required this.title, required this.children});
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 20, 0, 8),
          child: Text(
            title.toUpperCase(),
            style: const TextStyle(fontSize: 12, letterSpacing: 1.2, fontWeight: FontWeight.w800, color: AppColors.muted),
          ),
        ),
        Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppColors.line),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(children: children),
        ),
      ],
    );
  }
}
