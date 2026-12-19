import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/app_user.dart';
import '../models/opportunity.dart';
import '../repositories/opportunity_repository.dart';
import '../services/auth_service.dart';
import '../services/firestore_query_service.dart';
import '../services/storage_service.dart';
import 'cv_builder_screen.dart';
import 'analytics_screen.dart';
import 'company_edit_screen.dart';
import 'report_screen.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

class RoleScreen extends StatefulWidget {
  const RoleScreen({required this.user, required this.section, super.key});
  final AppUser user;
  final String section;

  @override
  State<RoleScreen> createState() => _RoleScreenState();
}

class RoleSectionPage extends StatelessWidget {
  const RoleSectionPage({required this.user, required this.section, super.key});

  final AppUser user;
  final String section;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFF5F7FB),
        appBar: AppBar(
          title: Text(section),
          backgroundColor: const Color(0xFFF5F7FB),
        ),
        body: RoleScreen(user: user, section: section),
      );
}

class _RoleScreenState extends State<RoleScreen> {
  @override
  Widget build(BuildContext context) {
    switch (widget.section) {
      case 'Post':
        return _PostOpportunity(user: widget.user);
      case 'Reports':
        if (widget.user.role != 'admin') {
          return const _AccessDenied();
        }
        return ReportScreen(user: widget.user);
      case 'Analytics':
        if (widget.user.role != 'admin' && widget.user.role != 'employer') {
          return const _AccessDenied();
        }
        return AnalyticsScreen(user: widget.user);
      case 'Profile':
        return _ProfileView(user: widget.user);
      case 'Settings':
        return _SettingsScreen(user: widget.user);
      case 'Support':
        return _SupportScreen(user: widget.user);
      case 'CV Builder':
        return CvBuilderScreen(user: widget.user);
      case 'Notifications':
        return _NotificationsScreen(user: widget.user);
      case 'Applicants':
        return _ApplicantsView(user: widget.user);
      case 'Users':
        if (widget.user.role != 'admin') {
          return const _AccessDenied();
        }
        return _AdminUsers(user: widget.user);
      case 'Saved':
        return _SavedOpportunities(user: widget.user);
      case 'Applications':
        return _ApplicationsScreen(user: widget.user);
      case 'Opportunities':
        if (widget.user.role == 'employer') {
          return _OpportunityFeed(user: widget.user, ownedOnly: true);
        }
        return _OpportunityFeed(user: widget.user, ownedOnly: false);
      case 'Home':
      case 'Dashboard':
      case 'Explore':
      default:
        return _Dashboard(user: widget.user, section: widget.section);
    }
  }
}

class _Dashboard extends StatefulWidget {
  const _Dashboard({required this.user, required this.section});
  final AppUser user;
  final String section;

  @override
  State<_Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<_Dashboard> {
  final _dashboardSearch = TextEditingController();
  String _selectedType = '';
  String _searchTerm = '';

  @override
  void dispose() {
    _dashboardSearch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final section = widget.section;
    final title = user.role == 'employer'
        ? 'Company workspace'
        : user.role == 'admin'
            ? 'Platform overview'
            : 'Find the best opportunities';
    return ListView(
      padding: EdgeInsets.symmetric(
        horizontal: MediaQuery.sizeOf(context).width > 800 ? 28 : 16,
        vertical: 22,
      ),
      children: [
        if (user.role == 'jobSeeker') ...[
          _DashboardHero(
            user: user,
            title: title,
            searchController: _dashboardSearch,
            onSearch: (value) => setState(() => _searchTerm = value.trim()),
          ),
          const SizedBox(height: 22),
          Text('Explore categories',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  )),
          const SizedBox(height: 12),
          _CategoryGrid(
            selected: _selectedType,
            onSelected: (type) => setState(() => _selectedType = type),
          ),
          const SizedBox(height: 22),
        ] else ...[
          Text(title,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('Welcome${user.name.isEmpty ? '' : ', ${user.name}'}',
              style: const TextStyle(color: Color(0xFF64748B))),
          const SizedBox(height: 16),
        ],
        if (user.role != 'jobSeeker') ...[
          _MetricRow(user: user),
          const SizedBox(height: 18),
        ],
        if (section == 'Explore' || user.role == 'jobSeeker') ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  _selectedType.isEmpty
                      ? 'Recommended for you'
                      : '${_label(_selectedType)} opportunities',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _selectedType = ''),
                child: const Text('See all'),
              ),
            ],
          ),
          _OpportunityFeed(
            user: user,
            ownedOnly: false,
            embedded: true,
            initialType: _selectedType,
            initialSearch: _searchTerm,
            showSearch: section == 'Explore',
          ),
        ],
        if (user.role == 'employer') ...[
          _EmployerDashboardHeader(user: user),
          const SizedBox(height: 16),
          Text('Recent opportunities',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          _OpportunityFeed(user: user, ownedOnly: true, embedded: true),
        ],
        if (user.role == 'admin') ...[
          Text('Pending approvals',
              style: Theme.of(context)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          _AdminPendingOpportunities(user: user),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => AnalyticsScreen(user: user),
            )),
            icon: const Icon(Icons.analytics_outlined),
            label: const Text('View analytics'),
          ),
          const SizedBox(height: 12),
          const _CollectionView(
            collection: 'activityLogs',
            query: null,
            emptyText: 'No platform activity has been recorded.',
          ),
        ],
      ],
    );
  }
}

class _EmployerDashboardHeader extends StatelessWidget {
  const _EmployerDashboardHeader({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('companies')
            .where('ownerId', isEqualTo: user.uid)
            .limit(1)
            .snapshots(),
        builder: (context, snapshot) {
          final company = snapshot.data?.docs.isNotEmpty == true
              ? snapshot.data!.docs.first.data()
              : null;
          final logo = company?['logoUrl'] as String?;
          return Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                Container(
                  height: 54,
                  width: 54,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2563EB).withValues(alpha: .09),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: logo == null || logo.isEmpty
                      ? const Icon(Icons.business_outlined,
                          color: Color(0xFF2563EB))
                      : Image.network(logo, fit: BoxFit.cover),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        company?['name'] as String? ?? 'Your company',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        snapshot.hasError
                            ? 'Company information is unavailable.'
                            : company == null
                                ? 'Complete your company profile to get started.'
                                : 'Employer workspace',
                        style: const TextStyle(
                            color: Color(0xFF64748B), fontSize: 12),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => CompanyEditScreen(user: user),
                  )),
                  child: const Text('Edit'),
                ),
              ],
            ),
          );
        },
      );
}

class _DashboardHero extends StatelessWidget {
  const _DashboardHero({
    required this.user,
    required this.title,
    required this.searchController,
    required this.onSearch,
  });
  final AppUser user;
  final String title;
  final TextEditingController searchController;
  final ValueChanged<String> onSearch;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0B1D4A), Color(0xFF2563EB)],
          ),
        ),
        child: Stack(
          children: [
            const Positioned(
              right: 0,
              top: 0,
              child:
                  Icon(Icons.auto_awesome, size: 96, color: Color(0x22FFFFFF)),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hello${user.name.isEmpty ? '' : ', ${user.name.split(' ').first}'} 👋',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Text(title,
                    style:
                        TextStyle(color: Colors.white.withValues(alpha: .82))),
                const SizedBox(height: 18),
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Search jobs...',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 4),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  controller: searchController,
                  onSubmitted: onSearch,
                ),
              ],
            ),
          ],
        ),
      );
}

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({required this.selected, required this.onSelected});
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final categories = [
      ('job', 'Jobs', Icons.work_outline, const Color(0xFF2563EB)),
      (
        'internship',
        'Internships',
        Icons.school_outlined,
        const Color(0xFF0EA5E9)
      ),
      (
        'scholarship',
        'Scholarships',
        Icons.workspace_premium_outlined,
        const Color(0xFF0F172A)
      ),
      (
        'onlineTraining',
        'Training',
        Icons.cast_for_education,
        const Color(0xFF10B981)
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth > 700 ? 4 : 2;
        final width = (constraints.maxWidth - 12 * (columns - 1)) / columns;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final item in categories)
              SizedBox(
                width: width,
                child: _CategoryTile(
                  title: item.$2,
                  icon: item.$3,
                  color: item.$4,
                  selected: selected == item.$1,
                  onTap: () => onSelected(selected == item.$1 ? '' : item.$1),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.title,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });
  final String title;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border:
                  Border.all(color: selected ? color : const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                Container(
                  height: 42,
                  width: 42,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, color: color),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        ),
      );
}

