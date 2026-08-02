import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/services/auth_service.dart';
import '../provider/user_provider.dart';

const _brand = Color(0xFF2D1B8E);

class ProfileDetailScreen extends StatelessWidget {
  const ProfileDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFFF8F8FB),
      body: SafeArea(child: ProfileScreen(showBackButton: true)),
    );
  }
}

class ProfileScreen extends ConsumerStatefulWidget {
  final bool showBackButton;

  const ProfileScreen({super.key, this.showBackButton = false});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _notificationsEnabled = true;
  bool _biometricEnabled = false;
  Map<String, dynamic> _profile = {};

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(userProvider.notifier).fetchProfile();
    });
  }

  void _openEditProfile() {
    context.pushNamed(RouteNames.completeProfile).then((_) {
      if (mounted) {
        ref.read(userProvider.notifier).fetchProfile();
      }
    });
  }

  String _text(String key, {String fallback = '-'}) {
    final value = _profile[key];
    if (value == null) return fallback;
    if (value is List) {
      final text = value.map((e) => e.toString()).where((e) => e.isNotEmpty).join(', ');
      return text.isEmpty ? fallback : text;
    }
    if (value is Map) return fallback;
    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  String _nestedText(String parent, String key, {String fallback = '-'}) {
    final value = _profile[parent];
    if (value is! Map) return fallback;
    final child = value[key];
    if (child == null) return fallback;
    if (child is List) {
      final text = child.map((e) => e.toString()).where((e) => e.isNotEmpty).join(', ');
      return text.isEmpty ? fallback : text;
    }
    final text = child.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  String get _fullName {
    final name = _text('name', fallback: '');
    if (name.isNotEmpty) return name;
    final first = _text('f_name', fallback: '');
    final last = _text('l_name', fallback: '');
    final fullName = '$first $last'.trim();
    return fullName.isEmpty ? 'Your Profile' : fullName;
  }

  String get _mobile {
    final mobile = _text('mobile', fallback: '');
    if (mobile.isNotEmpty) return mobile;
    return _text('phone');
  }

  List<_InfoRowData> get _additionalDetails {
    final shownKeys = {
      'id',
      'name',
      'full_name',
      'f_name',
      'l_name',
      'profile_photo',
      'mobile',
      'phone',
      'email',
      'dob',
      'gender',
      'blood_group',
      'height',
      'weight',
      'knownDrugAllergies',
      'health_conditions',
      'primaryEmergencyContact',
      'secondaryEmergencyContact',
      'lifestyle',
      'familyDoctor',
      'healthInsurance',
      'roles',
      'children',
      'bloodTests',
      'healthCheckups',
      'specializedLabReports',
      'xRays',
      'ctScans',
      'mri',
      'petScans',
      'ultrasound',
      'prescriptions',
      'dischargeSummaries',
      'surgeryReports',
      'vaccinationRecords',
      'diabetesRecords',
      'bpLogs',
      'cardiacReports',
      'cancerTreatmentRecords',
      'wearableDevices',
      'homeDevices',
      'invitation_status',
      'status',
      'create_by',
      'children_count',
      'created_at',
      'parent_user_id',
      'family_name',
      'fromCache',
    };

    final rows = <_InfoRowData>[];
    for (final entry in _profile.entries) {
      if (shownKeys.contains(entry.key)) continue;
      _flattenValue(_formatLabel(entry.key), entry.value, rows);
    }
    return rows.take(20).toList();
  }

  void _flattenValue(String label, dynamic value, List<_InfoRowData> rows) {
    if (value == null) return;
    if (value is Map) {
      for (final entry in value.entries) {
        _flattenValue('$label ${_formatLabel(entry.key.toString())}', entry.value, rows);
      }
      return;
    }
    if (value is List) {
      final text = value.map((e) => e.toString()).where((e) => e.isNotEmpty).join(', ');
      if (text.isNotEmpty) rows.add(_InfoRowData(label, text));
      return;
    }
    final text = value.toString().trim();
    if (text.isNotEmpty) rows.add(_InfoRowData(label, text));
  }

  String _formatLabel(String key) {
    const labels = {
      'f_name': 'First Name',
      'l_name': 'Last Name',
      'dob': 'Date of Birth',
      'blood_group': 'Blood Group',
      'pin_code': 'PIN Code',
      'aadhaar': 'Aadhaar / Passport Number',
      'communication_method': 'Preferred Communication',
    };
    final custom = labels[key];
    if (custom != null) return custom;
    return key
        .replaceAll('_', ' ')
        .replaceAllMapped(RegExp(r'([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}')
        .split(' ')
        .where((word) => word.isNotEmpty)
        .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final userState = ref.watch(userProvider);
    final _loading = userState.isLoading;
    final error = userState.error;
    _profile = userState.profile ?? {};

    if (_loading && _profile.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: _brand));
    }

    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Color(0xFFEF4444), size: 40),
              const SizedBox(height: 12),
              Text(
                error,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF6B7280), fontSize: 14),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.read(userProvider.notifier).fetchProfile(),
                style: ElevatedButton.styleFrom(backgroundColor: _brand),
                child: const Text('Retry', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      );
    }

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(
              children: [
                Row(
                  children: [
                    if (widget.showBackButton)
                      IconButton(
                        onPressed: () => Navigator.maybePop(context),
                        icon: const Icon(Icons.chevron_left, color: Color(0xFF1A1A2E)),
                      )
                    else
                      const SizedBox(width: 48),
                    const Expanded(
                      child: Text(
                        'My Profile',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1A1A2E),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _openEditProfile,
                      icon: const Icon(Icons.edit_outlined, color: _brand, size: 18),
                      style: IconButton.styleFrom(
                        backgroundColor: const Color(0xFFEDE9FF),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _ProfileAvatar(profile: _profile),
                const SizedBox(height: 12),
                Text(
                  _fullName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _mobile,
                  style: const TextStyle(fontSize: 13, color: Color(0xFF9CA3AF)),
                ),
              ],
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
        SliverToBoxAdapter(
          child: _Section(
            title: 'Personal Information',
            children: [
              _InfoTile(icon: Icons.person_outline, label: 'First Name', value: _text('f_name')),
              _InfoTile(icon: Icons.person_outline, label: 'Last Name', value: _text('l_name')),
              _InfoTile(icon: Icons.phone_outlined, label: 'Mobile Number', value: _mobile),
              _InfoTile(icon: Icons.email_outlined, label: 'Email', value: _text('email')),
              _InfoTile(icon: Icons.cake_outlined, label: 'Date of Birth', value: _text('dob')),
              _InfoTile(icon: Icons.wc_outlined, label: 'Gender', value: _text('gender'), isLast: true),
            ],
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
        SliverToBoxAdapter(
          child: _Section(
            title: 'Health Information',
            children: [
              _InfoTile(icon: Icons.bloodtype_outlined, label: 'Blood Group', value: _text('blood_group')),
              _InfoTile(icon: Icons.medical_information_outlined, label: 'Medical Conditions', value: _text('health_conditions')),
              _InfoTile(icon: Icons.warning_amber_outlined, label: 'Drug Allergies', value: _text('knownDrugAllergies')),
              _InfoTile(icon: Icons.height_outlined, label: 'Height', value: _nestedText('lifestyle', 'height')),
              _InfoTile(icon: Icons.monitor_weight_outlined, label: 'Weight', value: _nestedText('lifestyle', 'weight'), isLast: true),
            ],
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
        SliverToBoxAdapter(
          child: _Section(
            title: 'Emergency Contact',
            children: [
              _InfoTile(icon: Icons.contact_emergency_outlined, label: 'Primary Name', value: _nestedText('primaryEmergencyContact', 'name')),
              _InfoTile(icon: Icons.group_outlined, label: 'Relationship', value: _nestedText('primaryEmergencyContact', 'relationship')),
              _InfoTile(icon: Icons.phone_outlined, label: 'Mobile Number', value: _nestedText('primaryEmergencyContact', 'mobile'), isLast: true),
            ],
          ),
        ),
        if (_additionalDetails.isNotEmpty) ...[
          const SliverToBoxAdapter(child: SizedBox(height: 16)),
          SliverToBoxAdapter(
            child: _Section(
              title: 'Other Profile Details',
              children: [
                for (var i = 0; i < _additionalDetails.length; i++)
                  _InfoTile(
                    icon: Icons.info_outline,
                    label: _additionalDetails[i].label,
                    value: _additionalDetails[i].value,
                    isLast: i == _additionalDetails.length - 1,
                  ),
              ],
            ),
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
        SliverToBoxAdapter(
          child: _Section(
            title: 'Settings',
            children: [
              _ToggleTile(
                icon: Icons.notifications_outlined,
                label: 'Push Notifications',
                value: _notificationsEnabled,
                onChanged: (v) => setState(() => _notificationsEnabled = v),
              ),
              _ToggleTile(
                icon: Icons.fingerprint,
                label: 'Biometric Login',
                value: _biometricEnabled,
                onChanged: (v) => setState(() => _biometricEnabled = v),
                isLast: true,
              ),
            ],
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

class _InfoRowData {
  final String label;
  final String value;

  const _InfoRowData(this.label, this.value);
}

class _ProfileAvatar extends StatelessWidget {
  final Map<String, dynamic> profile;

  const _ProfileAvatar({required this.profile});

  @override
  Widget build(BuildContext context) {
    final photoUrl = AuthService.instance.profilePhotoUrl(profile);
    return Stack(
      children: [
        Container(
          width: 84,
          height: 84,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: const Color(0xFFEDE9FF),
            borderRadius: BorderRadius.circular(22),
          ),
          child: photoUrl == null
              ? const Icon(Icons.person, color: _brand, size: 44)
              : Image.network(
                  photoUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(Icons.person, color: _brand, size: 44),
                ),
        ),
        Positioned(
          bottom: 0,
          right: 0,
          child: Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: _brand,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.camera_alt, color: Colors.white, size: 14),
          ),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 10),
            child: Text(
              title.toUpperCase(),
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: Color(0xFF9CA3AF),
                letterSpacing: 1.2,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final bool isLast;
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE9FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: _brand, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF9CA3AF))),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1A2E),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (!isLast)
          const Divider(height: 1, indent: 64, endIndent: 16, color: Color(0xFFF3F4F6)),
      ],
    );
  }
}

class _ToggleTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool value, isLast;
  final ValueChanged<bool> onChanged;
  const _ToggleTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE9FF),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: _brand, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A2E),
                  ),
                ),
              ),
              Switch(value: value, onChanged: onChanged, activeThumbColor: _brand),
            ],
          ),
        ),
        if (!isLast)
          const Divider(height: 1, indent: 64, endIndent: 16, color: Color(0xFFF3F4F6)),
      ],
    );
  }
}
