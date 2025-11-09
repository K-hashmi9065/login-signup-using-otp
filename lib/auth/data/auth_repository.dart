import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

class AuthRepository {
  final _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  // Get current user
  User? get currentUser => _auth.currentUser;

  // Auth state stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Send OTP
  Future<void> sendOtp({
    required String phone,
    required Function(String verificationId, int? resendToken) onCodeSent,
    required Function(String message) onError,
  }) async {
    try {
      // Clean and validate phone number format
      String cleanedPhone = phone.trim().replaceAll(RegExp(r'[^\d+]'), '');

      // Validate phone number format
      if (!cleanedPhone.startsWith('+')) {
        onError('Phone number must include country code (e.g., +1234567890)');
        return;
      }

      if (cleanedPhone.length < 10) {
        onError('Phone number is too short. Please include country code');
        return;
      }

      await _auth.verifyPhoneNumber(
        phoneNumber: cleanedPhone,
        verificationCompleted: (PhoneAuthCredential credential) async {
          // Auto-verification (when SMS is received automatically on Android)
          try {
            await _auth.signInWithCredential(credential);
          } catch (e) {
            // Silent failure for auto-verification - user will verify manually
            if (e is FirebaseAuthException) {
              // Only log, don't show error for auto-verification
            }
          }
        },
        verificationFailed: (FirebaseAuthException e) {
          String errorMessage = 'Verification failed';
          switch (e.code) {
            case 'invalid-phone-number':
              errorMessage =
                  'Invalid phone number format. Please check and try again';
              break;
            case 'too-many-requests':
              errorMessage = 'Too many requests. Please try again later';
              break;
            case 'quota-exceeded':
              errorMessage =
                  'SMS quota exceeded. Please add billing to your Firebase project or try again later';
              break;
            case 'missing-phone-number':
              errorMessage = 'Phone number is required';
              break;
            case 'invalid-verification-code':
              errorMessage = 'Invalid verification code';
              break;
            default:
              errorMessage =
                  e.message ?? 'Failed to send OTP. Error: ${e.code}';
          }
          onError(errorMessage);
        },
        codeSent: (String verificationId, int? resendToken) {
          onCodeSent(verificationId, resendToken);
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          // Auto-retrieval timeout - verification ID is still valid
          // User can still manually enter the code
        },
        timeout: const Duration(seconds: 60),
      );
    } catch (e) {
      if (e is FirebaseAuthException) {
        String errorMessage = 'Failed to send OTP';
        switch (e.code) {
          case 'invalid-phone-number':
            errorMessage = 'Invalid phone number format';
            break;
          case 'too-many-requests':
            errorMessage = 'Too many requests. Please try again later';
            break;
          case 'quota-exceeded':
            errorMessage =
                'SMS quota exceeded. Please add billing to your Firebase project';
            break;
          default:
            errorMessage = e.message ?? 'Failed to send OTP';
        }
        onError(errorMessage);
      } else {
        onError('Failed to send OTP: ${e.toString()}');
      }
    }
  }