class _AdminPendingOpportunities extends StatelessWidget {
  const _AdminPendingOpportunities({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('opportunities')
            .where('status', isEqualTo: 'pending')
            .limit(30)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const _EmptyPanel(
                message: 'Pending approvals could not be loaded.');
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const _EmptyPanel(message: 'No pending opportunities.');
          }
          return Column(
            children: docs.map((doc) {
              final item = Opportunity.fromMap(doc.id, doc.data());
              return _OpportunityCard(
                opportunity: item,
                user: user,
                owned: false,
                admin: true,
              );
            }).toList(),
          );
        },
      );
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    final List<_MetricDefinition> metrics;
    if (user.role == 'admin') {
      metrics = [
        _MetricDefinition(
          title: 'Total Users',
          query: db.collection('users').limit(500),
          fallback: db.collection('users').limit(500),
          icon: Icons.people_outline,
        ),
        _MetricDefinition(
          title: 'Employers',
          query: db
              .collection('users')
              .where('role', isEqualTo: 'employer')
              .limit(500),
          fallback: db
              .collection('users')
              .where('role', isEqualTo: 'employer')
              .limit(500),
          icon: Icons.business_outlined,
        ),
        _MetricDefinition(
          title: 'Opportunities',
          query: db.collection('opportunities').limit(500),
          fallback: db.collection('opportunities').limit(500),
          icon: Icons.work_outline,
        ),
        _MetricDefinition(
          title: 'Applications',
          query: db.collection('applications').limit(500),
          fallback: db.collection('applications').limit(500),
          icon: Icons.assignment_outlined,
        ),
      ];
    } else {
      final owned =
          db.collection('opportunities').where('ownerId', isEqualTo: user.uid);
      final applicants =
          db.collection('applications').where('ownerId', isEqualTo: user.uid);
      metrics = [
        _MetricDefinition(
          title: 'Opportunities',
          query: owned.limit(500),
          fallback: owned.limit(500),
          icon: Icons.work_outline,
        ),
        _MetricDefinition(
          title: 'Applicants',
          query: applicants.limit(500),
          fallback: applicants.limit(500),
          icon: Icons.people_outline,
        ),
        _MetricDefinition(
          title: 'Active',
          query: owned.where('status', isEqualTo: 'published').limit(500),
          fallback: owned.limit(500),
          icon: Icons.trending_up,
          predicate: (data) => data['status'] == 'published',
        ),
      ];
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth > 900
            ? metrics.length
            : constraints.maxWidth > 600
                ? 2
                : metrics.length == 3
                    ? 3
                    : 2;
        final gap = 12.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final metric in metrics)
              SizedBox(width: width, child: _MetricCard(definition: metric)),
          ],
        );
      },
    );
  }
}

class _MetricDefinition {
  const _MetricDefinition({
    required this.title,
    required this.query,
    required this.fallback,
    required this.icon,
    this.predicate,
  });
  final String title;
  final Query<Map<String, dynamic>> query;
  final Query<Map<String, dynamic>> fallback;
  final IconData icon;
  final bool Function(Map<String, dynamic>)? predicate;
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.definition});
  final _MetricDefinition definition;

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: watchWithIndexFallback(
          primary: definition.query,
          fallback: definition.fallback,
        ),
        builder: (context, snapshot) {
          final docs = snapshot.data?.docs ?? const [];
          final count = definition.predicate == null
              ? docs.length
              : docs.where((doc) => definition.predicate!(doc.data())).length;
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    height: 44,
                    width: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2563EB).withValues(alpha: .09),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child:
                        Icon(definition.icon, color: const Color(0xFF2563EB)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          snapshot.hasError
                              ? '—'
                              : snapshot.hasData
                                  ? '${count == 500 ? '500+' : count}'
                                  : '…',
                          style: const TextStyle(
                              fontSize: 21, fontWeight: FontWeight.w800),
                        ),
                        Text(definition.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Color(0xFF64748B), fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
}

class _OpportunityFeed extends StatefulWidget {
  const _OpportunityFeed({
    required this.user,
    required this.ownedOnly,
    this.embedded = false,
    this.initialType = '',
    this.initialSearch = '',
    this.showSearch = true,
  });
  final AppUser user;
  final bool ownedOnly;
  final bool embedded;
  final String initialType;
  final String initialSearch;
  final bool showSearch;

  @override
  State<_OpportunityFeed> createState() => _OpportunityFeedState();
}

class _OpportunityFeedState extends State<_OpportunityFeed> {
  final _search = TextEditingController();
  String _type = '';

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    _search.text = widget.initialSearch;
  }

  @override
  void didUpdateWidget(covariant _OpportunityFeed oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialType != widget.initialType) {
      _type = widget.initialType;
    }
    if (oldWidget.initialSearch != widget.initialSearch) {
      _search.text = widget.initialSearch;
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!widget.ownedOnly && widget.showSearch)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                controller: _search,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: 'Search title, company, or location',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _search.clear();
                      setState(() {});
                    },
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
          if (!widget.ownedOnly && (widget.showSearch || !widget.embedded))
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final item in [
                    '',
                    'job',
                    'internship',
                    'scholarship',
                    'onlineTraining'
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(item.isEmpty ? 'All' : _label(item)),
                        selected: _type == item,
                        onSelected: (_) => setState(() => _type = item),
                      ),
                    ),
                ],
              ),
            ),
          StreamBuilder<List<Opportunity>>(
            stream: widget.ownedOnly
                ? OpportunityRepository(FirebaseFirestore.instance)
                    .watchOwned(widget.user.uid)
                : widget.user.role == 'admin'
                    ? watchWithIndexFallback(
                        primary: FirebaseFirestore.instance
                            .collection('opportunities')
                            .orderBy('createdAt', descending: true)
                            .limit(50),
                        fallback: FirebaseFirestore.instance
                            .collection('opportunities')
                            .limit(100),
                      ).map((snapshot) => snapshot.docs
                        .map((doc) => Opportunity.fromMap(doc.id, doc.data()))
                        .toList()
                      ..sort((a, b) => (b.createdAt ??
                              DateTime.fromMillisecondsSinceEpoch(0))
                          .compareTo(a.createdAt ??
                              DateTime.fromMillisecondsSinceEpoch(0))))
                    : OpportunityRepository(FirebaseFirestore.instance)
                        .watchPublished(
                        search: _search.text,
                        type: _type,
                      ),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return _ErrorPanel(error: snapshot.error.toString());
              }
              if (!snapshot.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final opportunities = snapshot.data!;
              if (opportunities.isEmpty) {
                return const _EmptyPanel(
                    message:
                        'No matching opportunities are available right now.');
              }
              return Column(
                children: opportunities
                    .map((item) => _OpportunityCard(
                          opportunity: item,
                          user: widget.user,
                          owned: widget.ownedOnly,
                          admin: widget.user.role == 'admin',
                        ))
                    .toList(),
              );
            },
          ),
        ],
      );
}

