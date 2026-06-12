import 'package:flutter/material.dart';
import '../core/network/api_client.dart';
import '../core/services/auth_service.dart';
import 'welcome_screen.dart';

const _brand = Color(0xFF4B1FBF);

class CompleteProfileScreen extends StatefulWidget {
  const CompleteProfileScreen({super.key});

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final _emailController = TextEditingController(text: 'sunita.s@gmail.com');
  final _allergiesController = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _allergiesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F4FA),
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left, size: 28, color: Color(0xFF1A1A2E)),
                    onPressed: () => Navigator.maybePop(context),
                  ),
                  const Expanded(
                    child: Text(
                      'Step 2 of 2',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: Color(0xFF9CA3AF), fontWeight: FontWeight.w500),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            // Progress bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  Expanded(child: _bar(filled: true)),
                  const SizedBox(width: 6),
                  Expanded(child: _bar(filled: true)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Review your profile',
                      style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E)),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Your Care Manager pre-filled these. Edit anything that needs correcting, then confirm.',
                      style: TextStyle(fontSize: 14, color: Color(0xFF6B7280), height: 1.5),
                    ),
                    const SizedBox(height: 16),
                    // Pre-filled badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEDE9FA),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.auto_awesome, size: 14, color: _brand),
                          SizedBox(width: 6),
                          Text(
                            'Pre-filled by Amit Patel',
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _brand),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Read-only fields card
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          _ProfileRow(icon: Icons.person_outline, label: 'Full name', value: 'Sunita Sharma'),
                          _divider(),
                          _ProfileRow(icon: Icons.calendar_today_outlined, label: 'Date of birth', value: '22 Sep 1975'),
                          _divider(),
                          _ProfileRow(icon: Icons.person_outline, label: 'Gender', value: 'Female'),
                          _divider(),
                          _ProfileRow(icon: Icons.water_drop_outlined, label: 'Blood group', value: 'B+'),
                          _divider(),
                          _ProfileRow(icon: Icons.flag_outlined, label: 'Relationship', value: 'Spouse · under Rajesh Sharma'),
                          _divider(),
                          _ProfileRow(icon: Icons.phone_outlined, label: 'Mobile', value: '+91 98765 43211'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text('Add your details', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E))),
                    const SizedBox(height: 12),
                    const Text('Email (optional)', style: TextStyle(fontSize: 13, color: Color(0xFF6B7280))),
                    const SizedBox(height: 8),
                    _inputField(
                      controller: _emailController,
                      hint: 'your@email.com',
                      icon: Icons.mail_outline,
                    ),
                    const SizedBox(height: 16),
                    const Text('Known allergies (optional)', style: TextStyle(fontSize: 13, color: Color(0xFF6B7280))),
                    const SizedBox(height: 8),
                    _inputField(
                      controller: _allergiesController,
                      hint: 'e.g. Penicillin, Pollen',
                      icon: Icons.warning_amber_outlined,
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
              ),
            // Confirm button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _loading
                      ? null
                      : () async {
                          setState(() { _loading = true; _error = null; });
                          try {
                            final fields = <String, dynamic>{};
                            if (_emailController.text.trim().isNotEmpty) {
                              fields['email'] = _emailController.text.trim();
                            }
                            await AuthService.instance.updateProfile(fields);
                            if (!mounted) return;
                            Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) => WelcomeScreen(
                                  userName: AuthService.instance.userName,
                                ),
                              ),
                            );
                          } on ApiException catch (e) {
                            setState(() => _error = e.message);
                          } catch (e) {
                            setState(() => _error = e.toString());
                          } finally {
                            if (mounted) setState(() => _loading = false);
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _brand,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: _loading
                      ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('Confirm & finish', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                            SizedBox(width: 8),
                            Icon(Icons.check, color: Colors.white, size: 20),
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

  Widget _bar({required bool filled}) => Container(
        height: 3,
        decoration: BoxDecoration(
          color: filled ? _brand : const Color(0xFFDDD9F0),
          borderRadius: BorderRadius.circular(2),
        ),
      );

  Widget _divider() => const Divider(height: 1, indent: 56, color: Color(0xFFF0EEF8));

  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: controller,
        style: const TextStyle(fontSize: 14, color: Color(0xFF1A1A2E)),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: Color(0xFFBBB6CC), fontSize: 14),
          prefixIcon: Icon(icon, color: const Color(0xFF9CA3AF), size: 18),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ProfileRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Icon(icon, size: 20, color: const Color(0xFF8B7FCC)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF))),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E))),
              ],
            ),
          ),
          Icon(Icons.edit_outlined, size: 18, color: Colors.grey[350]),
        ],
      ),
    );
  }
}
