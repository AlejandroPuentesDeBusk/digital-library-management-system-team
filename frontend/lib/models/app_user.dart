class AppUser {
  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: json['id'] as int,
    fullName: (json['fullName'] as String?) ?? '',
    email: json['email'] as String,
    role: (json['role'] as String?) ?? 'student',
  );

  final int id;
  final String fullName;
  final String email;
  final String role;

  bool get isAdmin => role == 'admin';

  String get displayName => fullName.isEmpty ? email : fullName;

  /// Up to two initials for the avatar, for example "Demo Student" -> "DS".
  String get initials {
    final words = displayName.trim().split(RegExp(r'\s+'));
    return words.take(2).map((word) => word[0].toUpperCase()).join();
  }
}