class _OpportunityCard extends StatelessWidget {
  const _OpportunityCard({
    required this.opportunity,
    required this.user,
    required this.owned,
    this.admin = false,
    this.onRemove,
  });
  final Opportunity opportunity;
  final AppUser user;
  final bool owned;
  final bool admin;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => _OpportunityDetails(
              opportunity: opportunity,
              user: user,
            ),
          )),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(opportunity.title,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.bold)),
                    ),
                    _StatusBadge(label: opportunity.status),
                  ],
                ),
                Text(
                    '${opportunity.companyName} • ${_label(opportunity.type)}'),
                if (opportunity.location.isNotEmpty) Text(opportunity.location),
                if (opportunity.description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(opportunity.description,
                      maxLines: 3, overflow: TextOverflow.ellipsis),
                ],
                if (!owned && user.role == 'jobSeeker') ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        icon: Icon(onRemove == null
                            ? Icons.bookmark_border
                            : Icons.bookmark_remove_outlined),
                        label: Text(onRemove == null ? 'Save' : 'Remove'),
                        onPressed: onRemove ??
                            () => _perform(
                                context,
                                () => OpportunityRepository(
                                        FirebaseFirestore.instance)
                                    .save(user.uid, opportunity.id)),
                      ),
                      FilledButton.icon(
                        icon: const Icon(Icons.send_outlined),
                        label: const Text('Apply'),
                        onPressed: () => _perform(
                            context,
                            () => OpportunityRepository(
                                    FirebaseFirestore.instance)
                                .apply(user.uid, opportunity)),
                      ),
                    ],
                  ),
                ],
                if (owned &&
                    user.role == 'employer' &&
                    opportunity.status == 'pending')
                  const _StatusBadge(label: 'pending review'),
                if (owned && user.role == 'employer')
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => _editOpportunity(context, opportunity),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit listing'),
                    ),
                  ),
                if (admin && opportunity.status != 'published')
                  Wrap(
                    spacing: 8,
                    children: [
                      FilledButton.tonal(
                        onPressed: () => _setOpportunityStatus(
                            context, opportunity.id, 'published'),
                        child: const Text('Approve'),
                      ),
                      OutlinedButton(
                        onPressed: () => _setOpportunityStatus(
                            context, opportunity.id, 'rejected'),
                        child: const Text('Reject'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      );
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    final normalized = label.toLowerCase();
    final approved = normalized == 'published' ||
        normalized == 'accepted' ||
        normalized == 'shortlisted';
    final rejected = normalized == 'rejected';
    final color = rejected
        ? const Color(0xFF0F172A)
        : approved
            ? const Color(0xFF10B981)
            : const Color(0xFF2563EB);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _label(label),
        style:
            TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _OpportunityDetails extends StatelessWidget {
  const _OpportunityDetails({
    required this.opportunity,
    required this.user,
  });
  final Opportunity opportunity;
  final AppUser user;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Opportunity details'),
          actions: [
            if (user.role == 'jobSeeker')
              IconButton(
                tooltip: 'Save opportunity',
                onPressed: () => _perform(
                  context,
                  () => OpportunityRepository(FirebaseFirestore.instance)
                      .save(user.uid, opportunity.id),
                ),
                icon: const Icon(Icons.bookmark_border),
              ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              height: 150,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  colors: [Color(0xFF0B1D4A), Color(0xFF2563EB)],
                ),
              ),
              child: const Center(
                child: Icon(Icons.work_outline, color: Colors.white, size: 60),
              ),
            ),
            const SizedBox(height: 18),
            Text(opportunity.title,
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 7),
            Text(
              '${opportunity.companyName} • ${opportunity.location.isEmpty ? 'Location not specified' : opportunity.location}',
              style: const TextStyle(color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _StatusBadge(label: opportunity.type),
                const SizedBox(width: 8),
                _StatusBadge(label: opportunity.status),
                if (opportunity.createdAt != null) ...[
                  const SizedBox(width: 8),
                  Text(DateFormat.yMMMd().format(opportunity.createdAt!),
                      style: const TextStyle(color: Color(0xFF64748B))),
                ],
              ],
            ),
            const SizedBox(height: 22),
            Text('About the opportunity',
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(
              opportunity.description.isEmpty
                  ? 'The organization has not added a description yet.'
                  : opportunity.description,
              style: const TextStyle(height: 1.6, color: Color(0xFF475569)),
            ),
            const SizedBox(height: 28),
            if (user.role == 'jobSeeker')
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _perform(
                        context,
                        () => OpportunityRepository(FirebaseFirestore.instance)
                            .save(user.uid, opportunity.id),
                      ),
                      icon: const Icon(Icons.bookmark_border),
                      label: const Text('Save Job'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _perform(
                        context,
                        () => OpportunityRepository(FirebaseFirestore.instance)
                            .apply(user.uid, opportunity),
                      ),
                      icon: const Icon(Icons.send_outlined),
                      label: const Text('Apply Now'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      );
}

class _SavedOpportunities extends StatelessWidget {
  const _SavedOpportunities({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final savedRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('saved');
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: savedRef.limit(100).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _EmptyPanel(
              message: 'Saved opportunities could not be loaded.');
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!.docs.toList()
          ..sort((a, b) {
            final first = a.data()['savedAt'];
            final second = b.data()['savedAt'];
            final firstDate = first is Timestamp
                ? first.toDate()
                : DateTime.fromMillisecondsSinceEpoch(0);
            final secondDate = second is Timestamp
                ? second.toDate()
                : DateTime.fromMillisecondsSinceEpoch(0);
            return secondDate.compareTo(firstDate);
          });
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Saved opportunities',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800)),
                ),
                if (docs.isNotEmpty)
                  TextButton(
                    onPressed: () async {
                      final batch = FirebaseFirestore.instance.batch();
                      for (final doc in docs) {
                        batch.delete(doc.reference);
                      }
                      try {
                        await batch.commit();
                      } catch (error) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(error.toString())));
                        }
                      }
                    },
                    child: const Text('Clear all'),
                  ),
              ],
            ),
            if (docs.isEmpty)
              const _EmptyPanel(
                  message: 'Save opportunities to find them here.')
            else
              for (final doc in docs)
                _SavedOpportunityCard(
                  saved: doc,
                  user: user,
                ),
          ],
        );
      },
    );
  }
}

class _SavedOpportunityCard extends StatelessWidget {
  const _SavedOpportunityCard({required this.saved, required this.user});
  final QueryDocumentSnapshot<Map<String, dynamic>> saved;
  final AppUser user;

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('opportunities')
            .doc(saved.id)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const _EmptyPanel(
                message: 'A saved listing could not be loaded.');
          }
          if (!snapshot.hasData) {
            return const Card(
                child: Padding(
                    padding: EdgeInsets.all(16),
                    child: LinearProgressIndicator()));
          }
          if (!snapshot.data!.exists) {
            return Card(
              child: ListTile(
                title: const Text('This opportunity is no longer available.'),
                trailing: IconButton(
                  tooltip: 'Remove saved listing',
                  onPressed: saved.reference.delete,
                  icon: const Icon(Icons.delete_outline),
                ),
              ),
            );
          }
          final opportunity = Opportunity.fromMap(
            snapshot.data!.id,
            snapshot.data!.data()!,
          );
          return _OpportunityCard(
            opportunity: opportunity,
            user: user,
            owned: false,
            onRemove: () => saved.reference.delete(),
          );
        },
      );
}

