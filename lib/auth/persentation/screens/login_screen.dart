import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/toast_utils.dart';
import '../provider/auth_provider.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _phoneController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoadingOtp = false;
  bool _isLoadingGoogle = false;
  bool _isLoadingApple = false;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoadingOtp = true);

    final phone = _phoneController.text.trim();
    final authService = ref.read(authServiceProvider);
    bool errorOccurred = false;

    try {
      await authService.sendOtp(
        phone: phone,
        onCodeSent: (id, resendToken) {
          if (mounted && !errorOccurred) {
            ref.read(verificationIdProvider.notifier).state = id;
            ref.read(resendTokenProvider.notifier).state = resendToken;
            ref.read(phoneNumberProvider.notifier).state = phone;
            ToastUtils.show("OTP sent successfully");
            setState(() => _isLoadingOtp = false);
            context.go('/otp');
          }
        },
        onError: (msg) {
          errorOccurred = true;
          if (mounted) {
            setState(() => _isLoadingOtp = false);
            ToastUtils.show(msg);
          }
        },
      );
    } catch (e) {
      errorOccurred = true;
      if (mounted) {
        setState(() => _isLoadingOtp = false);
        ToastUtils.show("Failed to send OTP: ${e.toString()}");
      }
    }
  }

  Future<void> _googleSignIn() async {
    setState(() => _isLoadingGoogle = true);
    final authService = ref.read(authServiceProvider);

    try {
      await authService.googleSignIn();
      ToastUtils.show("Signed in with Google successfully");
      if (mounted) {
        context.go('/home');
      }
    } catch (e) {
      final errorMsg = e.toString().replaceAll('Exception: ', '');
      if (!errorMsg.toLowerCase().contains('cancelled')) {
        ToastUtils.show(errorMsg);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingGoogle = false);
      }
    }
  }

  Future<void> _appleSignIn() async {
    setState(() => _isLoadingApple = true);
    final authService = ref.read(authServiceProvider);

    try {
      await authService.appleSignIn();
      ToastUtils.show("Signed in with Apple successfully");
      if (mounted) {
        context.go('/home');
      }
    } catch (e) {
      final errorMsg = e.toString().replaceAll('Exception: ', '');
      if (!errorMsg.toLowerCase().contains('cancelled')) {
        ToastUtils.show(errorMsg);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingApple = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Login / Signup"), centerTitle: true),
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
                  Icons.lock_outline,
                  size: 80.sp,
                  color: Theme.of(context).primaryColor,
                ),
                SizedBox(height: 20.h),
                Text(
                  "Welcome",
                  style: TextStyle(
                    fontSize: 28.sp,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 10.h),
                Text(
                  "Sign in to continue",
                  style: TextStyle(fontSize: 16.sp, color: Colors.grey[600]),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 40.h),
                TextFormField(
                  controller: _phoneController,
                  decoration: InputDecoration(
                    labelText: "Phone Number",
                    hintText: "+1234567890",
                    helperText:
                        "Include country code (e.g., +1 for US, +91 for India)",
                    prefixIcon: const Icon(Icons.phone),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _sendOtp(),
                  autofocus: false,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter phone number';
                    }
                    final cleaned = value.trim().replaceAll(
                      RegExp(r'[^\d+]'),
                      '',
                    );
                    if (!cleaned.startsWith('+')) {
                      return 'Phone number must include country code (e.g., +1234567890)';
                    }
                    if (cleaned.length < 10) {
                      return 'Please enter a valid phone number with country code';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 20.h),
                ElevatedButton.icon(
                  onPressed: _isLoadingOtp ? null : _sendOtp,
                  icon: _isLoadingOtp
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
                      : const Icon(Icons.send),
                  label: Text(
                    _isLoadingOtp ? "Sending..." : "Send OTP",
                    style: TextStyle(fontSize: 16.sp),
                  ),
                  style: ElevatedButton.styleFrom(
                    padding: EdgeInsets.symmetric(vertical: 16.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                  ),
                ),
                SizedBox(height: 30.h),
                Row(
                  children: [
                    Expanded(child: Divider(color: Colors.grey[300])),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.w),
                      child: Text(
                        "OR",
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14.sp,
                        ),
                      ),
                    ),
                    Expanded(child: Divider(color: Colors.grey[300])),
                  ],
                ),
                SizedBox(height: 30.h),
                ElevatedButton.icon(
                  onPressed: _isLoadingGoogle ? null : _googleSignIn,
                  icon: _isLoadingGoogle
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
                      : const Icon(Icons.g_mobiledata, size: 24),
                  label: Text(
                    _isLoadingGoogle ? "Signing in..." : "Sign in with Google",
                    style: TextStyle(fontSize: 16.sp),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Colors.black87,
                    padding: EdgeInsets.symmetric(vertical: 16.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      side: BorderSide(color: Colors.grey[300]!),
                    ),
                  ),
                ),
                SizedBox(height: 12.h),
                ElevatedButton.icon(
                  onPressed: _isLoadingApple ? null : _appleSignIn,
                  icon: _isLoadingApple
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
                      : const Icon(Icons.apple, size: 24),
                  label: Text(
                    _isLoadingApple ? "Signing in..." : "Sign in with Apple",
                    style: TextStyle(fontSize: 16.sp),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    padding: EdgeInsets.symmetric(vertical: 16.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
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
