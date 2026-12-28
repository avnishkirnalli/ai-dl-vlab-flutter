import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../theme.dart';
import '../widgets/common.dart';

/// Published faculty row mirroring `public.team_faculty`.
class TeamFaculty {
  final String fullName;
  final String designation;
  final String bio;
  final String publicEmail;

  const TeamFaculty({
    required this.fullName,
    this.designation = '',
    this.bio = '',
    this.publicEmail = '',
  });
}

/// Published student contributor row mirroring `public.team_members`.
class TeamMember {
  final String fullName;
  final String teamCategory; // 'development' | 'ml' | 'content_development'
  final String membershipStatus; // 'current' | 'past'
  final String role;
  final String contribution;

  const TeamMember({
    required this.fullName,
    required this.teamCategory,
    required this.membershipStatus,
    this.role = '',
    this.contribution = '',
  });
}

/// Fallback 2026-2027 current team list mirroring website commit `581d118`
/// (with corrected spelling for Avnish Kirnalli). Used when live Supabase has
/// no published `current` rows yet.
const List<TeamMember> _currentTeam2026 = [
  TeamMember(fullName: 'Arya Kadam', teamCategory: 'development', membershipStatus: 'current'),
  TeamMember(fullName: 'Advait Parab', teamCategory: 'development', membershipStatus: 'current'),
  TeamMember(fullName: 'Divya Shelke', teamCategory: 'development', membershipStatus: 'current'),
  TeamMember(fullName: 'Vaishnavi Gaikwad', teamCategory: 'development', membershipStatus: 'current'),
  TeamMember(fullName: 'Nupur Rasalkar', teamCategory: 'development', membershipStatus: 'current'),
  TeamMember(fullName: 'Shreya Gurav', teamCategory: 'development', membershipStatus: 'current'),
  TeamMember(fullName: 'Snehal Pawar', teamCategory: 'development', membershipStatus: 'current'),
  TeamMember(fullName: 'Miwa Dharod', teamCategory: 'development', membershipStatus: 'current'),
  TeamMember(fullName: 'Sanjana Pillai', teamCategory: 'development', membershipStatus: 'current'),
  TeamMember(fullName: 'Anirudh Saraf', teamCategory: 'development', membershipStatus: 'current'),
  TeamMember(fullName: 'Avnish Kirnalli', teamCategory: 'development', membershipStatus: 'current'),
];

class TeamData {
  final List<TeamFaculty> faculty;
  final List<TeamMember> members;
  const TeamData({required this.faculty, required this.members});
}

String _initials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts[0][0].toUpperCase();
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

String _categoryLabel(String category) {
  switch (category) {
    case 'development':
      return 'Development Team';
    case 'ml':
      return 'Machine Learning Team';
    case 'content_development':
      return 'Content Development Team';
    default:
      return 'Contributors';
  }
}

Future<TeamData> _fetchTeamFromSupabase() async {
  final client = Supabase.instance.client;
  final facultyRows = await client
      .from('team_faculty')
      .select('full_name, designation, bio, public_email')
      .eq('is_published', true)
      .order('display_order', ascending: true);

  final memberRows = await client
      .from('team_members')
      .select('full_name, team_category, membership_status, role, contribution')
      .eq('is_published', true)
      .order('display_order', ascending: true);

  return TeamData(
    faculty: [
      for (final row in facultyRows)
        TeamFaculty(
          fullName: (row['full_name'] as String?) ?? '',
          designation: (row['designation'] as String?) ?? '',
          bio: (row['bio'] as String?) ?? '',
          publicEmail: (row['public_email'] as String?) ?? '',
        ),
    ],
    members: [
      for (final row in memberRows)
        TeamMember(
          fullName: (row['full_name'] as String?) ?? '',
          teamCategory: (row['team_category'] as String?) ?? 'development',
          membershipStatus: (row['membership_status'] as String?) ?? 'past',
          role: (row['role'] as String?) ?? '',
          contribution: (row['contribution'] as String?) ?? '',
        ),
    ],
  );
}