class _ApplicationsScreen extends StatefulWidget {
  const _ApplicationsScreen({required this.user});
  final AppUser user;

  @override
  State<_ApplicationsScreen> createState() => _ApplicationsScreenState();
}

class _ApplicationsScreenState extends State<_ApplicationsScreen> {
  String _status = 'All';

  @override
  Widget build(BuildContext context) {
    final query = FirebaseFirestore.instance
        .collection('applications')
        .where('applicantId', isEqualTo: widget.user.uid);
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: watchWithIndexFallback(
        primary: query.orderBy('createdAt', descending: true).limit(100),
        fallback: query.limit(200),
      ),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _EmptyPanel(
              message: 'Applications could not be loaded.');
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!.docs.toList()
          ..sort((a, b) {
            final first = a.data()['createdAt'];
            final second = b.data()['createdAt'];
            final firstDate = first is Timestamp
                ? first.toDate()
                : DateTime.fromMillisecondsSinceEpoch(0);
            final secondDate = second is Timestamp
                ? second.toDate()
                : DateTime.fromMillisecondsSinceEpoch(0);
            return secondDate.compareTo(firstDate);
          });
        final filtered = docs.where((doc) {
          if (_status == 'All') return true;
          final status = (doc.data()['status'] as String? ?? '').toLowerCase();
          return status == _status.toLowerCase();
        }).toList();
        final statuses = ['All', 'Pending', 'Shortlisted', 'Rejected'];
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('My Applications',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: statuses
                    .map((status) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(status == 'All'
                                ? 'All (${docs.length})'
                                : status),
                            selected: status == _status,
                            onSelected: (_) => setState(() => _status = status),
                          ),
                        ))
                    .toList(),
              ),
            ),
            if (filtered.isEmpty)
              const _EmptyPanel(
                  message: 'No applications match this status yet.')
            else
              for (final doc in filtered) _ApplicationCard(doc: doc),
          ],
        );
      },
    );
  }
}

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard({required this.doc});
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;

  @override
  Widget build(BuildContext context) {
    final data = doc.data();
    final opportunityId = data['opportunityId'] as String? ?? '';
    final status = data['status'] as String? ?? 'submitted';
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('opportunities')
          .doc(opportunityId)
          .snapshots(),
      builder: (context, snapshot) {
        final listing = snapshot.data?.data();
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: Container(
              height: 42,
              width: 42,
              decoration: BoxDecoration(
                color: const Color(0xFF2563EB).withValues(alpha: .09),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.work_outline, color: Color(0xFF2563EB)),
            ),
            title:
                Text(listing?['title'] as String? ?? 'Opportunity application'),
            subtitle: Text(
                listing?['companyName'] as String? ?? 'Application status'),
            trailing: _StatusBadge(label: status),
          ),
        );
      },
    );
  }
}

class _PostOpportunity extends StatefulWidget {
  const _PostOpportunity({required this.user});
  final AppUser user;

  @override
  State<_PostOpportunity> createState() => _PostOpportunityState();
}

class _PostOpportunityState extends State<_PostOpportunity> {
  final _key = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _company = TextEditingController();
  final _location = TextEditingController();
  final _description = TextEditingController();
  String _type = 'job';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _company.dispose();
    _location.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_key.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await OpportunityRepository(FirebaseFirestore.instance).create({
        'title': _title.text.trim(),
        'companyName': _company.text.trim(),
        'location': _location.text.trim(),
        'description': _description.text.trim(),
        'type': _type,
        'ownerId': widget.user.uid,
      });
      if (mounted) {
        _key.currentState!.reset();
        _title.clear();
        _company.clear();
        _location.clear();
        _description.clear();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Opportunity submitted for moderation.')));
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Publish an opportunity',
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 14),
          Form(
            key: _key,
            child: Column(
              children: [
                _field(_title, 'Opportunity title'),
                const SizedBox(height: 10),
                _field(_company, 'Company / organization'),
                const SizedBox(height: 10),
                _field(_location, 'Location or remote'),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _type,
                  decoration:
                      const InputDecoration(labelText: 'Opportunity type'),
                  items: const [
                    DropdownMenuItem(value: 'job', child: Text('Job')),
                    DropdownMenuItem(
                        value: 'internship', child: Text('Internship')),
                    DropdownMenuItem(
                        value: 'scholarship', child: Text('Scholarship')),
                    DropdownMenuItem(
                        value: 'onlineTraining',
                        child: Text('Online training')),
                  ],
                  onChanged: (value) => setState(() => _type = value ?? 'job'),
                ),
                const SizedBox(height: 10),
                _field(_description, 'Description', lines: 5),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(_error!,
                        style: const TextStyle(color: Color(0xFF0F172A))),
                  ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const CircularProgressIndicator()
                        : const Text('Submit for review'),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
}

Widget _field(TextEditingController controller, String label,
        {int lines = 1}) =>
    TextFormField(
      controller: controller,
      maxLines: lines,
      decoration: InputDecoration(labelText: label),
      validator: (value) =>
          value == null || value.trim().isEmpty ? 'Required' : null,
    );

class _ApplicantsView extends StatelessWidget {
  const _ApplicantsView({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) => _CollectionView(
        collection: 'applications',
        query: FirebaseFirestore.instance
            .collection('applications')
            .where('ownerId', isEqualTo: user.uid)
            .orderBy('createdAt', descending: true),
        fallbackQuery: FirebaseFirestore.instance
            .collection('applications')
            .where('ownerId', isEqualTo: user.uid)
            .limit(100),
        emptyText: 'Applicants appear when people apply to your listings.',
        itemBuilder: (doc) => _ApplicantTile(doc: doc, user: user),
      );
}

class _ApplicantTile extends StatelessWidget {
  const _ApplicantTile({required this.doc, required this.user});
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final data = doc.data();
    final applicantId = data['applicantId'] as String? ?? '';
    final opportunityId = data['opportunityId'] as String? ?? '';
    final status = data['status'] as String? ?? 'submitted';
    if (applicantId.isEmpty) {
      return _buildCard(context, applicantId, opportunityId, status);
    }
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(applicantId)
          .snapshots(),
      builder: (context, snapshot) {
        final userData = snapshot.data?.data();
        final name = (userData?['name'] as String?)?.trim() ?? '';
        final email = (userData?['email'] as String?)?.trim() ?? '';
        final applicantLabel = name.isNotEmpty
            ? name
            : email.isNotEmpty
                ? email
                : applicantId;
        return _buildCard(context, applicantLabel, opportunityId, status);
      },
    );
  }

  Widget _buildCard(BuildContext context, String applicantLabel,
      String opportunityId, String status) {
    if (opportunityId.isEmpty) {
      return _buildOpportunityCard(
          context, applicantLabel, opportunityId, status);
    }
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('opportunities')
          .doc(opportunityId)
          .snapshots(),
      builder: (context, snapshot) {
        final opportunityData = snapshot.data?.data();
        final title = (opportunityData?['title'] as String?)?.trim() ?? '';
        final opportunityLabel = title.isNotEmpty ? title : opportunityId;
        return _buildOpportunityCard(
            context, applicantLabel, opportunityLabel, status);
      },
    );
  }

  Widget _buildOpportunityCard(BuildContext context, String applicantLabel,
      String opportunityLabel, String status) {
    return Card(
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.person_outline)),
        title: Text('Applicant $applicantLabel'),
        subtitle: Text('Opportunity: $opportunityLabel • $status'),
        trailing: PopupMenuButton<String>(
          onSelected: (value) async {
            try {
              await doc.reference.update({
                'status': value,
                'updatedAt': FieldValue.serverTimestamp(),
              });
            } catch (error) {
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(error.toString())));
              }
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'reviewing', child: Text('Mark reviewing')),
            PopupMenuItem(value: 'shortlisted', child: Text('Shortlist')),
            PopupMenuItem(value: 'rejected', child: Text('Reject')),
            PopupMenuItem(value: 'accepted', child: Text('Accept')),
          ],
        ),
      ),
    );
  }
}

