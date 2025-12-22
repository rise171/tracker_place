class UserProfile {
  final String id;
  final String email;
  final String hash_password;
  final String? name;
  final DateTime? created_at;
  final DateTime? updated_at;

  UserProfile({
    required this.id,
    required this.email,
    required this.hash_password,
    this.created_at,
    this.updated_at,
    this.name,
  });
}
