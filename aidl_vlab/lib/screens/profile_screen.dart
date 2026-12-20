import 'package:flutter/material.dart';

import '../data/experiments.dart';
import '../services/auth_service.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'about_screen.dart';
import 'auth_screen.dart';
import 'contact_screen.dart';
import 'experiment_screen.dart';
import 'team_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool offline = true;
  bool reminders = true;

  Future<void> _openAuth({bool register = false}) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AuthScreen(initialRegister: register),
      ),
    );
  }

  Future<void> _editName(AuthService auth, String currentName) async {
    final updated = await showDialog<String>(
      context: context,
      builder: (_) => _EditNameDialog(initialName: currentName),
    );
    if (updated == null || updated.isEmpty) return;

    final ok = await auth.updateFullName(updated);
    if (!mounted) return;
    final msg = ok
        ? 'Profile name updated.'
        : (auth.errorMessage ?? 'Could not update profile name.');
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _confirmSignOut(AuthService auth) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text(
          'Your local lab progress will remain on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await auth.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final auth = AuthScope.maybeOf(context);
    final profile = auth?.profile;
    final isSignedIn = profile != null;
    final bookmarks = experiments.where((e) => s.of(e.slug).bookmarked).toList();

    final displayName = isSignedIn ? profile.displayName : 'Guest Learner';
    final initial = displayName.isEmpty ? '?' : displayName[0].toUpperCase();
    final subtitle = isSignedIn
        ? profile.email
        : 'Sign in with your email to sync your profile';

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
                  radius: 30,
                  backgroundColor: Colors.white,
                  child: Text(
                    initial,
                    style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                      color: AppColors.maroon,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (isSignedIn && auth != null)
                            IconButton(
                              tooltip: 'Edit name',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _editName(auth, profile.fullName),
                              icon: const Icon(
                                Icons.edit_outlined,
                                color: Colors.white,
                                size: 19,
                              ),
                            ),
                        ],
                      ),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (isSignedIn)
                            Pill(
                              profile.roleLabel,
                              color: Colors.white,
                              icon: profile.roleIcon,
                            )
                          else
                            const Pill(
                              'Guest Mode',
                              color: Colors.white,
                              icon: Icons.person_outline_rounded,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (isSignedIn)
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.verified_user_outlined,
                      color: AppColors.maroon,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Signed in with Email',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          'Profile connected via Supabase Auth',
                          style: TextStyle(color: AppColors.muted, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.cloud_done_rounded, color: AppColors.right),
                ],
              ),
            )
          else
            AppCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Sign in with Email & Password',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Access your SPIT AI-DL Virtual Lab profile connected to Supabase.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12.5),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: () => _openAuth(register: false),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                        ),
                        icon: const Icon(Icons.login_rounded, size: 18),
                        label: const Text('Sign In'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _openAuth(register: true),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                        ),
                        icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                        label: const Text('Create Account'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          if (isSignedIn && auth != null) ...[
            _Group(
              title: 'Account',
              children: [
                ListTile(
                  leading: const Icon(Icons.edit_outlined, color: AppColors.maroon),
                  title: const Text('Edit display name', style: TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(profile.displayName),
                  onTap: () => _editName(auth, profile.fullName),
                ),
                ListTile(
                  leading: const Icon(Icons.refresh_rounded, color: AppColors.maroon),
                  title: const Text('Refresh profile', style: TextStyle(fontWeight: FontWeight.w700)),
                  onTap: () async {
                    await auth.refreshProfile();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Profile refreshed.')),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.logout_rounded, color: AppColors.wrong),
                  title: const Text(
                    'Sign out',
                    style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.wrong),
                  ),
                  onTap: () => _confirmSignOut(auth),
                ),
              ],
            ),
          ],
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
                subtitle: Text(
                  offline
                      ? 'Theory & tests for ${implementedExperiments.length} active (${experiments.length} total) labs'
                      : 'Download theory and tests',
                ),
              ),
              SwitchListTile.adaptive(
                value: reminders,
                onChanged: (v) => setState(() => reminders = v),
                activeTrackColor: AppColors.maroon,
                secondary: const Icon(Icons.notifications_active_rounded, color: AppColors.maroon),
                title: const Text('Study reminders', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Daily at 7:00 PM'),
              ),
            ],
          ),
          _Group(
            title: 'Info & Help',
            children: [
              ListTile(
                leading: const Icon(Icons.info_outline_rounded, color: AppColors.maroon),
                title: const Text('About AI-DL Virtual Lab', style: TextStyle(fontWeight: FontWeight.w700)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AboutScreen()),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.groups_outlined, color: AppColors.maroon),
                title: const Text('Our Team', style: TextStyle(fontWeight: FontWeight.w700)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const TeamScreen()),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.feedback_outlined, color: AppColors.maroon),
                title: const Text('Contact & Feedback', style: TextStyle(fontWeight: FontWeight.w700)),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ContactScreen()),
                ),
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

class _EditNameDialog extends StatefulWidget {
  final String initialName;
  const _EditNameDialog({required this.initialName});

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit display name'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          labelText: 'Full Name',
          hintText: 'Enter your name',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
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
