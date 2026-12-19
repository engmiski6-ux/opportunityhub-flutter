import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:csv/csv.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/app_user.dart';

class CvBuilderScreen extends StatelessWidget {
  const CvBuilderScreen({required this.user, super.key});
  final AppUser user;

  Future<Map<String, dynamic>> _profile() async {
    final result = await FirebaseFirestore.instance
        .collection('profiles')
        .doc(user.uid)
        .get();
    return result.data() ?? <String, dynamic>{};
  }

  Future<void> _export(
      BuildContext context, Map<String, dynamic> profile, bool asPdf) async {
    try {
      final values = <String, String>{
        'Name': user.name,
        'Email': user.email,
        'Summary': profile['bio'] as String? ?? '',
        'Education': (profile['education'] as List? ?? []).join(', '),
        'Skills': (profile['skills'] as List? ?? []).join(', '),
        'Experience': (profile['experience'] as List? ?? []).join(', '),
        'Certificates': (profile['certificates'] as List? ?? []).join(', '),
      };
      final Uint8List bytes;
      final String extension;
      final String contentType;
      if (asPdf) {
        final document = pw.Document();
        document.addPage(pw.MultiPage(
          build: (_) => [
            pw.Text(user.name, style: const pw.TextStyle(fontSize: 24)),
            pw.Text(user.email),
            pw.SizedBox(height: 16),
            ...values.entries.skip(2).expand((entry) => [
                  pw.Text(entry.key,
                      style:
                          const pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.Text(entry.value.isEmpty ? 'Not provided' : entry.value),
                  pw.SizedBox(height: 10),
                ]),
          ],
        ));
        bytes = await document.save();
        extension = 'pdf';
        contentType = 'application/pdf';
      } else {
        final csvText = const ListToCsvConverter().convert([
          ['Section', 'Details'],
          ...values.entries.map((entry) => [entry.key, entry.value]),
        ]);
        bytes = Uint8List.fromList(utf8.encode(csvText));
        extension = 'csv';
        contentType = 'text/csv';
      }
      final fileName = 'cv_${DateTime.now().millisecondsSinceEpoch}.$extension';
      final reference =
          FirebaseStorage.instance.ref('cvs/${user.uid}/$fileName');
      await reference.putData(
          bytes, SettableMetadata(contentType: contentType));
      final url = await reference.getDownloadURL();
      await FirebaseFirestore.instance
          .collection('profiles')
          .doc(user.uid)
          .set({
        'cvExports': FieldValue.arrayUnion([
          {
            'name': fileName,
            'url': url,
            'createdAt': Timestamp.now(),
          }
        ]),
      }, SetOptions(merge: true));
      if (asPdf) {
        await Printing.layoutPdf(onLayout: (_) async => bytes);
      } else {
        await Printing.sharePdf(bytes: bytes, filename: fileName);
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('CV export failed: $error')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>>(
        future: _profile(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
                child: Text('Could not load CV data: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final profile = snapshot.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('CV builder',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(user.name, style: Theme.of(context).textTheme.titleLarge),
              Text(user.email),
              const SizedBox(height: 12),
              for (final section in [
                'bio',
                'education',
                'skills',
                'experience',
                'certificates'
              ])
                Card(
                  child: ListTile(
                    title:
                        Text(section[0].toUpperCase() + section.substring(1)),
                    subtitle: Text(
                      profile[section] is List
                          ? (profile[section] as List).join(', ')
                          : profile[section]?.toString().isNotEmpty == true
                              ? profile[section].toString()
                              : 'No information saved yet',
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: () => _export(context, profile, true),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: const Text('Create and download PDF CV'),
              ),
              OutlinedButton.icon(
                onPressed: () => _export(context, profile, false),
                icon: const Icon(Icons.table_view),
                label: const Text('Export CV as CSV'),
              ),
            ],
          );
        },
      );
}
