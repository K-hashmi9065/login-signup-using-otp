import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/auth_repository.dart';
import '../../domain/auth_service.dart';

// Repository provider
final authRepositoryProvider = Provider((ref) => AuthRepository());

// Service provider
final authServiceProvider = Provider(
  (ref) => AuthService(ref.read(authRepositoryProvider)),
);

// Verification ID provider for OTP
final verificationIdProvider = StateProvider<String?>((ref) => null);

// Resend token provider for OTP
final resendTokenProvider = StateProvider<int?>((ref) => null);

// Phone number provider
final phoneNumberProvider = StateProvider<String?>((ref) => null);

// Auth state provider - listens to Firebase auth state changes
final authStateProvider = StreamProvider<User?>((ref) {
  final authService = ref.watch(authServiceProvider);
  return authService.authStateChanges;
});

// Current user provider
final currentUserProvider = Provider<User?>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.valueOrNull;
});

// Is authenticated provider
final isAuthenticatedProvider = Provider<bool>((ref) {
  final user = ref.watch(currentUserProvider);
  return user != null;
});
