import 'dart:async';
import 'package:flutter/material.dart';
import '../core/network/api_client.dart';
import '../core/services/auth_service.dart';
import 'dashboard_screen.dart';
import 'verified_screen.dart';

const _brand = Color(0xFF4B1FBF);

class OtpScreen extends StatefulWidget {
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
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final List<String> _digits = List.filled(6, '');
  int _activeIndex = 0;
  int _secondsLeft = 30;
  Timer? _timer;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _startTimer();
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
    super.dispose();
  }

  void _onKey(String key) {
    if (key == '<') {
      // Backspace
      if (_activeIndex > 0) {
        setState(() {
          _activeIndex--;
          _digits[_activeIndex] = '';
        });
      } else if (_digits[0].isNotEmpty) {
        setState(() => _digits[0] = '');
      }
    } else {
      if (_activeIndex < 6) {
        setState(() {
          _digits[_activeIndex] = key;
          if (_activeIndex < 5) _activeIndex++;
        });
      }
    }
  }

  bool get _isComplete => _digits.every((d) => d.isNotEmpty);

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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(6, (i) {
                      final filled = _digits[i].isNotEmpty;
                      final active = i == _activeIndex;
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
                            color: active ? _brand : Colors.transparent,
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          _digits[i],
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: _brand,
                          ),
                        ),
                      );
                    }),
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
                          else
                            WidgetSpan(
                              child: GestureDetector(
                                onTap: _startTimer,
                                child: const Text(
                                  'Resend code',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: _brand,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _error!,
                      style: const TextStyle(color: Colors.red, fontSize: 13),
                    ),
                  ],
                ],
              ),
            ),
            const Spacer(),
            // Custom numpad
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _Numpad(onKey: _onKey),
            ),
            // Verify button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isComplete && !_loading
                      ? () async {
                          final navigator = Navigator.of(context);
                          setState(() {
                            _loading = true;
                            _error = null;
                          });
                          try {
                            await AuthService.instance.verifyOtp(
                              _digits.join(),
                            );
                            if (!mounted) return;
                            navigator.pushAndRemoveUntil(
                              MaterialPageRoute(
                                builder: (_) => widget.fromInvite
                                    ? VerifiedScreen(
                                        name: AuthService.instance.userName,
                                      )
                                    : DashboardScreen(
                                        userName: AuthService.instance.userName,
                                      ),
                              ),
                              (_) => false,
                            );
                          } on ApiException catch (e) {
                            setState(() => _error = e.message);
                          } catch (e) {
                            setState(() => _error = e.toString());
                          } finally {
                            if (mounted) setState(() => _loading = false);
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
                  child: _loading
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Numpad extends StatelessWidget {
  final ValueChanged<String> onKey;
  const _Numpad({required this.onKey});

  @override
  Widget build(BuildContext context) {
    const keys = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['', '0', '<'],
    ];
    return Column(
      children: keys.map((row) {
        return Row(
          children: row.map((k) {
            if (k.isEmpty) return const Expanded(child: SizedBox());
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.all(5),
                child: GestureDetector(
                  onTap: () => onKey(k),
                  child: Container(
                    height: 64,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    alignment: Alignment.center,
                    child: k == '<'
                        ? const Icon(
                            Icons.chevron_left,
                            size: 24,
                            color: Color(0xFF1A1A2E),
                          )
                        : Text(
                            k,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1A1A2E),
                            ),
                          ),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      }).toList(),
    );
  }
}
