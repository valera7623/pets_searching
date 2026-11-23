class UserProfile {
  const UserProfile({
    required this.id,
    required this.name,
    this.phone,
    this.email,
    this.photoUrl,
  });

  final String id;
  final String name;
  final String? phone;
  final String? email;
  final String? photoUrl;

  UserProfile copyWith({
    String? id,
    String? name,
    String? phone,
    String? email,
    String? photoUrl,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      photoUrl: photoUrl ?? this.photoUrl,
    );
  }
}

const demoUser = UserProfile(
  id: 'demo-user',
  name: 'Анна Соколова',
  phone: '+7 916 000-00-11',
  email: 'anna@example.com',
);
