import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/routes/route_names.dart';

const _brand = Color(0xFF4B1FBF);
const _arcColor = Color(0xFF5A2FCC);

class InvitationScreen extends StatefulWidget {
  /// Name of the person being invited (may be empty).
  final String name;

  /// Who sent the invitation (e.g. "Admin", "Amit Patel").
  final String invitedBy;

  /// Family name shown in the headline.
  final String familyName;

  /// Expiry timestamp string from the URL (e.g. "June 16, 2026 11:22 UTC").
  final String? expires;

  /// Invitation token from the URL.
  final String? token;

  const InvitationScreen({
    super.key,
    this.name = '',
    this.invitedBy = 'Admin',
    this.familyName = '',
    this.expires,
    this.token,
  });

  @override
  State<InvitationScreen> createState() => _InvitationScreenState();
}

class _InvitationScreenState extends State<InvitationScreen> {
  Timer? _timer;
  Duration _remaining = Duration.zero;
  bool _isExpired = false;

  @override
  void initState() {
    super.initState();
    _computeExpiry();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _computeExpiry());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _computeExpiry() {
    if (widget.expires == null || widget.expires!.isEmpty) {
      // No expiry provided — show nothing special
      return;
    }
    final expiryDate = _parseExpiry(widget.expires!);
    if (expiryDate == null) return;

    final now = DateTime.now().toUtc();
    final diff = expiryDate.difference(now);

    setState(() {
      if (diff.isNegative) {
        _isExpired = true;
        _remaining = Duration.zero;
      } else {
        _isExpired = false;
        _remaining = diff;
      }
    });
  }

  /// Parses expiry strings like "June 16, 2026 11:22 UTC".
  DateTime? _parseExpiry(String raw) {
    try {
      // Try Dart's built-in parser first
      return DateTime.parse(raw).toUtc();
    } catch (_) {}

    // Handle "June 16, 2026 11:22 UTC" format
    try {
      final cleaned = raw.replaceAll(',', '').replaceAll(' UTC', '').trim();
      final parts = cleaned.split(RegExp(r'\s+'));
      if (parts.length >= 4) {
        final monthStr = parts[0];
        final day = int.parse(parts[1]);
        final year = int.parse(parts[2]);
        final timeParts = parts[3].split(':');
        final hour = int.parse(timeParts[0]);
        final minute = timeParts.length > 1 ? int.parse(timeParts[1]) : 0;

        const months = {
          'January': 1, 'February': 2, 'March': 3, 'April': 4,
          'May': 5, 'June': 6, 'July': 7, 'August': 8,
          'September': 9, 'October': 10, 'November': 11, 'December': 12,
        };
        final month = months[monthStr];
        if (month != null) {
          return DateTime.utc(year, month, day, hour, minute);
        }
      }
    } catch (_) {}
    return null;
  }

  String get _expiryText {
    if (_isExpired) return 'Invitation has expired';
    final days = _remaining.inDays;
    final hours = _remaining.inHours % 24;
    final minutes = _remaining.inMinutes % 60;
    if (days > 0) return 'Invitation expires in ${days}d ${hours}h';
    if (hours > 0) return 'Invitation expires in ${hours}h ${minutes}m';
    return 'Invitation expires in ${minutes}m';
  }

  String get _inviterInitials {
    final parts = widget.invitedBy.trim().split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return widget.invitedBy.isNotEmpty
        ? widget.invitedBy[0].toUpperCase()
        : 'A';
  }

  @override
  Widget build(BuildContext context) {
    // Store the invitation token in AuthService for the auth flow
    if (widget.token != null) {
      AuthService.instance.invitationToken = widget.token;
    }
    // Store invitation context so WelcomeScreen can show real info
    AuthService.instance.invitedBy = widget.invitedBy.isNotEmpty ? widget.invitedBy : null;
    AuthService.instance.invitationFamilyName = widget.familyName.isNotEmpty ? widget.familyName : null;

    return Scaffold(
      backgroundColor: _brand,
      body: SafeArea(
        child: Stack(
          children: [
            // Decorative arcs
            Positioned(
              top: -20,
              right: -120,
              child: _arc(340),
            ),
            Positioned(
              top: 80,
              right: -180,
              child: _arc(380),
            ),
            Positioned(
              bottom: -60,
              right: -80,
              child: _arc(300),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Logo
                  _Logo(),
                  const Spacer(),
                  // Inviter row
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: const Color(0xFFE8D5F5),
                        child: Text(
                          _inviterInitials,
                          style: const TextStyle(
                            color: _brand,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.invitedBy,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            'invites you to join',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.75),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.familyName.isNotEmpty
                        ? 'The ${widget.familyName}\nhealth plan.'
                        : 'The health plan.',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 16),
                  RichText(
                    text: TextSpan(
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.85),
                        fontSize: 14,
                        height: 1.55,
                      ),
                      children: [
                        TextSpan(
                          text: widget.name.isNotEmpty
                              ? "${widget.name}, you've been added as a "
                              : "You've been added as a ",
                        ),
                        const TextSpan(
                          text: 'secondary member',
                          style: TextStyle(fontWeight: FontWeight.w700, color: Colors.white),
                        ),
                        const TextSpan(
                          text: " by your family's Care Manager. Activate your account to access concierge healthcare — coordinated end-to-end.",
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Expiry badge — full width
                  if (widget.expires != null && widget.expires!.isNotEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        color: _isExpired
                            ? Colors.red.withOpacity(0.2)
                            : Colors.white.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _isExpired ? Icons.error_outline : Icons.access_time_rounded,
                            size: 16,
                            color: _isExpired
                                ? Colors.red[200]
                                : Colors.white.withOpacity(0.9),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _expiryText,
                            style: TextStyle(
                              color: _isExpired
                                  ? Colors.red[200]
                                  : Colors.white.withOpacity(0.9),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 20),
                  // Accept button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isExpired
                          ? null
                          : () => context.go(RouteNames.login),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        disabledBackgroundColor: Colors.white.withOpacity(0.3),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _isExpired ? 'Invitation expired' : 'Accept & continue',
                            style: TextStyle(
                              color: _isExpired ? Colors.white54 : _brand,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (!_isExpired) ...[
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward, color: _brand, size: 18),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: GestureDetector(
                      onTap: () {},
                      child: RichText(
                        text: TextSpan(
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.7),
                            fontSize: 14,
                          ),
                          children: const [
                            TextSpan(text: 'Not you? '),
                            TextSpan(
                              text: 'Decline invitation',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _arc(double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: _arcColor, width: 1.5),
        ),
      );
}

class _Logo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 36,
          height: 36,
          child: CustomPaint(painter: _CirclePainter()),
        ),
        const SizedBox(width: 8),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'hundred plus',
              style: TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
              ),
            ),
            Text(
              'live beyond',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 9,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CirclePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 1;
    canvas.drawCircle(center, r, paint);
    // Small arc inside top-left
    final arcPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: Offset(size.width * 0.38, size.height * 0.38), radius: r * 0.45),
      3.2,
      2.2,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
