import 'package:searching_for_pets/features/auth/domain/entities/user_profile.dart';

abstract class AuthRepository {
  Stream<UserProfile?> watchUser();

  UserProfile? get currentUser;

  Future<UserProfile> signInWithEmail({
    required String email,
    required String password,
  });

  Future<UserProfile> registerWithEmail({
    required String name,
    required String email,
    required String password,
    String? phone,
  });

  Future<UserProfile> updateProfile({required String name, String? phone});

  Future<void> signOut();
}