class _AdminUsers extends StatefulWidget {
  const _AdminUsers({required this.user});
  final AppUser user;

  @override
  State<_AdminUsers> createState() => _AdminUsersState();
}

class _AdminUsersState extends State<_AdminUsers> {
  String _roleFilter = 'All';

  @override
  Widget build(BuildContext context) {
    final usersQuery =
        FirebaseFirestore.instance.collection('users').limit(200);
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: usersQuery.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _ErrorPanel(error: 'Users could not be loaded.');
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final users = snapshot.data!.docs.where((doc) {
          final role = doc.data()['role'] as String? ?? 'jobSeeker';
          if (_roleFilter == 'Job Seekers') return role == 'jobSeeker';
          if (_roleFilter == 'Employers') return role == 'employer';
          return true;
        }).toList()
          ..sort((a, b) => (a.data()['name'] as String? ?? '')
              .compareTo(b.data()['name'] as String? ?? ''));
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Manage users',
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Material(
              color: Colors.transparent,
              child: Wrap(
                spacing: 8,
                children: [
                  for (final role in ['All', 'Job Seekers', 'Employers'])
                    ChoiceChip(
                      label: Text(role),
                      selected: _roleFilter == role,
                      onSelected: (_) => setState(() => _roleFilter = role),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            if (users.isEmpty)
              const _EmptyPanel(message: 'No users match this filter.')
            else
              for (final userDoc in users)
                _AdminUserTile(
                  userDoc: userDoc,
                  onError: (message) {
                    if (mounted) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text(message)));
                    }
                  },
                ),
          ],
        );
      },
    );
  }
}

class _AdminUserTile extends StatelessWidget {
  const _AdminUserTile({required this.userDoc, required this.onError});
  final QueryDocumentSnapshot<Map<String, dynamic>> userDoc;
  final ValueChanged<String> onError;

  static const _permissions = <String, String>{
    'publishJobs': 'Publish Jobs',
    'publishInternships': 'Publish Internships',
    'publishScholarships': 'Publish Scholarships',
    'publishOnlineTraining': 'Publish Online Training',
    'editOpportunities': 'Edit Opportunities',
    'deleteOpportunities': 'Delete Opportunities',
    'manageApplicants': 'Manage Applicants',
    'manageUsers': 'Manage Users',
    'viewReports': 'View Reports',
  };

  Future<void> _setAccountEnabled(bool enabled) async {
    final firestore = FirebaseFirestore.instance;
    final batch = firestore.batch();
    batch.set(
      userDoc.reference,
      {
        'disabled': !enabled,
        'active': enabled,
        'status': enabled ? 'active' : 'disabled',
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    batch.set(firestore.collection('activityLogs').doc(), {
      'action': enabled ? 'account_enabled' : 'account_disabled',
      'actorId': FirebaseAuth.instance.currentUser?.uid,
      'targetId': userDoc.id,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  Future<void> _editPermissions(
      BuildContext context, Map<String, dynamic> current) async {
    final selected = <String, bool>{
      for (final key in _permissions.keys)
        key: (current['permissions'] as Map?)?[key] == true,
    };
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Manage permissions'),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final entry in _permissions.entries)
                    SwitchListTile(
                      title: Text(entry.value),
                      subtitle: Text(selected[entry.key]! ? 'ON' : 'OFF'),
                      value: selected[entry.key]!,
                      onChanged: (value) =>
                          setDialogState(() => selected[entry.key] = value),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Save permissions'),
            ),
          ],
        ),
      ),
    );
    if (saved != true) return;
    final firestore = FirebaseFirestore.instance;
    final batch = firestore.batch();
    batch.set(
      userDoc.reference,
      {
        'permissions': selected,
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
    for (final entry in selected.entries) {
      final previous = (current['permissions'] as Map?)?[entry.key] == true;
      if (previous == entry.value) continue;
      batch.set(firestore.collection('permissionHistory').doc(), {
        'targetId': userDoc.id,
        'permission': entry.key,
        'previousValue': previous,
        'newValue': entry.value,
        'actorId': FirebaseAuth.instance.currentUser?.uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    batch.set(firestore.collection('activityLogs').doc(), {
      'action': 'user_permissions_updated',
      'actorId': FirebaseAuth.instance.currentUser?.uid,
      'targetId': userDoc.id,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  @override
  Widget build(BuildContext context) {
    final data = userDoc.data();
    final role = data['role'] as String? ?? 'jobSeeker';
    final disabled = data['disabled'] == true || data['active'] == false;
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFF2563EB).withValues(alpha: .1),
          child: Icon(
            role == 'employer' ? Icons.business_outlined : Icons.person_outline,
            color: const Color(0xFF2563EB),
          ),
        ),
        title: Text(
            data['name'] as String? ?? data['email'] as String? ?? userDoc.id),
        subtitle: Text(
            '${data['email'] ?? ''} • ${_label(role)} • ${disabled ? 'Disabled' : 'Active'}'),
        isThreeLine: true,
        trailing: PopupMenuButton<String>(
          onSelected: (action) async {
            try {
              if (action == 'permissions') {
                await _editPermissions(context, data);
              } else {
                await _setAccountEnabled(action == 'enable');
              }
            } catch (error) {
              onError('Could not update account: $error');
            }
          },
          itemBuilder: (_) => [
            PopupMenuItem(
              value: disabled ? 'enable' : 'disable',
              child: Text(disabled ? 'Enable account' : 'Disable account'),
            ),
            const PopupMenuItem(
                value: 'permissions', child: Text('Manage permissions')),
          ],
        ),
      ),
    );
  }
}

class _SettingsScreen extends StatelessWidget {
  const _SettingsScreen({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _ErrorPanel(error: snapshot.error.toString());
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final settings = snapshot.data!.data() ?? {};
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Settings',
                  style: Theme.of(context).textTheme.headlineSmall),
              SwitchListTile(
                title: const Text('Application notifications'),
                subtitle:
                    const Text('Receive updates about your applications.'),
                value: settings['notificationsEnabled'] as bool? ?? true,
                onChanged: (enabled) async {
                  try {
                    await snapshot.data!.reference
                        .update({'notificationsEnabled': enabled});
                  } catch (error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(error.toString())));
                    }
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.email_outlined),
                title: Text(user.email),
                subtitle: const Text('Send a password reset email'),
                onTap: () async {
                  try {
                    await AuthService.instance.sendPasswordReset(user.email);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('Password reset email sent.')));
                    }
                  } catch (error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(error.toString())));
                    }
                  }
                },
              ),
              ListTile(
                leading: const Icon(Icons.support_agent),
                title: const Text('Help & support'),
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) =>
                      RoleSectionPage(user: user, section: 'Support'),
                )),
              ),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('Sign out'),
                onTap: AuthService.instance.signOut,
              ),
            ],
          );
        },
      );
}

class _SupportScreen extends StatefulWidget {
  const _SupportScreen({required this.user});
  final AppUser user;

