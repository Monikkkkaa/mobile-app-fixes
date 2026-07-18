import 'package:flutter/material.dart';
import '../core/services/auth_service.dart';
import 'dashboard_screen.dart';

const _brand = Color(0xFF4B1FBF);
const _arcColor = Color(0xFF5A2FCC);

class WelcomeScreen extends StatelessWidget {
  final String userName;
  const WelcomeScreen({super.key, this.userName = ''});

  /// Returns initials for a given name string (e.g. "Priya Nair" → "PN").
  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return name.isNotEmpty ? name[0].toUpperCase() : 'CM';
  }

  /// Resolves the care manager name from AuthService, falling back to the
  /// profile's care_manager nested object, then a generic label.
  String _careManagerName() {
    final auth = AuthService.instance;

    // 1. Best source: name passed in via the invitation deep link
    if (auth.invitedBy != null && auth.invitedBy!.isNotEmpty) {
      return auth.invitedBy!;
    }

    // 2. Fallback: name embedded in the profile data returned after login
    final profile = auth.currentUser;
    if (profile != null) {
      for (final key in ['care_manager', 'careManager', 'assigned_care_manager']) {
        final cm = profile[key];
        if (cm is Map) {
          final n = (cm['name'] ?? '').toString().trim();
          if (n.isNotEmpty) return n;
          final f = (cm['f_name'] ?? '').toString().trim();
          final l = (cm['l_name'] ?? '').toString().trim();
          final full = '$f $l'.trim();
          if (full.isNotEmpty) return full;
        }
      }
      for (final key in ['care_manager_name', 'careManagerName']) {
        final n = (profile[key] ?? '').toString().trim();
        if (n.isNotEmpty) return n;
      }
    }

    return 'Care Manager';
  }

  /// Resolves the family plan name from AuthService.
  String _familyName() {
    final auth = AuthService.instance;
    if (auth.invitationFamilyName != null && auth.invitationFamilyName!.isNotEmpty) {
      return auth.invitationFamilyName!;
    }
    // Try extracting from profile if available
    final profile = auth.currentUser;
    if (profile != null) {
      for (final key in ['family_name', 'familyName', 'plan_name']) {
        final n = (profile[key] ?? '').toString().trim();
        if (n.isNotEmpty) return n;
      }
    }
    return 'your family';
  }

  @override
  Widget build(BuildContext context) {
    final careManager = _careManagerName();
    final familyLabel = _familyName();
    final firstName = careManager.split(' ').first;

    return Scaffold(
      backgroundColor: _brand,
      body: SafeArea(
        child: Stack(
          children: [
            // Decorative arcs
            Positioned(top: -20, right: -120, child: _arc(340)),
            Positioned(top: 80, right: -180, child: _arc(380)),
            Positioned(bottom: -80, left: -60, child: _arc(320)),
            Positioned(bottom: -20, right: -100, child: _arc(280)),
            // Small arc around checkmark
            Positioned(
              top: MediaQuery.of(context).size.height * 0.28,
              left: MediaQuery.of(context).size.width * 0.18,
              child: _arc(200),
            ),
            Column(
              children: [
                const Spacer(),
                // White checkmark circle
                Container(
                  width: 88,
                  height: 88,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check, color: _brand, size: 40),
                ),
                const SizedBox(height: 28),
                // Onboarding complete badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.circle, size: 10, color: Color(0xFF4ADE80)),
                      SizedBox(width: 8),
                      Text(
                        'Onboarding complete',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                // Headline
                const Text(
                  'Welcome aboard.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Text(
                    'Your profile is active and linked to the $familyLabel health plan. $firstName is here whenever you need anything.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 14,
                      height: 1.6,
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                // Care manager card
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 40),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: const Color(0xFFE8D5F5),
                        child: Text(
                          _initials(careManager),
                          style: const TextStyle(
                            color: _brand,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            careManager,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const Text(
                            'Your Care\nManager',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                // CTA button
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                  child: SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => DashboardScreen(userName: userName)),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Enter Hundred Plus',
                            style: TextStyle(
                              color: _brand,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(width: 8),
                          Icon(Icons.arrow_forward, color: _brand, size: 18),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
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
