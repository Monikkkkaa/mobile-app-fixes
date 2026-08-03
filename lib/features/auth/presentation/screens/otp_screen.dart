import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routes/route_names.dart';
import '../provider/auth_provider.dart';

const _brand = Color(0xFF4B1FBF);

class OtpScreen extends ConsumerStatefulWidget {
  final String phoneNumber;
  final bool isEmail;
  final bool fromInvite;
  const OtpScreen({
    super.key,
    required this.phoneNumber,
    this.isEmail = false,
    this.fromInvite = false,
  });

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final TextEditingController _otpController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  int _secondsLeft = 30;
  Timer? _timer;
  bool _isResending = false;
  int _resendCount = 0;

  @override
  void initState() {
    super.initState();
    _startTimer();
    _otpController.addListener(() {
      setState(() {});
    });
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _secondsLeft = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsLeft == 0) {
        t.cancel();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _resendOtp() async {
    if (_isResending || _resendCount >= 3) return;
    setState(() => _isResending = true);
    
    final success = await ref.read(authProvider.notifier).sendOtp(
      widget.phoneNumber, 
      widget.isEmail ? 'email' : 'phone'
    );
    
    if (mounted) {
      setState(() {
        _isResending = false;
        if (success) {
          _resendCount++;
          _startTimer();
        }
      });
    }
  }

  String get _timerText =>
      '${(_secondsLeft ~/ 60).toString().padLeft(1, '0')}:${(_secondsLeft % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F4FA),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 8, top: 8),
              child: IconButton(
                icon: const Icon(
                  Icons.chevron_left,
                  size: 28,
                  color: Color(0xFF1A1A2E),
                ),
                onPressed: () => Navigator.maybePop(context),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 16),
                  Text(
                    widget.isEmail ? 'Verify your email' : 'Verify your number',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1A1A2E),
                    ),
                  ),
                  const SizedBox(height: 10),
                  RichText(
                    text: TextSpan(
                      style: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFF6B7280),
                        height: 1.5,
                      ),
                      children: [
                        const TextSpan(text: 'Enter the 6-digit code sent to '),
                        TextSpan(
                          text: widget.isEmail
                              ? widget.phoneNumber
                              : '+91 ${widget.phoneNumber}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A1A2E),
                          ),
                        ),
                        TextSpan(
                          text: widget.isEmail
                              ? '\nvia email.'
                              : '\nvia SMS & WhatsApp.',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  // OTP boxes
                  Stack(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: List.generate(6, (i) {
                          final text = _otpController.text;
                          final filled = i < text.length;
                          final active = i == text.length || (i == 5 && text.length == 6);
                          final digit = filled ? text[i] : '';
                          return Container(
                            width: 52,
                            height: 60,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: filled
                                  ? const Color(0xFFEDE9FA)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: active && _focusNode.hasFocus ? _brand : Colors.transparent,
                                width: 1.5,
                              ),
                            ),
                            child: Text(
                              digit,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                color: _brand,
                              ),
                            ),
                          );
                        }),
                      ),
                      Positioned.fill(
                        child: Opacity(
                          opacity: 0,
                          child: TextField(
                            controller: _otpController,
                            focusNode: _focusNode,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            autofocus: true,
                            decoration: const InputDecoration(
                              counterText: '',
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Resend timer
                  Center(
                    child: RichText(
                      text: TextSpan(
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF9CA3AF),
                        ),
                        children: [
                          TextSpan(
                            text: _secondsLeft > 0 ? 'Resend code in ' : '',
                          ),
                          if (_secondsLeft > 0)
                            TextSpan(
                              text: _timerText,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1A1A2E),
                              ),
                            )
                          else if (_isResending)
                            const WidgetSpan(
                              child: SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: _brand,
                                ),
                              ),
                            )
                          else if (_resendCount < 3)
                            WidgetSpan(
                              child: GestureDetector(
                                onTap: _resendOtp,
                                child: const Text(
                                  'Resend code',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: _brand,
                                  ),
                                ),
                              ),
                            )
                          else
                            const TextSpan(
                              text: 'Maximum attempts reached',
                              style: TextStyle(
                                color: Color(0xFFEF4444),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Consumer(builder: (context, ref, child) {
                    final authState = ref.watch(authProvider);
                    if (authState.error != null) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          authState.error!,
                          style: const TextStyle(color: Colors.red, fontSize: 13),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  }),
                ],
              ),
            ),
            const Spacer(),
            // Verify button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: Consumer(builder: (context, ref, child) {
                  final isLoading = ref.watch(authProvider).isLoading;
                  return SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _otpController.text.length == 6 && !isLoading
                          ? () async {
                              final success = await ref
                                  .read(authProvider.notifier)
                                  .verifyOtp(_otpController.text);
                              if (!mounted) return;
                              if (success) {
                                if (widget.fromInvite) {
                                  context.go(RouteNames.verified);
                                } else {
                                  // Temporary route until dashboard is moved to GoRouter
                                  context.go(RouteNames.dashboard);
                                }
                              }
                            }
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _brand,
                        disabledBackgroundColor: const Color(0xFFBBB6CC),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: isLoading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Verify',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                SizedBox(width: 8),
                                Icon(
                                  Icons.arrow_forward,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ],
                            ),
                    ),
                  );
                }),
            ),
          ],
        ),
      ),
    );
  }
}