  @override
  State<_SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<_SupportScreen> {
  final _message = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_message.text.trim().isEmpty) return;
    setState(() => _sending = true);
    try {
      await FirebaseFirestore.instance.collection('supportMessages').add({
        'userId': widget.user.uid,
        'email': widget.user.email,
        'message': _message.text.trim(),
        'status': 'open',
        'createdAt': FieldValue.serverTimestamp(),
      });
      _message.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Support request sent.')));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Help & support',
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          const _SupportQuickLinks(),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: Container(
                height: 44,
                width: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF2563EB).withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child:
                    const Icon(Icons.support_agent, color: Color(0xFF2563EB)),
              ),
              title: const Text('OpportunityHub Support'),
              subtitle: const Text('We’re here to help you move forward.'),
              trailing: const _StatusBadge(label: 'online'),
            ),
          ),
          const SizedBox(height: 12),
          const SizedBox(height: 8),
          TextField(
            controller: _message,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(labelText: 'How can we help?'),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _sending ? null : _send,
            child: _sending
                ? const CircularProgressIndicator()
                : const Text('Contact Support'),
          ),
          const SizedBox(height: 16),
          Text('Your support requests',
              style: Theme.of(context).textTheme.titleMedium),
          _CollectionView(
            collection: 'supportMessages',
            query: FirebaseFirestore.instance
                .collection('supportMessages')
                .where('userId', isEqualTo: widget.user.uid)
                .orderBy('createdAt', descending: true)
                .limit(30),
            fallbackQuery: FirebaseFirestore.instance
                .collection('supportMessages')
                .where('userId', isEqualTo: widget.user.uid)
                .limit(50),
            emptyText: 'You have not contacted support.',
          ),
        ],
      );
}

class _SupportQuickLinks extends StatelessWidget {
  const _SupportQuickLinks();

  @override
  Widget build(BuildContext context) {
    final options = [
      ('FAQs', Icons.help_outline),
      ('Contact Us', Icons.mail_outline),
      ('Live Chat', Icons.chat_bubble_outline),
      ('Report a Problem', Icons.flag_outlined),
    ];
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: options
          .map((option) => ActionChip(
                avatar:
                    Icon(option.$2, size: 18, color: const Color(0xFF2563EB)),
                label: Text(option.$1),
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(
                        '${option.$1}: send your message below and our team will follow up.'),
                  ));
                },
              ))
          .toList(),
    );
  }
}

class _NotificationsScreen extends StatelessWidget {
  const _NotificationsScreen({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final query = FirebaseFirestore.instance
        .collection('notifications')
        .where('userId', isEqualTo: user.uid);
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: watchWithIndexFallback(
        primary: query.orderBy('createdAt', descending: true).limit(100),
        fallback: query.limit(100),
      ),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _EmptyPanel(
              message: 'Notifications could not be loaded.');
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data!.docs.toList()
          ..sort((a, b) {
            final first = a.data()['createdAt'];
            final second = b.data()['createdAt'];
            final firstDate = first is Timestamp
                ? first.toDate()
                : DateTime.fromMillisecondsSinceEpoch(0);
            final secondDate = second is Timestamp
                ? second.toDate()
                : DateTime.fromMillisecondsSinceEpoch(0);
            return secondDate.compareTo(firstDate);
          });
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Notifications',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800)),
                ),
                TextButton(
                  onPressed: docs.isEmpty
                      ? null
                      : () async {
                          final batch = FirebaseFirestore.instance.batch();
                          for (final doc in docs) {
                            if (doc.data()['read'] != true) {
                              batch.update(doc.reference, {'read': true});
                            }
                          }
                          try {
                            await batch.commit();
                          } catch (_) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                      'Notifications could not be marked read.'),
                                ),
                              );
                            }
                          }
                        },
                  child: const Text('Mark all as read'),
                ),
              ],
            ),
            if (docs.isEmpty)
              const _EmptyPanel(message: 'You have no notifications.')
            else
              for (final doc in docs) _NotificationTile(doc: doc),
          ],
        );
      },
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.doc});
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;

  @override
  Widget build(BuildContext context) {
    final data = doc.data();
    final isRead = data['read'] == true;
    final timestamp = data['createdAt'];
    return Card(
      child: ListTile(
        leading: Container(
          height: 42,
          width: 42,
          decoration: BoxDecoration(
            color: (isRead ? const Color(0xFF0EA5E9) : const Color(0xFF2563EB))
                .withValues(alpha: .1),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(
              isRead ? Icons.notifications_none : Icons.notifications_active,
              color:
                  isRead ? const Color(0xFF0EA5E9) : const Color(0xFF2563EB)),
        ),
        title: Text(data['title'] as String? ?? 'Notification'),
        subtitle: Text([
          data['body'] as String? ?? '',
          if (timestamp is Timestamp)
            DateFormat.yMMMd().add_jm().format(timestamp.toDate()),
        ].where((part) => part.isNotEmpty).join(' • ')),
        trailing: isRead
            ? null
            : IconButton(
                tooltip: 'Mark as read',
                onPressed: () => doc.reference.update({'read': true}),
                icon: const Icon(Icons.circle,
                    size: 10, color: Color(0xFF2563EB)),
              ),
      ),
    );
  }
}

class _CompanyProfileSection extends StatelessWidget {
  const _CompanyProfileSection({required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('companies')
            .where('ownerId', isEqualTo: user.uid)
            .limit(1)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _ErrorPanel(error: snapshot.error.toString());
          }
          if (!snapshot.hasData) return const LinearProgressIndicator();
          if (snapshot.data!.docs.isNotEmpty) {
            final doc = snapshot.data!.docs.first;
            final data = doc.data();
            final logoUrl = data['logoUrl'] as String?;
            return _CompanySummaryCard(
              user: user,
              name: data['name'] as String? ?? 'Your company',
              location: data['location'] as String? ?? '',
              logoUrl: logoUrl,
            );
          }
          return _CompanySummaryCard(
            user: user,
            name: 'Your company',
            location: '',
          );
        },
      );
}

class _CompanySummaryCard extends StatelessWidget {
  const _CompanySummaryCard({
    required this.user,
    required this.name,
    required this.location,
    this.logoUrl,
  });
  final AppUser user;
  final String name;
  final String location;
  final String? logoUrl;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: const Color(0xFF2563EB).withValues(alpha: .1),
            backgroundImage: logoUrl == null || logoUrl!.isEmpty
                ? null
                : NetworkImage(logoUrl!),
            child: logoUrl == null || logoUrl!.isEmpty
                ? const Icon(Icons.business_outlined, color: Color(0xFF2563EB))
                : null,
          ),
          title: Text(name),
          subtitle: Text(
              location.isEmpty ? 'Complete your company profile' : location),
          trailing: TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => CompanyEditScreen(user: user),
            )),
            child: const Text('Edit'),
          ),
        ),
      );
}

class _ProfileView extends StatefulWidget {
  const _ProfileView({required this.user});
  final AppUser user;

