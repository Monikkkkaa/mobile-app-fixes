import 'package:flutter/material.dart';
import 'complete_profile_screen.dart';

const _brand = Color(0xFF4B1FBF);
const _arcColor = Color(0xFF5A2FCC);

class VerifiedScreen extends StatelessWidget {
  final String name;
  const VerifiedScreen({super.key, this.name = 'Sunita'});

  @override
  Widget build(BuildContext context) {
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
            Column(
              children: [
                const Spacer(),
                // Checkmark circle
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check, color: Colors.white, size: 38),
                ),
                const SizedBox(height: 20),
                // Accepted badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Accepted',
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
                Text(
                  "You're verified,\n$name.",
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Text(
                    'One last step — review the details your Care Manager pre-filled and complete your profile.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 14,
                      height: 1.55,
                    ),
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
                        MaterialPageRoute(builder: (_) => const CompleteProfileScreen()),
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
                            'Complete your profile',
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
