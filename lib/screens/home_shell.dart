import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import 'role_screen.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({required this.user, super.key});
  final User user;

  List<String> _tabs(String role) {
    switch (role) {
      case 'employer':
        return [
          'Dashboard',
          'Opportunities',
          'Applicants',
          'Post',
          'Analytics',
          'Profile'
        ];
      case 'admin':
        return [
          'Dashboard',
          'Users',
          'Opportunities',
          'Analytics',
          'Reports',
          'Settings'
        ];
      default:
        return ['Home', 'Explore', 'Saved', 'Applications', 'Profile'];
    }
  }

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Scaffold(
                body: Center(
                    child: Text('Unable to load account: ${snapshot.error}')));
          }
          if (!snapshot.hasData) {
            return const Scaffold(
                body: Center(child: CircularProgressIndicator()));
          }
          final data = snapshot.data!.data();
          if (data == null) {
            return const Scaffold(
              body: Center(
                  child: Text('Account profile is missing. Contact support.')),
            );
          }
          final claims = user.getIdTokenResult();
          return FutureBuilder<IdTokenResult>(
            future: claims,
            builder: (context, claimSnapshot) {
              if (!claimSnapshot.hasData) {
                return const Scaffold(
                    body: Center(child: CircularProgressIndicator()));
              }
              final isAdminClaim = claimSnapshot.data!.claims?['admin'] == true;
              final role = isAdminClaim
                  ? 'admin'
                  : (data['role'] as String? ?? 'jobSeeker');
              final appUser =
                  AppUser.fromMap(user.uid, {...data, 'role': role});
              return _RoleNavigation(user: appUser, tabs: _tabs(role));
            },
          );
        },
      );
}

class _RoleNavigation extends StatefulWidget {
  const _RoleNavigation({required this.user, required this.tabs});
  final AppUser user;
  final List<String> tabs;

  @override
  State<_RoleNavigation> createState() => _RoleNavigationState();
}

class _RoleNavigationState extends State<_RoleNavigation> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final destinations = widget.tabs
        .map((tab) => NavigationDestination(
              icon: Icon(_iconFor(tab)),
              label: tab,
            ))
        .toList();
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            Container(
              height: 36,
              width: 36,
              decoration: BoxDecoration(
                color: const Color(0xFF2563EB),
                borderRadius: BorderRadius.circular(11),
              ),
              child:
                  const Icon(Icons.work_outline, color: Colors.white, size: 21),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('OpportunityHub',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                Text('Find • Apply • Grow',
                    style: TextStyle(
                        fontSize: 10,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w500)),
              ],
            ),
          ],
        ),
        actions: [
          if (wide)
            const Padding(
              padding: EdgeInsets.only(right: 14),
              child: Center(
                child: Text('Youth Career & Employment Platform',
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
              ),
            ),
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_none),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) =>
                  RoleSectionPage(user: widget.user, section: 'Notifications'),
            )),
          ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: AuthService.instance.signOut,
          ),
        ],
      ),
      body: SafeArea(
        child: Row(
          children: [
            if (wide) ...[
              const SizedBox(width: 12),
              NavigationRail(
                selectedIndex: _index,
                extended: MediaQuery.sizeOf(context).width >= 1200,
                labelType: MediaQuery.sizeOf(context).width >= 1200
                    ? null
                    : NavigationRailLabelType.all,
                destinations: widget.tabs
                    .map((tab) => NavigationRailDestination(
                          icon: Icon(_iconFor(tab)),
                          selectedIcon: Icon(_iconFor(tab)),
                          label: Text(tab),
                        ))
                    .toList(),
                onDestinationSelected: (index) =>
                    setState(() => _index = index),
              ),
              const VerticalDivider(
                  width: 1, thickness: 1, color: Color(0xFFE2E8F0)),
            ],
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1320),
                  child: RoleScreen(
                      user: widget.user, section: widget.tabs[_index]),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              destinations: destinations,
              onDestinationSelected: (index) => setState(() => _index = index),
            ),
    );
  }
}

IconData _iconFor(String label) {
  switch (label) {
    case 'Home':
    case 'Dashboard':
      return Icons.dashboard_outlined;
    case 'Explore':
    case 'Opportunities':
      return Icons.explore_outlined;
    case 'Saved':
      return Icons.bookmark_border;
    case 'Applications':
    case 'Applicants':
      return Icons.assignment_outlined;
    case 'Post':
      return Icons.add_box_outlined;
    case 'Users':
      return Icons.people_outline;
    case 'Reports':
    case 'Analytics':
      return Icons.analytics_outlined;
    case 'Settings':
    case 'Profile':
      return Icons.person_outline;
    default:
      return Icons.circle_outlined;
  }
}