/// Team screen mirroring `AI-DL-Virtual-Lab/app/team/page.tsx`.
class TeamScreen extends StatefulWidget {
  final Future<TeamData> Function()? loader;
  const TeamScreen({super.key, this.loader});

  @override
  State<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends State<TeamScreen> {
  late Future<TeamData> _future;

  @override
  void initState() {
    super.initState();
    _future = (widget.loader ?? _fetchTeamFromSupabase)();
  }

  void _reload() {
    setState(() {
      _future = (widget.loader ?? _fetchTeamFromSupabase)();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cream,
      appBar: AppBar(title: const Text('Our Team')),
      body: SafeArea(
        child: FutureBuilder<TeamData>(
          future: _future,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError || !snapshot.hasData) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.cloud_off_rounded,
                        size: 42,
                        color: AppColors.muted,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Could not load team directory.',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Check your internet connection and try again.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.muted, fontSize: 13),
                      ),
                      const SizedBox(height: 14),
                      FilledButton.icon(
                        onPressed: _reload,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                        ),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final data = snapshot.data!;
            final liveCurrent = data.members
                .where((m) => m.membershipStatus == 'current')
                .toList();
            final current = liveCurrent.isNotEmpty ? liveCurrent : _currentTeam2026;
            final past = data.members
                .where((m) => m.membershipStatus == 'past')
                .toList();

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                if (data.faculty.isNotEmpty) ...[
                  const _Kicker('FACULTY LEAD'),
                  const SizedBox(height: 8),
                  for (final f in data.faculty) ...[
                    _FacultyCard(faculty: f),
                    const SizedBox(height: 12),
                  ],
                  const SizedBox(height: 6),
                ],
                if (current.isNotEmpty) ...[
                  const _Kicker('CURRENT TEAM (2026-2027)'),
                  const SizedBox(height: 8),
                  for (final m in current) ...[
                    _MemberTile(member: m),
                    const SizedBox(height: 8),
                  ],
                  const SizedBox(height: 10),
                ],
                if (past.isNotEmpty) ...[
                  const _Kicker('ALUMNI CONTRIBUTORS'),
                  const SizedBox(height: 8),
                  for (final m in past) ...[
                    _MemberTile(member: m),
                    const SizedBox(height: 8),
                  ],
                ],
                if (data.faculty.isEmpty && current.isEmpty && past.isEmpty)
                  const AppCard(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'No published team profiles available yet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Kicker extends StatelessWidget {
  final String text;
  const _Kicker(this.text);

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
          color: AppColors.maroon,
        ),
      ),
    );
  }
}

class _FacultyCard extends StatelessWidget {
  final TeamFaculty faculty;
  const _FacultyCard({required this.faculty});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 26,
            backgroundColor: AppColors.maroon,
            child: Text(
              _initials(faculty.fullName),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  faculty.fullName,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                if (faculty.designation.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    faculty.designation,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.maroon,
                    ),
                  ),
                ],
                if (faculty.bio.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    faculty.bio,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.muted,
                      height: 1.45,
                    ),
                  ),
                ],
                if (faculty.publicEmail.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    faculty.publicEmail,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.tip,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberTile extends StatelessWidget {
  final TeamMember member;
  const _MemberTile({required this.member});

  @override
  Widget build(BuildContext context) {
    final subtitleParts = <String>[
      if (member.role.isNotEmpty) member.role,
      _categoryLabel(member.teamCategory),
    ];
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.blush,
            child: Text(
              _initials(member.fullName),
              style: const TextStyle(
                color: AppColors.maroon,
                fontWeight: FontWeight.w800,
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
                  member.fullName,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  subtitleParts.join(' · '),
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
                if (member.contribution.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    member.contribution,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.muted,
                      height: 1.4,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
