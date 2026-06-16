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
  final _emailController = TextEditingController();
  final _allergiesController = TextEditingController();
  bool _loading = false;
  bool _fetching = true;
  bool _showAllDetails = false;
  String? _error;
  Map<String, dynamic>? _profile;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _allergiesController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _fetching = true;
      _error = null;
    });
    try {
      final profile = await AuthService.instance.getProfile();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        final email = profile['email']?.toString() ?? '';
        if (email.isNotEmpty) _emailController.text = email;
        _fetching = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _fetching = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _fetching = false;
      });
    }
  }

  String _displayName(Map<String, dynamic> profile) {
    final fullName = profile['full_name']?.toString().trim() ?? '';
    if (fullName.isNotEmpty) return fullName;
    final f = profile['f_name']?.toString() ?? '';
    final l = profile['l_name']?.toString() ?? '';
    return '$f $l'.trim();
  }

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  String _formatDob(String? dob) {
    if (dob == null || dob.isEmpty) return '—';
    try {
      final date = DateTime.parse(dob);
      return '${date.day} ${_months[date.month - 1]} ${date.year}';
    } catch (_) {
      return dob;
    }
  }

  String _formatValue(dynamic value) {
    if (value == null) return '—';
    if (value is List) {
      if (value.isEmpty) return '—';
      return value.map(_formatValue).join(', ');
    }
    if (value is Map) {
      final rows = value.entries
          .map((entry) {
            final display = _formatValue(entry.value);
            if (display == '—') return '';
            return '${_formatLabel(entry.key.toString())}: $display';
          })
          .where((row) => row.isNotEmpty)
          .toList();
      return rows.isEmpty ? '—' : rows.join('\n');
    }
    final text = value.toString().trim();
    return text.isEmpty ? '—' : text;
  }

  String _formatDateTime(String? value) {
    if (value == null || value.isEmpty) return '—';
    try {
      final date = DateTime.parse(value);
      final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
      final minute = date.minute.toString().padLeft(2, '0');
      final period = date.hour >= 12 ? 'PM' : 'AM';
      return '${date.day} ${_months[date.month - 1]} ${date.year}, $hour:$minute $period';
    } catch (_) {
      return value;
    }
  }

  String _formatLabel(String key) {
    final spaced = key
        .replaceAll('_', ' ')
        .replaceAllMapped(RegExp(r'([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}');
    return spaced
        .split(' ')
        .map((word) {
          if (word.isEmpty) return word;
          final lower = word.toLowerCase();
          if (lower == 'id') return 'ID';
          if (lower == 'bmi') return 'BMI';
          if (lower == 'tpa') return 'TPA';
          return '${word[0].toUpperCase()}${word.substring(1)}';
        })
        .join(' ');
  }

  List<MapEntry<String, String>> _allProfileFields(Map<String, dynamic> profile) {
    const orderedKeys = [
      'id',
      'f_name',
      'l_name',
      'full_name',
      'email',
      'mobile',
      'alternate_mobile',
      'dob',
      'gender',
      'marital_status',
      'nationality',
      'blood_group',
      'aadhaar',
      'occupation',
      'preferred_language',
      'communication_method',
      'health_conditions',
      'address',
      'off_address',
      'city',
      'state',
      'pin_code',
      'country',
      'add_under',
      'profile_photo',
      'aadhaar_file_url',
      'aadhaar_file_back_url',
      'emergency_contact_status',
      'primaryEmergencyContact',
      'secondaryEmergencyContact',
      'preferredHospital',
      'preferredFamilyMemberToNotify',
      'organDonorStatus',
      'medicalConditions',
      'surgicalHistory',
      'hospitalizationHistory',
      'medications',
      'knownDrugAllergies',
      'foodAllergies',
      'environmentalAllergies',
      'adverseDrugReactions',
      'familyDoctor',
      'treatingSpecialists',
      'preferredNetworks',
      'healthInsurance',
      'corporateInsurance',
      'internationalInsurance',
      'policyDocuments',
      'tpaCard',
      'lifestyle',
      'seniorCareAssessment',
      'roles',
      'invitation_status',
      'status',
      'children_count',
      'parent_user_id',
      'create_by',
      'created_at',
      'family_name',
      'children',
    ];

    final entries = <MapEntry<String, String>>[];
    final addedKeys = <String>{};
    for (final key in orderedKeys) {
      if (!profile.containsKey(key)) continue;
      if (!addedKeys.add(key)) continue;
      final value = profile[key];
      final display = key == 'dob'
          ? _formatDob(value?.toString())
          : key == 'created_at'
              ? _formatDateTime(value?.toString())
              : _formatValue(value);
      entries.add(MapEntry(_formatLabel(key), display));
    }
    for (final entry in profile.entries) {
      if (!addedKeys.add(entry.key)) continue;
      entries.add(MapEntry(_formatLabel(entry.key), _formatValue(entry.value)));
    }
    return entries;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F4FA),
      body: SafeArea(
        child: Column(
          children: [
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
              child: _fetching
                  ? const Center(child: CircularProgressIndicator(color: _brand))
                  : _profile == null
                      ? _errorView()
                      : SingleChildScrollView(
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
                                      'Pre-filled by Care Manager',
                                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _brand),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              _profileHeader(_profile!),
                              const SizedBox(height: 16),
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Column(
                                  children: [
                                    _ProfileRow(
                                      icon: Icons.person_outline,
                                      label: 'Full name',
                                      value: _displayName(_profile!),
                                    ),
                                    _divider(),
                                    _ProfileRow(
                                      icon: Icons.calendar_today_outlined,
                                      label: 'Date of birth',
                                      value: _formatDob(_profile!['dob']?.toString()),
                                    ),
                                    _divider(),
                                    _ProfileRow(
                                      icon: Icons.person_outline,
                                      label: 'Gender',
                                      value: _formatValue(_profile!['gender']),
                                    ),
                                    _divider(),
                                    _ProfileRow(
                                      icon: Icons.water_drop_outlined,
                                      label: 'Blood group',
                                      value: _formatValue(_profile!['blood_group']),
                                    ),
                                    _divider(),
                                    _ProfileRow(
                                      icon: Icons.favorite_outline,
                                      label: 'Marital status',
                                      value: _formatValue(_profile!['marital_status']),
                                    ),
                                    _divider(),
                                    _ProfileRow(
                                      icon: Icons.phone_outlined,
                                      label: 'Mobile',
                                      value: _formatValue(_profile!['mobile']),
                                    ),
                                    _divider(),
                                    _ProfileRow(
                                      icon: Icons.email_outlined,
                                      label: 'Email',
                                      value: _formatValue(_profile!['email']),
                                    ),
                                    _divider(),
                                    _ProfileRow(
                                      icon: Icons.location_on_outlined,
                                      label: 'Address',
                                      value: _formatValue(_profile!['address']),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              _allDetailsSection(_profile!),
                              const SizedBox(height: 24),
                              const Text(
                                'Add your details',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E)),
                              ),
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
            if (_error != null && _profile != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
              ),
            if (_profile != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _loading
                        ? null
                        : () async {
                            setState(() {
                              _loading = true;
                              _error = null;
                            });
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
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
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

  Widget _errorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Color(0xFFEF4444), size: 40),
            const SizedBox(height: 12),
            Text(
              _error ?? 'Failed to load profile',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF6B7280), fontSize: 14),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadProfile,
              style: ElevatedButton.styleFrom(backgroundColor: _brand),
              child: const Text('Retry', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _profileHeader(Map<String, dynamic> profile) {
    final photoUrl = AuthService.instance.profilePhotoUrl(profile);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: photoUrl != null
                ? Image.network(
                    photoUrl,
                    width: 64,
                    height: 64,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _avatarPlaceholder(),
                  )
                : _avatarPlaceholder(),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _displayName(profile),
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E)),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatValue(profile['status']),
                  style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatarPlaceholder() {
    return Container(
      width: 64,
      height: 64,
      color: const Color(0xFFEDE9FA),
      child: const Icon(Icons.person, color: _brand, size: 32),
    );
  }

  Widget _allDetailsSection(Map<String, dynamic> profile) {
    final fields = _allProfileFields(profile);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _showAllDetails = !_showAllDetails),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  const Icon(Icons.list_alt, size: 20, color: Color(0xFF8B7FCC)),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Text(
                      'View all profile details',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E)),
                    ),
                  ),
                  Icon(
                    _showAllDetails ? Icons.expand_less : Icons.expand_more,
                    color: const Color(0xFF9CA3AF),
                  ),
                ],
              ),
            ),
          ),
          if (_showAllDetails) ...[
            const Divider(height: 1, color: Color(0xFFF0EEF8)),
            ...fields.map((entry) {
              final isLast = entry == fields.last;
              return Column(
                children: [
                  _DetailRow(label: entry.key, value: entry.value),
                  if (!isLast) _divider(),
                ],
              );
            }),
          ],
        ],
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

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF))),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF1A1A2E)),
            ),
          ),
        ],
      ),
    );
  }
}