  @override
  State<_ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<_ProfileView> {
  final _fullName = TextEditingController();
  final _phone = TextEditingController();
  final _bio = TextEditingController();
  final _skills = TextEditingController();
  final _education = TextEditingController();
  final _experience = TextEditingController();
  final _certificates = TextEditingController();
  bool _initialized = false;
  bool _uploadingPhoto = false;

  @override
  void dispose() {
    _fullName.dispose();
    _phone.dispose();
    _bio.dispose();
    _skills.dispose();
    _education.dispose();
    _experience.dispose();
    _certificates.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('profiles')
            .doc(widget.user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _ErrorPanel(error: snapshot.error.toString());
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data!.data() ?? {};
          if (!_initialized) {
            _fullName.text = widget.user.name;
            _phone.text = widget.user.phone;
            _bio.text = data['bio'] as String? ?? '';
            _skills.text = _join(data['skills']);
            _education.text = _join(data['education']);
            _experience.text = _join(data['experience']);
            _certificates.text = _join(data['certificates']);
            _initialized = true;
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Profile & account',
                  style: Theme.of(context).textTheme.headlineSmall),
              ListTile(
                leading: GestureDetector(
                  onTap: _choosePhoto,
                  child: CircleAvatar(
                    backgroundImage:
                        (data['photoUrl'] as String?)?.isNotEmpty == true
                            ? NetworkImage(data['photoUrl'] as String)
                            : null,
                    child: _uploadingPhoto
                        ? const CircularProgressIndicator()
                        : (data['photoUrl'] as String?)?.isNotEmpty == true
                            ? null
                            : const Icon(Icons.add_a_photo_outlined),
                  ),
                ),
                title: Text(widget.user.name),
                subtitle: Text(widget.user.email),
                trailing: (data['photoUrl'] as String?)?.isNotEmpty == true
                    ? IconButton(
                        tooltip: 'Delete photo',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: _deletePhoto,
                      )
                    : null,
              ),
              if (!(FirebaseAuth.instance.currentUser?.emailVerified ?? false))
                FilledButton.tonal(
                  onPressed: () async {
                    await FirebaseAuth.instance.currentUser
                        ?.sendEmailVerification();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('Verification email sent.')));
                    }
                  },
                  child: const Text('Send email verification'),
                ),
              const SizedBox(height: 12),
              TextField(
                controller: _fullName,
                decoration: const InputDecoration(labelText: 'Full Name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone Number'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _bio,
                maxLines: 4,
                decoration:
                    const InputDecoration(labelText: 'Professional summary'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _education,
                maxLines: 2,
                decoration: const InputDecoration(
                    labelText: 'Education (one item per line)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _skills,
                maxLines: 2,
                decoration: const InputDecoration(
                    labelText: 'Skills (one item per line)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _experience,
                maxLines: 3,
                decoration: const InputDecoration(
                    labelText: 'Experience (one item per line)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _certificates,
                maxLines: 2,
                decoration: const InputDecoration(
                    labelText: 'Certificates (one item per line)'),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () async {
                  try {
                    await FirebaseAuth.instance.currentUser
                        ?.updateDisplayName(_fullName.text.trim());
                    await FirebaseFirestore.instance
                        .collection('users')
                        .doc(widget.user.uid)
                        .set({
                      'name': _fullName.text.trim(),
                      'phone': _phone.text.trim(),
                      'updatedAt': FieldValue.serverTimestamp(),
                    }, SetOptions(merge: true));
                    await FirebaseFirestore.instance
                        .collection('profiles')
                        .doc(widget.user.uid)
                        .set({
                      'uid': widget.user.uid,
                      'bio': _bio.text.trim(),
                      'education': _lines(_education.text),
                      'skills': _lines(_skills.text),
                      'experience': _lines(_experience.text),
                      'certificates': _lines(_certificates.text),
                      'updatedAt': FieldValue.serverTimestamp(),
                    }, SetOptions(merge: true));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Profile saved.')));
                    }
                  } catch (error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(error.toString())));
                    }
                  }
                },
                child: const Text('Save profile'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: AuthService.instance.signOut,
                icon: const Icon(Icons.logout),
                label: const Text('Sign out'),
              ),
              const SizedBox(height: 12),
              if (widget.user.role == 'jobSeeker')
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                        builder: (_) => CvBuilderScreen(user: widget.user)),
                  ),
                  icon: const Icon(Icons.description_outlined),
                  label: const Text('Open CV builder'),
                ),
              OutlinedButton.icon(
                onPressed: _uploadCertificate,
                icon: const Icon(Icons.add_link),
                label: const Text('Add certificate image'),
              ),
              for (final certificate
                  in (data['certificateFiles'] as List? ?? const <dynamic>[]))
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.workspace_premium_outlined),
                    title: Text(certificate is Map
                        ? certificate['name']?.toString() ?? 'Certificate'
                        : 'Certificate'),
                    trailing: certificate is Map && certificate['url'] != null
                        ? IconButton(
                            tooltip: 'Open certificate',
                            icon: const Icon(Icons.open_in_new),
                            onPressed: () => _openCertificate(
                                context, certificate['url'].toString()),
                          )
                        : null,
                  ),
                ),
              if (widget.user.role == 'employer')
                _CompanyProfileSection(user: widget.user),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                      builder: (_) => RoleSectionPage(
                            user: widget.user,
                            section: 'Support',
                          )),
                ),
                icon: const Icon(Icons.support_agent),
                label: const Text('Help & support'),
              ),
            ],
          );
        },
      );

  Future<void> _choosePhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (source != null) await _uploadPhoto(source);
  }

  Future<void> _uploadPhoto(ImageSource source) async {
    if (!mounted) return;
    setState(() => _uploadingPhoto = true);
    try {
      final profile = FirebaseFirestore.instance
          .collection('profiles')
          .doc(widget.user.uid);
      final existing = await profile.get();
      final oldUrl = existing.data()?['photoUrl'] as String?;
      final selected = await ImagePicker().pickImage(source: source);
      if (selected == null || !mounted) return;
      final bytes =
          kIsWeb ? await selected.readAsBytes() : await _cropAndRead(selected);
      if (bytes == null || !mounted) return;
      final url = await StorageService.instance.uploadBytes(
        folder: 'profile_images',
        userId: widget.user.uid,
        bytes: bytes,
        fileName: 'profile_${DateTime.now().millisecondsSinceEpoch}.jpg',
        contentType: 'image/jpeg',
      );
      await profile.set({'photoUrl': url}, SetOptions(merge: true));
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.user.uid)
          .set({'photoUrl': url}, SetOptions(merge: true));
      if (oldUrl != null && oldUrl.isNotEmpty && oldUrl != url) {
        await StorageService.instance.deleteByUrl(oldUrl);
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Photo upload failed: $error')));
      }
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  Future<Uint8List?> _cropAndRead(XFile selected) async {
    final cropped = await ImageCropper().cropImage(
      sourcePath: selected.path,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Crop profile photo',
          toolbarColor: const Color(0xFF0F172A),
          activeControlsWidgetColor: const Color(0xFF2563EB),
        ),
        IOSUiSettings(title: 'Crop profile photo'),
      ],
    );
    if (cropped == null) return null;
    return cropped.readAsBytes();
  }

  Future<void> _uploadCertificate() async {
    try {
      final image = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (image == null) return;
      final url = await StorageService.instance.uploadBytes(
        folder: 'certificates',
        userId: widget.user.uid,
        bytes: await image.readAsBytes(),
        fileName: 'certificate_${DateTime.now().millisecondsSinceEpoch}.jpg',
        contentType: 'image/jpeg',
      );
      await FirebaseFirestore.instance
          .collection('profiles')
          .doc(widget.user.uid)
          .set({
        'certificateFiles': FieldValue.arrayUnion([
          {'name': image.name, 'url': url}
        ]),
      }, SetOptions(merge: true));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Certificate upload failed: $error')));
      }
    }
  }

  Future<void> _deletePhoto() async {
    try {
      final profile = FirebaseFirestore.instance
          .collection('profiles')
          .doc(widget.user.uid);
      final snapshot = await profile.get();
      final url = snapshot.data()?['photoUrl'] as String?;
      if (url != null && url.isNotEmpty) {
        await StorageService.instance.deleteByUrl(url);
      }
      await profile
          .set({'photoUrl': FieldValue.delete()}, SetOptions(merge: true));
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.user.uid)
          .set({'photoUrl': FieldValue.delete()}, SetOptions(merge: true));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Photo deletion failed: $error')));
      }
    }
  }
}

class _CollectionView extends StatelessWidget {
  const _CollectionView({
    required this.collection,
    required this.query,
    required this.emptyText,
    this.fallbackQuery,
    this.itemBuilder,
  });

