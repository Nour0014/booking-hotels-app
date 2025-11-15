class User {
  final String id;
  final String name;
  final String email;
  final bool isAdmin;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.isAdmin,
  });

  // Enhanced fromJson to match your backend response
  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id']?.toString() ?? '',
      name: json['username'] ?? json['name'] ?? '', // Backend returns 'username'
      email: json['email'] ?? '',
      isAdmin: json['role'] == 'admin', // Convert 'role' to 'isAdmin'
    );
  }

  // Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'isAdmin': isAdmin,
    };
  }

  @override
  String toString() {
    return 'User(id: $id, name: $name, email: $email, isAdmin: $isAdmin)';
  }
}