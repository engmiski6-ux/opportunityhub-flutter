import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models/app_user.dart';

class CompanyEditScreen extends StatefulWidget {
  const CompanyEditScreen({required this.user, super.key});

  final AppUser user;

  @override
  State<CompanyEditScreen> createState() => _CompanyEditScreenState();
}

class _CompanyEditScreenState extends State<CompanyEditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _location = TextEditingController();
  final _description = TextEditingController();
  String? _companyId;
  String? _logoUrl;
  bool _loading = true;
  bool _saving = false;
  bool _uploadingLogo = false;

  @override
  void initState() {
    super.initState();
    _loadCompany();
  }

  @override
  void dispose() {
    _name.dispose();
    _location.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _loadCompany() async {
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.user.uid)
          .get();
      final companyId = userDoc.data()?['companyId'] as String?;
      DocumentSnapshot<Map<String, dynamic>>? company;
      if (companyId != null && companyId.isNotEmpty) {
        company = await FirebaseFirestore.instance
            .collection('companies')
            .doc(companyId)
            .get();
      } else {
        final matches = await FirebaseFirestore.instance
            .collection('companies')
            .where('ownerId', isEqualTo: widget.user.uid)
            .limit(1)
            .get();
        if (matches.docs.isNotEmpty) company = matches.docs.first;
      }
      if (!mounted) return;
      if (company != null && company.exists) {
        final data = company.data()!;
        _companyId = company.id;
        _name.text = data['name'] as String? ?? '';
        _location.text = data['location'] as String? ?? '';
        _description.text = data['description'] as String? ?? '';
        _logoUrl = data['logoUrl'] as String?;
      }
    } catch (error) {
      if (!mounted) return;
      _showMessage('Could not load company profile: $error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final companyId = _companyId ?? widget.user.uid;
      await FirebaseFirestore.instance
          .collection('companies')
          .doc(companyId)
          .set({
        'ownerId': widget.user.uid,
        'name': _name.text.trim(),
        'location': _location.text.trim(),
        'description': _description.text.trim(),
        'logoUrl': _logoUrl,
        'updatedAt': FieldValue.serverTimestamp(),
        if (_companyId == null) 'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.user.uid)
          .set({'companyId': companyId}, SetOptions(merge: true));
      _companyId = companyId;
      if (!mounted) return;
      _showMessage('Company profile saved.');
    } catch (error) {
      if (!mounted) return;
      _showMessage('Could not save company profile: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _uploadLogo() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null || !mounted) return;
    setState(() => _uploadingLogo = true);
    try {
      final bytes = await picked.readAsBytes();
      final ref = FirebaseStorage.instance.ref(
        'company_logos/${widget.user.uid}/logo_${DateTime.now().millisecondsSinceEpoch}.${_extension(picked.name)}',
      );
      await ref.putData(
        bytes,
        SettableMetadata(contentType: _contentType(picked.name)),
      );
      final url = await ref.getDownloadURL();
      if (!mounted) return;
      setState(() => _logoUrl = url);
      final companyId = _companyId ?? widget.user.uid;
      await FirebaseFirestore.instance
          .collection('companies')
          .doc(companyId)
          .set({
        'ownerId': widget.user.uid,
        'logoUrl': url,
        'updatedAt': FieldValue.serverTimestamp(),
        if (_companyId == null) 'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.user.uid)
          .set({'companyId': companyId}, SetOptions(merge: true));
      _companyId = companyId;
      if (!mounted) return;
      _showMessage('Company logo uploaded.');
    } on FirebaseException catch (error) {
      if (!mounted) return;
      _showMessage(
          'Logo upload failed (${error.code}): ${error.message ?? 'Storage request failed.'}');
    } catch (error) {
      if (!mounted) return;
      _showMessage('Logo upload failed: $error');
    } finally {
      if (mounted) setState(() => _uploadingLogo = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFF5F7FB),
        appBar: AppBar(
          title: const Text('Edit Company'),
          backgroundColor: const Color(0xFFF5F7FB),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(22),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text('Company profile',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(
                                            fontWeight: FontWeight.w800)),
                                const SizedBox(height: 16),
                                Center(
                                  child: CircleAvatar(
                                    radius: 42,
                                    backgroundColor: const Color(0xFF2563EB)
                                        .withValues(alpha: .1),
                                    backgroundImage: _logoUrl == null
                                        ? null
                                        : NetworkImage(_logoUrl!),
                                    child: _logoUrl == null
                                        ? const Icon(Icons.business_outlined,
                                            size: 36, color: Color(0xFF2563EB))
                                        : null,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  onPressed:
                                      _uploadingLogo ? null : _uploadLogo,
                                  icon: _uploadingLogo
                                      ? const SizedBox(
                                          height: 18,
                                          width: 18,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2),
                                        )
                                      : const Icon(Icons.upload_outlined),
                                  label: const Text('Upload company logo'),
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _name,
                                  decoration: const InputDecoration(
                                    labelText: 'Company name',
                                    prefixIcon: Icon(Icons.business_outlined),
                                  ),
                                  validator: (value) =>
                                      value == null || value.trim().isEmpty
                                          ? 'Enter a company name'
                                          : null,
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _location,
                                  decoration: const InputDecoration(
                                    labelText: 'Location',
                                    prefixIcon:
                                        Icon(Icons.location_on_outlined),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _description,
                                  minLines: 3,
                                  maxLines: 6,
                                  decoration: const InputDecoration(
                                    labelText: 'Company description',
                                    alignLabelWithHint: true,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                SizedBox(
                                  height: 50,
                                  child: FilledButton(
                                    onPressed: _saving ? null : _save,
                                    child: _saving
                                        ? const CircularProgressIndicator(
                                            color: Colors.white)
                                        : const Text('Save Changes'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      );
}

String _extension(String filename) {
  final index = filename.lastIndexOf('.');
  return index < 0 ? 'jpg' : filename.substring(index + 1).toLowerCase();
}

String _contentType(String filename) {
  switch (_extension(filename)) {
    case 'png':
      return 'image/png';
    case 'webp':
      return 'image/webp';
    case 'gif':
      return 'image/gif';
    default:
      return 'image/jpeg';
  }
}
