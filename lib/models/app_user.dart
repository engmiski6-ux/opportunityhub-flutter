class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    required this.role,
    required this.name,
    this.phone = '',
    this.companyId,
    this.photoUrl,
  });

  final String uid;
  final String email;
  final String role;
  final String name;
  final String phone;
  final String? companyId;
  final String? photoUrl;

  factory AppUser.fromMap(String uid, Map<String, dynamic> data) => AppUser(
        uid: uid,
        email: data['email'] as String? ?? '',
        role: data['role'] as String? ?? 'jobSeeker',
        name: data['name'] as String? ?? '',
        phone: data['phone'] as String? ?? '',
        companyId: data['companyId'] as String?,
        photoUrl: data['photoUrl'] as String?,
      );
}
