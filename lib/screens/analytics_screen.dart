import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/app_user.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({required this.user, super.key});

  final AppUser user;

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  String _period = 'All time';
  late Future<_AnalyticsData> _data;

  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  DateTime? get _startDate {
    final now = DateTime.now();
    switch (_period) {
      case 'Daily':
        return DateTime(now.year, now.month, now.day);
      case 'Weekly':
        return DateTime(now.year, now.month, now.day)
            .subtract(const Duration(days: 6));
      case 'Monthly':
        return DateTime(now.year, now.month);
      case 'Yearly':
        return DateTime(now.year);
      default:
        return null;
    }
  }

  Future<_AnalyticsData> _load() async {
    final firestore = FirebaseFirestore.instance;
    final admin = widget.user.role == 'admin';
    final opportunitiesCollection = firestore.collection('opportunities');
    final applicationsCollection = firestore.collection('applications');
    final opportunitiesQuery = admin
        ? opportunitiesCollection.limit(500)
        : opportunitiesCollection
            .where('ownerId', isEqualTo: widget.user.uid)
            .limit(500);
    final applicationsQuery = admin
        ? applicationsCollection.limit(500)
        : applicationsCollection
            .where('ownerId', isEqualTo: widget.user.uid)
            .limit(500);

    final results = await Future.wait([
      opportunitiesQuery.get(),
      applicationsQuery.get(),
      if (admin) firestore.collection('users').limit(500).get(),
    ]);

    final opportunities = results[0];
    final allApplications = results[1];
    final userDocs = admin
        ? results[2]
            .docs
            .where((doc) => _withinPeriod(doc.data()['createdAt']))
            .toList()
        : <QueryDocumentSnapshot<Map<String, dynamic>>>[];
    final opportunityDocs = opportunities.docs
        .where((doc) => _withinPeriod(doc.data()['createdAt']))
        .toList();
    final applicationDocs = allApplications.docs
        .where((doc) => _withinPeriod(doc.data()['createdAt']))
        .toList();
    var profiles = <Map<String, dynamic>>[];

    if (!admin && applicationDocs.isNotEmpty) {
      final applicantIds = applicationDocs
          .map((doc) => doc.data()['applicantId'])
          .whereType<String>()
          .toSet()
          .take(30)
          .toList();
      final profileResults = await Future.wait(
        applicantIds
            .map((id) => firestore.collection('profiles').doc(id).get()),
      );
      profiles = profileResults
          .where((doc) => doc.exists)
          .map((doc) => doc.data() ?? <String, dynamic>{})
          .toList();
    }

    final skills = <String, int>{};
    for (final profile in profiles) {
      final submittedSkills = profile['skills'];
      if (submittedSkills is Iterable) {
        for (final rawSkill in submittedSkills) {
          final skill = rawSkill.toString().trim();
          if (skill.isNotEmpty) {
            skills.update(skill, (total) => total + 1, ifAbsent: () => 1);
          }
        }
      }
    }

    return _AnalyticsData(
      users: userDocs.length,
      employers:
          userDocs.where((doc) => doc.data()['role'] == 'employer').length,
      opportunities: opportunityDocs.length,
      activeOpportunities: opportunityDocs
          .where((doc) => doc.data()['status'] == 'published')
          .length,
      applicants: applicationDocs.length,
      acceptedApplications: applicationDocs
          .where((doc) => doc.data()['status'] == 'accepted')
          .length,
      skills: skills,
      trend: _trend(applicationDocs),
    );
  }

  bool _withinPeriod(dynamic rawTimestamp) {
    final start = _startDate;
    if (start == null) return true;
    if (rawTimestamp is! Timestamp) return false;
    return !rawTimestamp.toDate().isBefore(start);
  }

  List<int> _trend(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> applications) {
    final now = DateTime.now();
    return List.generate(7, (index) {
      final day = DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: 6 - index));
      return applications.where((doc) {
        final timestamp = doc.data()['createdAt'];
        if (timestamp is! Timestamp) return false;
        final date = timestamp.toDate();
        return date.year == day.year &&
            date.month == day.month &&
            date.day == day.day;
      }).length;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFF5F7FB),
        appBar: AppBar(
          title: Text(widget.user.role == 'admin'
              ? 'Platform analytics'
              : 'Company analytics'),
          backgroundColor: const Color(0xFFF5F7FB),
        ),
        body: FutureBuilder<_AnalyticsData>(
          future: _data,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(
                child: Text('Analytics could not be loaded. Please try again.'),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final data = snapshot.data!;
            return RefreshIndicator(
              onRefresh: () async {
                setState(() => _data = _load());
                await _data;
              },
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    widget.user.role == 'admin'
                        ? 'Platform overview'
                        : 'Your opportunity performance',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 12),
                  Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Wrap(
                        spacing: 6,
                        children: [
                          for (final period in [
                            'All time',
                            'Daily',
                            'Weekly',
                            'Monthly',
                            'Yearly',
                          ])
                            ChoiceChip(
                              label: Text(period),
                              selected: _period == period,
                              onSelected: (_) => setState(() {
                                _period = period;
                                _data = _load();
                              }),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _MetricGrid(
                    metrics: widget.user.role == 'admin'
                        ? [
                            _Metric('Total users', data.users,
                                Icons.people_outline),
                            _Metric('Employers', data.employers,
                                Icons.business_outlined),
                            _Metric('Opportunities', data.opportunities,
                                Icons.work_outline),
                            _Metric('Applicants', data.applicants,
                                Icons.assignment_outlined),
                            _Metric('Accepted', data.acceptedApplications,
                                Icons.check_circle_outline),
                          ]
                        : [
                            _Metric('Your opportunities', data.opportunities,
                                Icons.work_outline),
                            _Metric(
                                'Active / approved',
                                data.activeOpportunities,
                                Icons.verified_outlined),
                            _Metric('Applicants', data.applicants,
                                Icons.people_outline),
                            _Metric('Accepted', data.acceptedApplications,
                                Icons.check_circle_outline),
                          ],
                  ),
                  const SizedBox(height: 16),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Application trend • last 7 days',
                              style: TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 190,
                            child: BarChart(
                              BarChartData(
                                barGroups: [
                                  for (var index = 0;
                                      index < data.trend.length;
                                      index++)
                                    BarChartGroupData(
                                      x: index,
                                      barRods: [
                                        BarChartRodData(
                                          toY: data.trend[index].toDouble(),
                                          color: const Color(0xFF2563EB),
                                          width: 18,
                                          borderRadius:
                                              BorderRadius.circular(5),
                                        ),
                                      ],
                                    ),
                                ],
                                borderData: FlBorderData(show: false),
                                gridData: const FlGridData(show: true),
                                titlesData: const FlTitlesData(
                                  rightTitles: AxisTitles(
                                      sideTitles:
                                          SideTitles(showTitles: false)),
                                  topTitles: AxisTitles(
                                      sideTitles:
                                          SideTitles(showTitles: false)),
                                  bottomTitles: AxisTitles(
                                      sideTitles:
                                          SideTitles(showTitles: false)),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (widget.user.role == 'employer') ...[
                    const SizedBox(height: 12),
                    Text('Applicant skills',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            )),
                    const SizedBox(height: 8),
                    if (data.skills.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(18),
                          child: Text(
                              'Skills will appear here as applicants complete their profiles.'),
                        ),
                      )
                    else
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: data.skills.entries
                                .map((entry) => Chip(
                                      label:
                                          Text('${entry.key} · ${entry.value}'),
                                    ))
                                .toList(),
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            );
          },
        ),
      );
}

class _Metric {
  const _Metric(this.label, this.value, this.icon);
  final String label;
  final int value;
  final IconData icon;
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.metrics});
  final List<_Metric> metrics;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth > 900
              ? 4
              : constraints.maxWidth > 540
                  ? 2
                  : 2;
          final gap = 12.0;
          final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final metric in metrics)
                SizedBox(
                  width: width,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(metric.icon, color: const Color(0xFF2563EB)),
                          const SizedBox(height: 12),
                          Text('${metric.value}',
                              style: const TextStyle(
                                  fontSize: 24, fontWeight: FontWeight.w800)),
                          Text(metric.label,
                              style: const TextStyle(color: Color(0xFF64748B))),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      );
}

class _AnalyticsData {
  const _AnalyticsData({
    required this.users,
    required this.employers,
    required this.opportunities,
    required this.activeOpportunities,
    required this.applicants,
    required this.acceptedApplications,
    required this.skills,
    required this.trend,
  });

  final int users;
  final int employers;
  final int opportunities;
  final int activeOpportunities;
  final int applicants;
  final int acceptedApplications;
  final Map<String, int> skills;
  final List<int> trend;
}