  final String collection;
  final Query<Map<String, dynamic>>? query;
  final Query<Map<String, dynamic>>? fallbackQuery;
  final String emptyText;
  final Widget Function(QueryDocumentSnapshot<Map<String, dynamic>> doc)?
      itemBuilder;

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: query != null && fallbackQuery != null
            ? watchWithIndexFallback(
                primary: query!,
                fallback: fallbackQuery!,
              )
            : (query ??
                    FirebaseFirestore.instance.collection(collection).limit(50))
                .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _ErrorPanel(error: snapshot.error.toString());
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data!.docs.toList()
            ..sort((a, b) {
              final aTime = a.data()['createdAt'] ?? a.data()['savedAt'];
              final bTime = b.data()['createdAt'] ?? b.data()['savedAt'];
              final aDate = aTime is Timestamp
                  ? aTime.toDate()
                  : DateTime.fromMillisecondsSinceEpoch(0);
              final bDate = bTime is Timestamp
                  ? bTime.toDate()
                  : DateTime.fromMillisecondsSinceEpoch(0);
              return bDate.compareTo(aDate);
            });
          if (docs.isEmpty) return _EmptyPanel(message: emptyText);
          return ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              if (itemBuilder != null) return itemBuilder!(doc);
              final data = doc.data();
              final isActivityLog = collection == 'activityLogs';
              final title = isActivityLog
                  ? _label(data['action']?.toString() ?? 'Activity')
                  : data['title'] ??
                      data['name'] ??
                      data['opportunityId'] ??
                      doc.id;
              final detail =
                  data['body'] ?? data['status'] ?? data['email'] ?? '';
              final time = data['createdAt'];
              final subtitle = isActivityLog
                  ? 'By: ${data['actorId'] ?? ''} • Target: ${data['targetId'] ?? ''}'
                  : [
                      detail.toString(),
                      if (time is Timestamp)
                        DateFormat.yMMMd().format(time.toDate()),
                    ].where((part) => part.isNotEmpty).join(' • ');
              return Card(
                child: ListTile(
                  title: Text(title.toString()),
                  subtitle: isActivityLog
                      ? _ActivityLogSubtitle(
                          actorId: data['actorId']?.toString() ?? '',
                          targetId: data['targetId']?.toString() ?? '',
                        )
                      : Text(subtitle),
                ),
              );
            },
          );
        },
      );
}

class _ActivityLogSubtitle extends StatefulWidget {
  const _ActivityLogSubtitle({
    required this.actorId,
    required this.targetId,
  });

  final String actorId;
  final String targetId;

  @override
  State<_ActivityLogSubtitle> createState() => _ActivityLogSubtitleState();
}

class _ActivityLogSubtitleState extends State<_ActivityLogSubtitle> {
  late Future<Map<String, String>> _userLabels;

  @override
  void initState() {
    super.initState();
    _userLabels = _loadUserLabels();
  }

  @override
  void didUpdateWidget(covariant _ActivityLogSubtitle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.actorId != widget.actorId ||
        oldWidget.targetId != widget.targetId) {
      _userLabels = _loadUserLabels();
    }
  }

  Future<Map<String, String>> _loadUserLabels() async {
    final userIds = {widget.actorId, widget.targetId}
        .where((uid) => uid.isNotEmpty)
        .toList();
    final snapshots = await Future.wait(
      userIds.map((uid) =>
          FirebaseFirestore.instance.collection('users').doc(uid).get()),
    );
    final labels = <String, String>{};
    for (var index = 0; index < userIds.length; index++) {
      final uid = userIds[index];
      final data = snapshots[index].data();
      final name = (data?['name'] as String?)?.trim() ?? '';
      final email = (data?['email'] as String?)?.trim() ?? '';
      labels[uid] = name.isNotEmpty
          ? name
          : email.isNotEmpty
              ? email
              : uid;
    }
    return labels;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, String>>(
        future: _userLabels,
        builder: (context, snapshot) {
          final labels = snapshot.data ?? const <String, String>{};
          final actor = labels[widget.actorId] ?? widget.actorId;
          final target = labels[widget.targetId] ?? widget.targetId;
          final subtitle = 'By: ${actor.isEmpty ? 'Unknown' : actor} • '
              'Target: ${target.isEmpty ? 'Unknown' : target}';
          if (snapshot.hasError) {
            return Text('$subtitle (user names unavailable)');
          }
          return Text(subtitle);
        },
      );
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(28),
        child: Center(
          child: Column(
            children: [
              const Icon(Icons.inbox_outlined,
                  size: 38, color: Color(0xFF2563EB)),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
            ],
          ),
        ),
      );
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.error});
  final String error;
  @override
  Widget build(BuildContext context) => const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.cloud_off_outlined,
                  size: 36, color: Color(0xFF2563EB)),
              SizedBox(height: 10),
              Text(
                'We couldn’t load this information. Check your connection and try again.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
}

class _AccessDenied extends StatelessWidget {
  const _AccessDenied();

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFF5F7FB),
        appBar: AppBar(
          title: const Text('Access restricted'),
          backgroundColor: const Color(0xFFF5F7FB),
        ),
        body: const Center(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('You do not have permission to view this section.'),
            ),
          ),
        ),
      );
}

String _label(String value) => value
    .replaceAllMapped(RegExp(r'([A-Z])'), (match) => ' ${match[1]}')
    .replaceAll('_', ' ')
    .split(' ')
    .where((part) => part.isNotEmpty)
    .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
    .join(' ');

List<String> _lines(String value) => value
    .split('\n')
    .map((line) => line.trim())
    .where((line) => line.isNotEmpty)
    .toList();

String _join(dynamic value) =>
    value is List ? value.map((item) => item.toString()).join('\n') : '';

Future<void> _openCertificate(BuildContext context, String url) async {
  await showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Image.network(
          url,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => const Padding(
            padding: EdgeInsets.all(24),
            child: Text('Certificate image could not be loaded.'),
          ),
        ),
      ),
    ),
  );
}

Future<void> _setOpportunityStatus(
    BuildContext context, String id, String status) async {
  try {
    await FirebaseFirestore.instance
        .collection('opportunities')
        .doc(id)
        .update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
      'reviewedBy': FirebaseAuth.instance.currentUser?.uid,
    });
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Opportunity $status.')));
    }
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }
}

Future<void> _editOpportunity(
    BuildContext context, Opportunity opportunity) async {
  final title = TextEditingController(text: opportunity.title);
  final location = TextEditingController(text: opportunity.location);
  final description = TextEditingController(text: opportunity.description);
  try {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit opportunity'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: title,
                  decoration: const InputDecoration(labelText: 'Title')),
              const SizedBox(height: 8),
              TextField(
                  controller: location,
                  decoration: const InputDecoration(labelText: 'Location')),
              const SizedBox(height: 8),
              TextField(
                controller: description,
                maxLines: 5,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              try {
                await FirebaseFirestore.instance
                    .collection('opportunities')
                    .doc(opportunity.id)
                    .update({
                  'title': title.text.trim(),
                  'location': location.text.trim(),
                  'description': description.text.trim(),
                  'updatedAt': FieldValue.serverTimestamp(),
                });
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              } catch (error) {
                if (dialogContext.mounted) {
                  ScaffoldMessenger.of(dialogContext)
                      .showSnackBar(SnackBar(content: Text(error.toString())));
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  } finally {
    title.dispose();
    location.dispose();
    description.dispose();
  }
}

Future<void> _perform(
    BuildContext context, Future<void> Function() action) async {
  try {
    await action();
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Done.')));
    }
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }
}
