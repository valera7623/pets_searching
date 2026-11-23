import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:searching_for_pets/features/auth/domain/entities/user_profile.dart';
import 'package:searching_for_pets/features/auth/domain/repositories/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  throw StateError('AuthRepository должен быть переопределён в main');
});

final authStateProvider = StreamProvider<UserProfile?>((ref) {
  return ref.watch(authRepositoryProvider).watchUser();
});

final currentUserProvider = Provider<UserProfile?>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(authRepositoryProvider).currentUser;
});
