import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/toast_utils.dart';
import '../provider/auth_provider.dart';

class OTPScreen extends ConsumerStatefulWidget {
  const OTPScreen({super.key});

  @override
  ConsumerState<OTPScreen> createState() => _OTPScreenState();
}

class _OTPScreenState extends ConsumerState<OTPScreen> {
  final _otpController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isResending = false;

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _verifyOtp() async {
    if (!_formKey.currentState!.validate()) return;

    final verificationId = ref.read(verificationIdProvider);
    if (verificationId == null || verificationId.isEmpty) {
      ToastUtils.show("Verification ID not found. Please request a new OTP");
      if (mounted) {
        context.go('/login');
      }
      return;
    }

    setState(() => _isLoading = true);
    final authService = ref.read(authServiceProvider);

    try {
      await authService.verifyOtp(verificationId, _otpController.text.trim());

      if (mounted) {
        ToastUtils.show("Verification successful");
        // Clear OTP-related state
        ref.read(verificationIdProvider.notifier).state = null;
        ref.read(resendTokenProvider.notifier).state = null;
        setState(() => _isLoading = false);
        context.go('/home');
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        String errorMsg = e.message ?? 'Verification failed';
        ToastUtils.show(errorMsg);
      }
    } on Exception catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        final errorMsg = e.toString().replaceAll('Exception: ', '');
        ToastUtils.show(
          errorMsg.isNotEmpty ? errorMsg : "Invalid OTP. Please try again",
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ToastUtils.show("Invalid OTP. Please try again");
      }
    }
  }

  Future<void> _resendOtp() async {
    final phone = ref.read(phoneNumberProvider);
    if (phone == null) {
      ToastUtils.show(
        "Phone number not found. Please go back and enter your phone number",
      );
      return;
    }

    setState(() => _isResending = true);
    final authService = ref.read(authServiceProvider);
    final resendToken = ref.read(resendTokenProvider);

    try {
      await authService.resendOtp(
        phone: phone,
        resendToken: resendToken,
        onCodeSent: (id, newResendToken) {
          ref.read(verificationIdProvider.notifier).state = id;
          ref.read(resendTokenProvider.notifier).state = newResendToken;
          ToastUtils.show("OTP resent successfully");
        },
        onError: (msg) {
          ToastUtils.show(msg);
        },
      );
    } catch (e) {
      ToastUtils.show("Failed to resend OTP: ${e.toString()}");
    } finally {
      if (mounted) {
        setState(() => _isResending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final verificationId = ref.watch(verificationIdProvider);
    final phone = ref.watch(phoneNumberProvider);

    if (verificationId == null) {
      // Redirect to login if no verification ID
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ToastUtils.show("Please request a new OTP");
          context.go('/login');
        }
      });
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Verify OTP"), centerTitle: true),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20.w),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: 40.h),
                Icon(
                  Icons.sms_outlined,
                  size: 80.sp,
                  color: Theme.of(context).primaryColor,
                ),
                SizedBox(height: 20.h),
                Text(
                  "Enter Verification Code",
                  style: TextStyle(
                    fontSize: 24.sp,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 10.h),
                if (phone != null)
                  Text(
                    "We sent a code to\n$phone",
                    style: TextStyle(fontSize: 14.sp, color: Colors.grey[600]),
                    textAlign: TextAlign.center,
                  ),
                SizedBox(height: 40.h),
                TextFormField(
                  controller: _otpController,
                  decoration: InputDecoration(
                    labelText: "Enter OTP",
                    hintText: "123456",
                    prefixIcon: const Icon(Icons.lock_outline),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24.sp,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 8.w,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter OTP';
                    }
                    if (value.trim().length < 6) {
                      return 'OTP must be 6 digits';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 30.h),
                ElevatedButton.icon(
                  onPressed: _isLoading ? null : _verifyOtp,
                  icon: _isLoading
                      ? SizedBox(
                          width: 20.w,
                          height: 20.h,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : const Icon(Icons.check_circle),
                  label: Text(
                    _isLoading ? "Verifying..." : "Verify OTP",
                    style: TextStyle(fontSize: 16.sp),
                  ),
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 16.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                ),
                SizedBox(height: 20.h),
                TextButton.icon(
                  onPressed: _isResending ? null : _resendOtp,
                  icon: _isResending
                      ? SizedBox(
                          width: 16.w,
                          height: 16.h,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.refresh),
                  label: Text(
                    _isResending ? "Resending..." : "Resend OTP",
                    style: TextStyle(fontSize: 14.sp),
                  ),
                ),
                SizedBox(height: 20.h),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
