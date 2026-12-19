import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:csv/csv.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/app_user.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({required this.user, super.key});
  final AppUser user;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  DateTimeRange? _range;
  String _period = '';
  late Future<_ActivityReportData> _reportFuture;

  @override
  void initState() {
    super.initState();
    _reportFuture = _load();
  }

  Future<_ActivityReportData> _load() async {
    Query<Map<String, dynamic>> query =
        FirebaseFirestore.instance.collection('activityLogs');
    if (_range != null) {
      final endOfDay = DateTime(
        _range!.end.year,
        _range!.end.month,
        _range!.end.day,
        23,
        59,
        59,
        999,
      );
      query = query
          .where('createdAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(_range!.start))
          .where('createdAt',
              isLessThanOrEqualTo: Timestamp.fromDate(endOfDay));
    }
    try {
      final result =
          await query.orderBy('createdAt', descending: true).limit(500).get();
      return await _withUserIdentities(result.docs);
    } on FirebaseException catch (error) {
      if (error.code != 'failed-precondition') rethrow;
      final result = await query.limit(500).get();
      final docs = result.docs.toList()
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
      return _withUserIdentities(docs);
    }
  }

  Future<_ActivityReportData> _withUserIdentities(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) async {
    final userIds = <String>{};
    for (final doc in docs) {
      final data = doc.data();
      for (final field in ['actorId', 'targetId']) {
        final uid = data[field];
        if (uid is String && uid.isNotEmpty) userIds.add(uid);
      }
    }

    final identities = <String, _UserIdentity>{};
    final ids = userIds.toList();
    for (var start = 0; start < ids.length; start += 30) {
      final batch = ids.skip(start).take(30).toList();
      final users = await FirebaseFirestore.instance
          .collection('users')
          .where(FieldPath.documentId, whereIn: batch)
          .get();
      for (final user in users.docs) {
        final data = user.data();
        final email = data['email'] as String? ?? '';
        final name = (data['name'] as String?)?.trim().isNotEmpty == true
            ? (data['name'] as String).trim()
            : (data['fullName'] as String?)?.trim().isNotEmpty == true
                ? (data['fullName'] as String).trim()
                : (data['displayName'] as String?)?.trim().isNotEmpty == true
                    ? (data['displayName'] as String).trim()
                    : email.isNotEmpty
                        ? email
                        : 'Unknown user';
        identities[user.id] = _UserIdentity(
          name: name,
          email: email,
        );
      }
    }
    return _ActivityReportData(docs: docs, identities: identities);
  }

  String _identityLabel(
    String? uid,
    Map<String, _UserIdentity> identities,
  ) {
    if (uid == null || uid.isEmpty) return 'Unknown user';
    final identity = identities[uid];
    final details = <String>[
      if (identity?.name.isNotEmpty == true) identity!.name,
      if (identity?.email.isNotEmpty == true &&
          identity!.email != identity.name)
        identity.email,
      'UID: $uid',
    ];
    return details.join('\n');
  }

  String _actionLabel(dynamic action) {
    final words =
        (action as String? ?? 'Activity').replaceAll('_', ' ').split(' ');
    return words
        .map((word) => word.isEmpty
            ? word
            : '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }

  Future<void> _exportCsv(_ActivityReportData report) async {
    final rows = <List<dynamic>>[
      [
        'Action',
        'Actor name/email',
        'Actor UID',
        'Target name/email',
        'Target UID',
        'Date'
      ],
      ...report.docs.map((doc) {
        final data = doc.data();
        final timestamp = data['createdAt'];
        final actorId = data['actorId'] as String?;
        final targetId = data['targetId'] as String?;
        final actor = report.identities[actorId];
        final target = report.identities[targetId];
        return [
          _actionLabel(data['action']),
          actor?.name ?? 'Unknown user',
          actorId ?? '',
          target?.name ?? 'Unknown user',
          targetId ?? '',
          timestamp is Timestamp ? timestamp.toDate().toIso8601String() : '',
        ];
      }),
    ];
    await Printing.sharePdf(
      bytes: utf8.encode(const ListToCsvConverter().convert(rows)),
      filename: 'opportunityhub-report.csv',
    );
  }

  Future<void> _exportPdf(_ActivityReportData report) async {
    final pdf = pw.Document();
    pdf.addPage(pw.MultiPage(
      build: (_) => [
        pw.Text('OpportunityHub activity report',
            style: const pw.TextStyle(fontSize: 20)),
        pw.SizedBox(height: 12),
        pw.Text('Entries: ${report.docs.length}'),
        pw.TableHelper.fromTextArray(
          headers: ['Action', 'Actor', 'Target', 'Date'],
          data: report.docs.map((doc) {
            final data = doc.data();
            final timestamp = data['createdAt'];
            final actorId = data['actorId'] as String?;
            final targetId = data['targetId'] as String?;
            return [
              _actionLabel(data['action']),
              _identityLabel(actorId, report.identities),
              _identityLabel(targetId, report.identities),
              timestamp is Timestamp
                  ? DateFormat.yMd().format(timestamp.toDate())
                  : '',
            ];
          }).toList(),
        ),
      ],
    ));
    await Printing.layoutPdf(onLayout: (_) async => pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    if (widget.user.role != 'admin' ||
        FirebaseAuth.instance.currentUser == null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF5F7FB),
        appBar: AppBar(title: const Text('Reports')),
        body: const Center(child: Text('Administrator access is required.')),
      );
    }
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(title: const Text('Reports')),
      body: FutureBuilder<_ActivityReportData>(
        future: _reportFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
                child:
                    Text('Report data could not be loaded. Please try again.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final report = snapshot.data!;
          final docs = report.docs;
          final lastWeek = List<int>.generate(7, (index) {
            final day = DateTime.now().subtract(Duration(days: 6 - index));
            return docs.where((doc) {
              final timestamp = doc.data()['createdAt'];
              if (timestamp is! Timestamp) return false;
              final created = timestamp.toDate();
              return created.year == day.year &&
                  created.month == day.month &&
                  created.day == day.day;
            }).length;
          });
          return Material(
            color: const Color(0xFFF5F7FB),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('Reports & analytics',
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final period in [
                      'Daily',
                      'Weekly',
                      'Monthly',
                      'Yearly'
                    ])
                      ChoiceChip(
                        label: Text(period),
                        selected: _period == period,
                        onSelected: (_) {
                          final now = DateTime.now();
                          final start = switch (period) {
                            'Daily' => DateTime(now.year, now.month, now.day),
                            'Weekly' => DateTime(now.year, now.month, now.day)
                                .subtract(const Duration(days: 6)),
                            'Monthly' => DateTime(now.year, now.month),
                            _ => DateTime(now.year),
                          };
                          setState(() {
                            _period = period;
                            _range = DateTimeRange(
                              start: start,
                              end: DateTime(now.year, now.month, now.day),
                            );
                            _reportFuture = _load();
                          });
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        final range = await showDateRangePicker(
                          context: context,
                          firstDate: DateTime(2018),
                          lastDate: DateTime.now(),
                        );
                        if (!mounted) return;
                        if (range != null) {
                          setState(() {
                            _period = '';
                            _range = range;
                            _reportFuture = _load();
                          });
                        }
                      },
                      icon: const Icon(Icons.date_range),
                      label: Text(_range == null
                          ? 'Choose dates'
                          : '${DateFormat.yMd().format(_range!.start)} – ${DateFormat.yMd().format(_range!.end)}'),
                    ),
                    OutlinedButton(
                      onPressed: () => setState(() {
                        _period = '';
                        _range = null;
                        _reportFuture = _load();
                      }),
                      child: const Text('All dates'),
                    ),
                  ],
                ),
                Card(
                  child: ListTile(
                    title: Text('${docs.length} activity entries'),
                    subtitle: const Text('Based on the selected period'),
                    leading: const Icon(Icons.analytics_outlined),
                  ),
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Activity over the last 7 days'),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 170,
                          child: BarChart(
                            BarChartData(
                              barGroups: [
                                for (var index = 0;
                                    index < lastWeek.length;
                                    index++)
                                  BarChartGroupData(
                                    x: index,
                                    barRods: [
                                      BarChartRodData(
                                        toY: lastWeek[index].toDouble(),
                                        color: const Color(0xFF2563EB),
                                        width: 18,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                    ],
                                  ),
                              ],
                              borderData: FlBorderData(show: false),
                              gridData: const FlGridData(show: true),
                              titlesData: const FlTitlesData(
                                leftTitles: AxisTitles(
                                  sideTitles: SideTitles(showTitles: true),
                                ),
                                rightTitles: AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                topTitles: AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () => _exportCsv(report),
                      icon: const Icon(Icons.table_view),
                      label: const Text('Export CSV'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => _exportPdf(report),
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      label: const Text('Export PDF'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                for (final doc in docs)
                  _ActivityLogCard(
                    data: doc.data(),
                    actor: _identityLabel(
                      doc.data()['actorId'] as String?,
                      report.identities,
                    ),
                    target: _identityLabel(
                      doc.data()['targetId'] as String?,
                      report.identities,
                    ),
                    action: _actionLabel(doc.data()['action']),
                  ),
                if (docs.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('No report activity in this date range.'),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ActivityReportData {
  const _ActivityReportData({
    required this.docs,
    required this.identities,
  });

  final List<QueryDocumentSnapshot<Map<String, dynamic>>> docs;
  final Map<String, _UserIdentity> identities;
}

class _UserIdentity {
  const _UserIdentity({required this.name, required this.email});

  final String name;
  final String email;
}

class _ActivityLogCard extends StatelessWidget {
  const _ActivityLogCard({
    required this.data,
    required this.actor,
    required this.target,
    required this.action,
  });

  final Map<String, dynamic> data;
  final String actor;
  final String target;
  final String action;

  @override
  Widget build(BuildContext context) {
    final timestamp = data['createdAt'];
    final date = timestamp is Timestamp
        ? DateFormat.yMd().add_jm().format(timestamp.toDate())
        : 'Date unavailable';
    final wide = MediaQuery.sizeOf(context).width >= 680;

    Widget identityColumn(String label, String value) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: const Color(0xFF64748B),
                      fontWeight: FontWeight.w700,
                    )),
            const SizedBox(height: 4),
            Text(value, softWrap: true),
          ],
        );

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(action,
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(date,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: const Color(0xFF64748B))),
            const SizedBox(height: 14),
            if (wide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: identityColumn('Actor', actor)),
                  const SizedBox(width: 24),
                  Expanded(child: identityColumn('Target', target)),
                ],
              )
            else ...[
              identityColumn('Actor', actor),
              const SizedBox(height: 12),
              identityColumn('Target', target),
            ],
          ],
        ),
      ),
    );
  }
}
