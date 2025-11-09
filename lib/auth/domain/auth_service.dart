import 'package:firebase_auth/firebase_auth.dart';
import '../data/auth_repository.dart';

class AuthService {
  final AuthRepository _repo;
  AuthService(this._repo);

  // Get current user
  User? get currentUser => _repo.currentUser;

  // Auth state stream
  Stream<User?> get authStateChanges => _repo.authStateChanges;

  // Send OTP
  Future<void> sendOtp({
    required String phone,
    required Function(String, int?) onCodeSent,
    required Function(String) onError,
  }) async {
    await _repo.sendOtp(phone: phone, onCodeSent: onCodeSent, onError: onError);
  }

  // Verify OTP
  Future<void> verifyOtp(String id, String otp) async {
    await _repo.verifyOtp(verificationId: id, otp: otp);
  }

  // Resend OTP
  Future<void> resendOtp({
    required String phone,
    int? resendToken,
    required Function(String, int?) onCodeSent,
    required Function(String) onError,
  }) async {
    await _repo.resendOtp(
      phone: phone,
      resendToken: resendToken,
      onCodeSent: onCodeSent,
      onError: onError,
    );
  }

  // Google sign in
  Future<void> googleSignIn() async {
    await _repo.googleSignIn();
  }

  // Apple sign in
  Future<void> appleSignIn() async {
    await _repo.appleSignIn();
  }

  // Logout
  Future<void> logout() async {
    await _repo.logout();
  }
}