  // OTP verification
  Future<void> verifyOtp({
    required String verificationId,
    required String otp,
  }) async {
    try {
      // Clean OTP - remove any spaces or non-digit characters
      String cleanedOtp = otp.trim().replaceAll(RegExp(r'[^\d]'), '');

      if (cleanedOtp.isEmpty) {
        throw FirebaseAuthException(
          code: 'invalid-verification-code',
          message: 'OTP cannot be empty',
        );
      }

      if (cleanedOtp.length < 6) {
        throw FirebaseAuthException(
          code: 'invalid-verification-code',
          message: 'OTP must be at least 6 digits',
        );
      }

      final credential = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: cleanedOtp,
      );

      await _auth.signInWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      String errorMessage = 'Verification failed';
      switch (e.code) {
        case 'invalid-verification-code':
          errorMessage = 'Invalid OTP. Please check and try again';
          break;
        case 'session-expired':
          errorMessage = 'OTP session expired. Please request a new OTP';
          break;
        case 'code-expired':
          errorMessage = 'OTP has expired. Please request a new OTP';
          break;
        case 'invalid-verification-id':
          errorMessage =
              'Invalid verification session. Please request a new OTP';
          break;
        default:
          errorMessage = e.message ?? 'Verification failed: ${e.code}';
      }
      throw FirebaseAuthException(code: e.code, message: errorMessage);
    } catch (e) {
      if (e is FirebaseAuthException) {
        rethrow;
      }
      throw Exception('Failed to verify OTP: ${e.toString()}');
    }
  }

  // Resend OTP
  Future<void> resendOtp({
    required String phone,
    int? resendToken,
    required Function(String verificationId, int? resendToken) onCodeSent,
    required Function(String message) onError,
  }) async {
    await sendOtp(phone: phone, onCodeSent: onCodeSent, onError: onError);
  }

  // Google sign in
  Future<void> googleSignIn() async {
    try {
      // Sign out from previous session if any
      await _googleSignIn.signOut();

      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw Exception('Google sign-in was cancelled');
      }

      final googleAuth = await googleUser.authentication;

      if (googleAuth.accessToken == null || googleAuth.idToken == null) {
        throw Exception('Failed to get Google authentication tokens');
      }

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      await _auth.signInWithCredential(credential);
    } on FirebaseAuthException catch (e) {
      String errorMessage = 'Google sign-in failed';
      switch (e.code) {
        case 'account-exists-with-different-credential':
          errorMessage =
              'An account already exists with a different sign-in method';
          break;
        case 'invalid-credential':
          errorMessage = 'Invalid Google credentials';
          break;
        case 'operation-not-allowed':
          errorMessage = 'Google sign-in is not enabled';
          break;
        default:
          errorMessage = e.message ?? 'Google sign-in failed';
      }
      throw Exception(errorMessage);
    } catch (e) {
      if (e.toString().contains('cancelled')) {
        throw Exception('Sign-in was cancelled');
      }
      throw Exception('Google sign-in error: ${e.toString()}');
    }
  }

  // Apple sign in
  Future<void> appleSignIn() async {
    try {
      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      if (appleCredential.identityToken == null) {
        throw Exception('Failed to get Apple identity token');
      }

      final oauthCredential = OAuthProvider("apple.com").credential(
        idToken: appleCredential.identityToken,
        accessToken: appleCredential.authorizationCode,
      );

      await _auth.signInWithCredential(oauthCredential);
    } on SignInWithAppleAuthorizationException catch (e) {
      String errorMessage = 'Apple sign-in failed';
      switch (e.code) {
        case AuthorizationErrorCode.canceled:
          errorMessage = 'Apple sign-in was cancelled';
          break;
        case AuthorizationErrorCode.failed:
          errorMessage = 'Apple sign-in failed';
          break;
        case AuthorizationErrorCode.invalidResponse:
          errorMessage = 'Invalid response from Apple';
          break;
        case AuthorizationErrorCode.notHandled:
          errorMessage = 'Apple sign-in not handled';
          break;
        case AuthorizationErrorCode.notInteractive:
          errorMessage = 'Apple sign-in not interactive';
          break;
        case AuthorizationErrorCode.unknown:
          errorMessage = 'Unknown Apple sign-in error';
          break;
      }
      throw Exception(errorMessage);
    } on FirebaseAuthException catch (e) {
      String errorMessage = 'Apple sign-in failed';
      switch (e.code) {
        case 'account-exists-with-different-credential':
          errorMessage =
              'An account already exists with a different sign-in method';
          break;
        case 'invalid-credential':
          errorMessage = 'Invalid Apple credentials';
          break;
        case 'operation-not-allowed':
          errorMessage = 'Apple sign-in is not enabled';
          break;
        default:
          errorMessage = e.message ?? 'Apple sign-in failed';
      }
      throw Exception(errorMessage);
    } catch (e) {
      if (e.toString().contains('cancelled') ||
          e.toString().contains('canceled')) {
        throw Exception('Sign-in was cancelled');
      }
      throw Exception('Apple sign-in error: ${e.toString()}');
    }
  }

  // Logout
  Future<void> logout() async {
    try {
      await Future.wait([_auth.signOut(), _googleSignIn.signOut()]);
    } catch (e) {
      // Even if Google sign-out fails, continue with Firebase sign-out
      await _auth.signOut();
      throw Exception('Logout error: ${e.toString()}');
    }
  }
}
