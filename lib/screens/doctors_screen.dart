import 'dart:convert';
import 'package:flutter/material.dart';
import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/services/auth_service.dart';
import 'app_bottom_nav.dart';
import 'apps_screen.dart';
import 'menu_screen.dart';
import 'dashboard_screen.dart';
import 'appointment_detail_screen.dart';
import 'doctor_appointment_request_screen.dart';
import 'doctor_detail_screen.dart';

const _brand = Color(0xFF2D1B8E);

class DoctorsScreen extends StatefulWidget {
  final int initialTab;

  const DoctorsScreen({super.key, this.initialTab = 1});

  @override
  State<DoctorsScreen> createState() => _DoctorsScreenState();
}

class _DoctorsScreenState extends State<DoctorsScreen> {
  int _selectedCategory = 0;
  int _selectedTab = 1;

  final _categories = const [
    'Cardiology',
    'Neurology',
    'Oncology',
    'Pediatrics',
  ];

  List<Doctor> _doctors = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab;
    _fetchDoctors();
  }

  void _openProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MenuScreen()),
    );
  }

  Future<void> _fetchDoctors() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final token = await AuthService.instance.ensureAccessToken();
      final data = await _getFirstSuccessful(['/api/v1/doctor', '/api/v1/doctors'], token: token);
      final doctorsData = _extractList(data);
      if (!mounted) return;
      setState(() {
        _doctors = doctorsData.whereType<Map>().map((d) => Doctor.fromJson(Map<String, dynamic>.from(d))).toList();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = e.toString().replaceFirst(RegExp(r'ApiException\(\d+\): '), '');
      });
      debugPrint('Error fetching doctors: $e');
    }
  }

  Future<Map<String, dynamic>> _getFirstSuccessful(List<String> paths, {String? token}) async {
    Object? lastError;
    for (final path in paths) {
      try {
        return await ApiClient.instance.get(path, token: token);
      } catch (error) {
        lastError = error;
      }
    }
    throw lastError ?? const ApiException(0, 'Unable to load doctors');
  }

  List<dynamic> _extractList(Map<String, dynamic> data) {
    final raw = data['data'];
    if (raw is List) return raw;
    if (raw is Map) {
      for (final key in ['doctors', 'items', 'results', 'data']) {
        final value = raw[key];
        if (value is List) return value;
      }
    }
    for (final key in ['doctors', 'items', 'results']) {
      final value = data[key];
      if (value is List) return value;
    }
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8FB),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _selectedTab == 2
                  ? _ScheduleScreen(onProfileTap: _openProfile)
                  : CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Expanded(
                                      child: Text(
                                        'Find Your\nSpecialist',
                                        style: TextStyle(
                                          fontSize: 30,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF1A1A2E),
                                          height: 1.15,
                                        ),
                                      ),
                                    ),
                                    _ProfileIconButton(onTap: _openProfile),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Verified experts matched to your healthcare needs.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF9CA3AF),
                                  ),
                                ),
                                const SizedBox(height: 20),
                                // Search bar
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFFE5E7EB),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.search,
                                        color: Color(0xFF9CA3AF),
                                        size: 20,
                                      ),
                                      const SizedBox(width: 10),
                                      const Expanded(
                                        child: Text(
                                          'Search doctors, specialties...',
                                          style: TextStyle(
                                            color: Color(0xFFD1D5DB),
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                      const Icon(
                                        Icons.tune,
                                        color: Color(0xFF9CA3AF),
                                        size: 20,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],
                            ),
                          ),
                        ),
                        // Category chips
                        SliverToBoxAdapter(
                          child: SizedBox(
                            height: 40,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                              ),
                              itemCount: _categories.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (_, i) {
                                final selected = i == _selectedCategory;
                                return GestureDetector(
                                  onTap: () =>
                                      setState(() => _selectedCategory = i),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected ? _brand : Colors.white,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: selected
                                            ? _brand
                                            : const Color(0xFFE5E7EB),
                                      ),
                                    ),
                                    child: Text(
                                      _categories[i],
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: selected
                                            ? Colors.white
                                            : const Color(0xFF6B7280),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 16)),
                        // Doctor cards
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          sliver: _isLoading
                              ? const SliverFillRemaining(
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: _brand,
                                    ),
                                  ),
                                )
                              : _error != null
                              ? SliverFillRemaining(
                                  child: _DoctorsErrorState(
                                    message: _error!,
                                    onRetry: _fetchDoctors,
                                  ),
                                )
                              : _doctors.isEmpty
                              ? const SliverFillRemaining(
                                  child: Center(
                                    child: Text(
                                      'No doctors found',
                                      style: TextStyle(
                                        color: Color(0xFF9CA3AF),
                                      ),
                                    ),
                                  ),
                                )
                              : SliverList(
                                  delegate: SliverChildBuilderDelegate(
                                    (_, i) => Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 16,
                                      ),
                                      child: _DoctorCard(doctor: _doctors[i]),
                                    ),
                                    childCount: _doctors.length,
                                  ),
                                ),
                        ),
                      ],
                    ),
            ),
            // Bottom nav
            _BottomNav(
              selectedIndex: appNavAppointments,
              onTap: (i) {
                if (i == appNavHome) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const DashboardScreen()),
                  );
                } else if (i == appNavAppointments) {
                  setState(() => _selectedTab = 2);
                } else if (i == appNavServices) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AppsScreen()),
                  );
                } else {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const MenuScreen()),
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}


class _DoctorCard extends StatelessWidget {
  final Doctor doctor;
  const _DoctorCard({required this.doctor});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DoctorDetailScreen(doctor: doctor),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar
                Container(
                  width: 60,
                  height: 60,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: doctor.avatarColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: (doctor.profilePhoto != null &&
                          doctor.profilePhoto!.isNotEmpty)
                      ? Image.network(
                          doctor.profilePhoto!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Icon(
                            Icons.person,
                            color: doctor.avatarIconColor,
                            size: 32,
                          ),
                        )
                      : Icon(
                          Icons.person,
                          color: doctor.avatarIconColor,
                          size: 32,
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        doctor.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1A1A2E),
                        ),
                      ),
                      Text(
                        doctor.specialty,
                        style: const TextStyle(
                          fontSize: 13,
                          color: _brand,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 12,
                            color: Color(0xFF9CA3AF),
                          ),
                          const SizedBox(width: 2),
                          Expanded(
                            child: Text(
                              doctor.hospital,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF9CA3AF),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (doctor.email != null && doctor.email!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.email_outlined,
                                size: 12,
                                color: Color(0xFF9CA3AF),
                              ),
                              const SizedBox(width: 2),
                              Expanded(
                                child: Text(
                                  doctor.email!,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF9CA3AF),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(color: Color(0xFFF3F4F6), height: 1),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.star, color: Color(0xFFFBBF24), size: 14),
                const SizedBox(width: 4),
                Text(
                  '${doctor.rating} (${doctor.reviews} reviews)',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                ),
                const SizedBox(width: 12),
                const Icon(
                  Icons.access_time_outlined,
                  size: 13,
                  color: Color(0xFF9CA3AF),
                ),
                const SizedBox(width: 4),
                Text(
                  doctor.experience,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.refresh, size: 13, color: Color(0xFF9CA3AF)),
                const SizedBox(width: 4),
                Text(
                  doctor.languages,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Spacer(),
                SizedBox(
                  height: 36,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => DoctorAppointmentRequestScreen(doctor: doctor),
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _brand,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(
                            Icons.calendar_month_outlined,
                            size: 14,
                            color: Colors.white,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Request Appointment',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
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
}

class _DoctorsErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _DoctorsErrorState({
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, size: 44, color: Color(0xFFD1D5DB)),
            const SizedBox(height: 12),
            const Text(
              'Failed to load doctors',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: Color(0xFF1A1A2E)),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: Color(0xFF9CA3AF)),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(backgroundColor: _brand),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Request Appointment Bottom Sheet ────────────────────────────────────────

class _RequestAppointmentSheet extends StatefulWidget {
  final Doctor doctor;
  const _RequestAppointmentSheet({required this.doctor});

  @override
  State<_RequestAppointmentSheet> createState() =>
      _RequestAppointmentSheetState();
}

class _RequestAppointmentSheetState extends State<_RequestAppointmentSheet> {
  final _formKey = GlobalKey<FormState>();
  final _issueController = TextEditingController();
  final _descriptionController = TextEditingController();
  String _appointmentType = 'Online';
  bool _isSubmitting = false;

  @override
  void dispose() {
    _issueController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if ((widget.doctor.doctorUserId ?? '').isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Doctor ID is missing. Please refresh doctors and try again.'),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
      return;
    }
    setState(() => _isSubmitting = true);

    try {
      debugPrint(
        'Submitting appointment request for doctor_id: ${widget.doctor.doctorUserId}',
      );
      final token = await AuthService.instance.ensureAccessToken();
      final appointmentType = _appointmentType.toLowerCase().replaceAll('-', '_');
      await ApiClient.instance.post('/api/v1/doctor-requests', {
        'doctor_id': widget.doctor.doctorUserId,
        'patient_issue': _issueController.text.trim(),
        'patient_description': _descriptionController.text.trim(),
        'description': _descriptionController.text.trim(),
        'appointment_type': appointmentType,
        'appointment_mode': appointmentType,
      }, token: token);

      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white, size: 18),
                SizedBox(width: 10),
                Text('Appointment request sent successfully!'),
              ],
            ),
            backgroundColor: const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    e
                        .toString()
                        .replaceFirst('ApiException(', '')
                        .replaceFirst(RegExp(r'\d+\): '), ''),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + bottomInset),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle bar
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5E7EB),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
            // Header
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: widget.doctor.avatarColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child:
                      (widget.doctor.profilePhoto != null &&
                          widget.doctor.profilePhoto!.isNotEmpty)
                      ? Image.network(
                          widget.doctor.profilePhoto!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Icon(
                            Icons.person,
                            color: widget.doctor.avatarIconColor,
                            size: 24,
                          ),
                        )
                      : Icon(
                          Icons.person,
                          color: widget.doctor.avatarIconColor,
                          size: 24,
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.doctor.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1A1A2E),
                        ),
                      ),
                      Text(
                        widget.doctor.specialty,
                        style: const TextStyle(
                          fontSize: 13,
                          color: _brand,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, color: Color(0xFF9CA3AF)),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Divider(color: Color(0xFFF3F4F6), height: 1),
            const SizedBox(height: 20),
            const Text(
              'Request Appointment',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A1A2E),
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Describe your concern and we\'ll connect you with the doctor.',
              style: TextStyle(fontSize: 13, color: Color(0xFF9CA3AF)),
            ),
            const SizedBox(height: 20),
            // Issue field
            const Text(
              'Issue / Chief Complaint',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF374151),
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _issueController,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: 'e.g. Fever and body ache',
                hintStyle: const TextStyle(
                  color: Color(0xFFD1D5DB),
                  fontSize: 14,
                ),
                filled: true,
                fillColor: const Color(0xFFF9FAFB),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _brand, width: 1.5),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFEF4444)),
                ),
                focusedErrorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFFEF4444),
                    width: 1.5,
                  ),
                ),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Please enter your issue';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            // Appointment type field
            const Text(
              'Appointment Type',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF374151),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _appointmentType,
                  isExpanded: true,
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF6B7280)),
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF1A1A2E),
                    fontFamily: 'Inter',
                  ),
                  onChanged: (v) => setState(() => _appointmentType = v!),
                  items: const [
                    DropdownMenuItem(
                      value: 'Online',
                      child: Row(
                        children: [
                          Icon(Icons.videocam_outlined, size: 16, color: Color(0xFF2D1B8E)),
                          SizedBox(width: 8),
                          Text('Online'),
                        ],
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'In-Person',
                      child: Row(
                        children: [
                          Icon(Icons.location_on_outlined, size: 16, color: Color(0xFF2D1B8E)),
                          SizedBox(width: 8),
                          Text('In-Person'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Description field
            const Text(
              'Description',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF374151),
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _descriptionController,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText:
                    'Describe your symptoms in detail, how long you\'ve had them, etc.',
                hintStyle: const TextStyle(
                  color: Color(0xFFD1D5DB),
                  fontSize: 14,
                ),
                filled: true,
                fillColor: const Color(0xFFF9FAFB),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: _brand, width: 1.5),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFEF4444)),
                ),
                focusedErrorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                    color: Color(0xFFEF4444),
                    width: 1.5,
                  ),
                ),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return 'Please provide a description';
                }
                return null;
              },
            ),
            const SizedBox(height: 24),
            // Submit button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _brand,
                  disabledBackgroundColor: _brand.withOpacity(0.6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.send_outlined,
                            color: Colors.white,
                            size: 18,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Send Request',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Tag Chip ─────────────────────────────────────────────────────────────────

class _TagChip extends StatelessWidget {
  final DoctorTag tag;
  const _TagChip({required this.tag});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: tag.isPrimary ? const Color(0xFFEDE9FF) : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: tag.isPrimary
              ? const Color(0xFFC4B5FD)
              : const Color(0xFFE5E7EB),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            tag.icon,
            size: 13,
            color: tag.isPrimary ? _brand : const Color(0xFF6B7280),
          ),
          const SizedBox(width: 4),
          Text(
            tag.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: tag.isPrimary ? _brand : const Color(0xFF6B7280),
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTap;

  const _BottomNav({required this.selectedIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppBottomNav(
      selectedIndex: selectedIndex,
      activeColor: _brand,
      onTap: onTap,
    );
  }
}

class _ProfileIconButton extends StatelessWidget {
  final VoidCallback onTap;

  const _ProfileIconButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final name = AuthService.instance.userName;
    final initials = name.trim().isEmpty
        ? 'U'
        : name
            .trim()
            .split(RegExp(r'\s+'))
            .where((part) => part.isNotEmpty)
            .take(2)
            .map((part) => part[0])
            .join()
            .toUpperCase();

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: CircleAvatar(
        radius: 20,
        backgroundColor: const Color(0xFFEDE9FF),
        child: Text(
          initials,
          style: const TextStyle(
            color: _brand,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}

class Doctor {
  final String name, specialty, hospital, experience, languages, nextSlot;
  final double rating;
  final int reviews;
  final bool available;
  final Color avatarColor, avatarIconColor;
  final List<DoctorTag> tags;
  final String? email;
  final String? mobile;
  final String? profilePhoto;
  final String? doctorUserId;

  // ── Professional Info ──────────────────────────────────────────────────────
  final String? fName;
  final String? lName;
  final String? title;
  final String? gender;
  final String? dob;
  final String? nationality;
  final String? bio;
  final String? detailedProfile;
  final String? clinicalInterests;
  final String? status;

  // Registration & Verification
  final String? medicalRegistrationNo;
  final String? issuingCouncil;
  final String? nmcRegistrationNo;
  final String? registrationValidTill;
  final String? verificationStatus;

  // Specialty & Expertise
  final String? primaryQualification;
  final String? superSpecialty;
  final List<String> specialties;
  final List<String> expertiseTags;
  final String? proceduresPerformed;
  final String? surgeryTypes;

  // ── Contact ────────────────────────────────────────────────────────────────
  final String? whatsapp;
  final String? preferredContact;
  final String? zoomId;
  final String? secretaryName;
  final String? secretaryMobile;
  final String? secretaryWhatsapp;
  final String? secretaryEmail;

  // ── Clinic & Affiliations ─────────────────────────────────────────────────
  final String? clinicName;
  final String? clinicAddress;
  final String? clinicCountry;
  final String? clinicCity;
  final String? clinicState;
  final String? clinicPinCode;
  final String? clinicLandmark;
  final String? clinicConsultationHours;
  final String? clinicBreakHours;
  final String? clinicGoogleMapsLink;
  final List<Map<String, dynamic>> affiliations;

  // ── Services & Fees ───────────────────────────────────────────────────────
  final bool inPersonConsultation;
  final double? inPersonFee;
  final bool onlineConsultation;
  final double? onlineFee;
  final bool phoneFollowUp;
  final double? phoneFollowUpFee;
  final bool homeVisit;
  final double? homeVisitFee;
  final bool emergencyConsultation;
  final bool secondOpinion;
  final bool internationalConsultation;
  final String? durationNewPatient;
  final String? durationFollowUp;
  final String? appointmentBufferTime;
  final List<String> homeHealthcareServices;
  final String? serviceRadius;
  final String? homeVisitCharges;
  final List<String> digitalHealthWillingness;

  // ── Metrics & Operations ─────────────────────────────────────────────────
  final String? patientSatisfactionScore;
  final String? responseTime;
  final String? appointmentAcceptanceRate;
  final String? homeVisitAcceptanceRate;
  final String? emergencyResponseRating;
  final String? conciergeTeamFeedback;
  final String? hundredPlusStatus;
  final String? doctorCategory;
  final String? preferredCommunication;
  final String? emrSystemUsed;
  final bool apiIntegrationAvailable;
  final bool fastTrackAvailability;
  final bool emergencyAvailability;

  const Doctor({
    required this.name,
    required this.specialty,
    required this.hospital,
    required this.rating,
    required this.reviews,
    required this.experience,
    required this.languages,
    required this.available,
    required this.nextSlot,
    required this.avatarColor,
    required this.avatarIconColor,
    required this.tags,
    this.email,
    this.mobile,
    this.profilePhoto,
    this.doctorUserId,
    this.fName,
    this.lName,
    this.title,
    this.gender,
    this.dob,
    this.nationality,
    this.bio,
    this.detailedProfile,
    this.clinicalInterests,
    this.status,
    this.medicalRegistrationNo,
    this.issuingCouncil,
    this.nmcRegistrationNo,
    this.registrationValidTill,
    this.verificationStatus,
    this.primaryQualification,
    this.superSpecialty,
    this.specialties = const [],
    this.expertiseTags = const [],
    this.proceduresPerformed,
    this.surgeryTypes,
    this.whatsapp,
    this.preferredContact,
    this.zoomId,
    this.secretaryName,
    this.secretaryMobile,
    this.secretaryWhatsapp,
    this.secretaryEmail,
    this.clinicName,
    this.clinicAddress,
    this.clinicCountry,
    this.clinicCity,
    this.clinicState,
    this.clinicPinCode,
    this.clinicLandmark,
    this.clinicConsultationHours,
    this.clinicBreakHours,
    this.clinicGoogleMapsLink,
    this.affiliations = const [],
    this.inPersonConsultation = false,
    this.inPersonFee,
    this.onlineConsultation = false,
    this.onlineFee,
    this.phoneFollowUp = false,
    this.phoneFollowUpFee,
    this.homeVisit = false,
    this.homeVisitFee,
    this.emergencyConsultation = false,
    this.secondOpinion = false,
    this.internationalConsultation = false,
    this.durationNewPatient,
    this.durationFollowUp,
    this.appointmentBufferTime,
    this.homeHealthcareServices = const [],
    this.serviceRadius,
    this.homeVisitCharges,
    this.digitalHealthWillingness = const [],
    this.patientSatisfactionScore,
    this.responseTime,
    this.appointmentAcceptanceRate,
    this.homeVisitAcceptanceRate,
    this.emergencyResponseRating,
    this.conciergeTeamFeedback,
    this.hundredPlusStatus,
    this.doctorCategory,
    this.preferredCommunication,
    this.emrSystemUsed,
    this.apiIntegrationAvailable = false,
    this.fastTrackAvailability = false,
    this.emergencyAvailability = false,
  });

  factory Doctor.fromJson(Map<String, dynamic> json) {
    final user = json['user'] is Map ? Map<String, dynamic>.from(json['user'] as Map) : const <String, dynamic>{};
    final profile = json['profile'] is Map ? Map<String, dynamic>.from(json['profile'] as Map) : const <String, dynamic>{};

    final titleVal = _firstNonEmpty([json['title'], user['title'], 'Dr.']);
    final fNameVal = _firstNonEmpty([json['f_name'], user['f_name'], profile['f_name']]);
    final lNameVal = _firstNonEmpty([json['l_name'], user['l_name'], profile['l_name']]);
    final fullName = _firstNonEmpty([
      json['full_name'], json['name'],
      user['full_name'], user['name'],
      '$fNameVal $lNameVal'.trim(),
      'Unknown',
    ]);
    final name = fullName.startsWith('Dr.') ? fullName : '$titleVal $fullName'.trim();

    final specialty = _firstNonEmpty([
      json['primary_specialty'], json['specialty'], json['specialization'],
      profile['primary_specialty'], 'General Physician',
    ]);
    final hospital = _firstNonEmpty([
      json['clinic_name'], json['hospital'], json['clinic'], json['organization'],
      profile['hospital'], 'Clinic details unavailable',
    ]);
    final experience = _firstNonEmpty([
      json['experience'],
      json['years_of_experience'] == null ? null : '${json['years_of_experience']}+ yrs exp',
      'Experience unavailable',
    ]);
    final languages = _formatList(_firstNonEmpty([json['languages'], json['known_languages'], profile['languages']]));
    final rating = double.tryParse(_string(json['rating'])) ?? 4.8;
    final reviews = int.tryParse(_string(json['reviews_count'] ?? json['reviews'])) ?? 0;
    final statusVal = _firstNonEmpty([json['status'], user['status']]);
    final available = statusVal.isEmpty || statusVal.toLowerCase() == 'active' || statusVal.toLowerCase() == 'available';
    final id = _firstNonEmpty([json['id'], json['doctor_id'], json['user_id'], user['id'], profile['id']]);

    List<String> strList(dynamic v) {
      if (v is List) return v.where((e) => e != null).map((e) => e.toString()).toList();
      if (v is String && v.trim().isNotEmpty) {
        try {
          final parsed = jsonDecode(v);
          if (parsed is List) return parsed.map((e) => e.toString()).toList();
        } catch (_) {}
        return [v];
      }
      return [];
    }

    List<Map<String, dynamic>> affiliationsList(dynamic v) {
      if (v is List) return v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      return [];
    }

    double? fee(dynamic v) {
      if (v == null) return null;
      final n = double.tryParse(v.toString());
      return (n != null && n > 0) ? n : null;
    }

    String? nullable(dynamic v) {
      final s = _string(v);
      return s.isEmpty ? null : s;
    }

    return Doctor(
      name: name,
      specialty: specialty,
      hospital: hospital,
      rating: rating,
      reviews: reviews,
      experience: experience,
      languages: languages.isEmpty ? 'Languages unavailable' : languages,
      available: available,
      nextSlot: _firstNonEmpty([json['next_slot'], json['next_available_slot'], 'Next slot on request']),
      avatarColor: const Color(0xFFEDE9FF),
      avatarIconColor: const Color(0xFF9B8EC4),
      tags: const [
        DoctorTag(label: 'Video', icon: Icons.videocam_outlined, isPrimary: false),
        DoctorTag(label: 'In-Person', icon: Icons.check_circle_outline, isPrimary: true),
      ],
      email: nullable(_firstNonEmpty([json['email'], user['email']])),
      mobile: nullable(_firstNonEmpty([json['mobile'], json['phone'], user['mobile'], user['phone']])),
      profilePhoto: _absoluteUrl(_firstNonEmpty([json['profile_photo'], user['profile_photo'], profile['profile_photo']])),
      doctorUserId: id,
      fName: nullable(fNameVal),
      lName: nullable(lNameVal),
      title: nullable(titleVal == 'Dr.' && fNameVal.isEmpty ? null : titleVal),
      gender: nullable(json['gender'] ?? user['gender']),
      dob: nullable(json['dob'] ?? user['dob']),
      nationality: nullable(json['nationality'] ?? user['nationality']),
      bio: nullable(json['bio'] ?? profile['bio']),
      detailedProfile: nullable(json['detailed_profile'] ?? profile['detailed_profile']),
      clinicalInterests: nullable(json['clinical_interests'] ?? profile['clinical_interests']),
      status: nullable(statusVal),
      medicalRegistrationNo: nullable(json['medical_registration_no'] ?? profile['medical_registration_no']),
      issuingCouncil: nullable(json['issuing_council'] ?? profile['issuing_council']),
      nmcRegistrationNo: nullable(json['nmc_registration_no'] ?? profile['nmc_registration_no']),
      registrationValidTill: nullable(json['registration_valid_till'] ?? profile['registration_valid_till']),
      verificationStatus: nullable(json['verification_status'] ?? profile['verification_status']),
      primaryQualification: nullable(json['primary_qualification'] ?? profile['primary_qualification']),
      superSpecialty: nullable(json['super_specialty'] ?? profile['super_specialty']),
      specialties: strList(json['specialties'] ?? profile['specialties']),
      expertiseTags: strList(json['expertise_tags'] ?? profile['expertise_tags']),
      proceduresPerformed: nullable(json['procedures_performed'] ?? profile['procedures_performed']),
      surgeryTypes: nullable(json['surgery_types'] ?? profile['surgery_types']),
      whatsapp: nullable(json['whatsapp'] ?? user['whatsapp']),
      preferredContact: nullable(json['preferred_contact'] ?? profile['preferred_contact']),
      zoomId: nullable(json['zoom_id'] ?? profile['zoom_id']),
      secretaryName: nullable(json['secretary_name'] ?? profile['secretary_name']),
      secretaryMobile: nullable(json['secretary_mobile'] ?? profile['secretary_mobile']),
      secretaryWhatsapp: nullable(json['secretary_whatsapp'] ?? profile['secretary_whatsapp']),
      secretaryEmail: nullable(json['secretary_email'] ?? profile['secretary_email']),
      clinicName: nullable(json['clinic_name'] ?? profile['clinic_name']),
      clinicAddress: nullable(json['clinic_address'] ?? profile['clinic_address']),
      clinicCountry: nullable(json['clinic_country'] ?? profile['clinic_country']),
      clinicCity: nullable(json['clinic_city'] ?? profile['clinic_city']),
      clinicState: nullable(json['clinic_state'] ?? profile['clinic_state']),
      clinicPinCode: nullable(json['clinic_pin_code'] ?? profile['clinic_pin_code']),
      clinicLandmark: nullable(json['clinic_landmark'] ?? profile['clinic_landmark']),
      clinicConsultationHours: nullable(json['clinic_consultation_hours'] ?? profile['clinic_consultation_hours']),
      clinicBreakHours: nullable(json['clinic_break_hours'] ?? profile['clinic_break_hours']),
      clinicGoogleMapsLink: nullable(json['clinic_google_maps_link'] ?? profile['clinic_google_maps_link']),
      affiliations: affiliationsList(json['affiliations'] ?? profile['affiliations']),
      inPersonConsultation: json['in_person_consultation'] == true,
      inPersonFee: fee(json['in_person_fee']),
      onlineConsultation: json['online_consultation'] == true,
      onlineFee: fee(json['online_fee']),
      phoneFollowUp: json['phone_follow_up'] == true,
      phoneFollowUpFee: fee(json['phone_follow_up_fee']),
      homeVisit: json['home_visit'] == true,
      homeVisitFee: fee(json['home_visit_fee']),
      emergencyConsultation: json['emergency_consultation'] == true,
      secondOpinion: json['second_opinion'] == true,
      internationalConsultation: json['international_consultation'] == true,
      durationNewPatient: nullable(json['duration_new_patient']),
      durationFollowUp: nullable(json['duration_follow_up']),
      appointmentBufferTime: nullable(json['appointment_buffer_time']),
      homeHealthcareServices: strList(json['home_healthcare_services']),
      serviceRadius: nullable(json['service_radius']),
      homeVisitCharges: nullable(json['home_visit_charges']),
      digitalHealthWillingness: strList(json['digital_health_willingness']),
      patientSatisfactionScore: nullable(json['patient_satisfaction_score']),
      responseTime: nullable(json['response_time']),
      appointmentAcceptanceRate: nullable(json['appointment_acceptance_rate']),
      homeVisitAcceptanceRate: nullable(json['home_visit_acceptance_rate']),
      emergencyResponseRating: nullable(json['emergency_response_rating']),
      conciergeTeamFeedback: nullable(json['concierge_team_feedback']),
      hundredPlusStatus: nullable(json['hundred_plus_status']),
      doctorCategory: nullable(json['doctor_category']),
      preferredCommunication: nullable(json['preferred_communication']),
      emrSystemUsed: nullable(json['emr_system_used']),
      apiIntegrationAvailable: json['api_integration_available'] == true,
      fastTrackAvailability: json['fast_track_availability'] == true,
      emergencyAvailability: json['emergency_availability'] == true,
    );
  }
}

class DoctorTag {
  final String label;
  final IconData icon;
  final bool isPrimary;
  const DoctorTag({
    required this.label,
    required this.icon,
    required this.isPrimary,
  });
}

String _string(Object? value) => value?.toString().trim() ?? '';

String _firstNonEmpty(List<Object?> values) {
  for (final value in values) {
    final text = _string(value);
    if (text.isNotEmpty) return text;
  }
  return '';
}

String _formatList(String value) {
  if (value.trim().isEmpty) return '';
  try {
    final parsed = jsonDecode(value);
    if (parsed is List) {
      return parsed.map((e) => e.toString()).where((e) => e.trim().isNotEmpty).join(', ');
    }
  } catch (_) {}
  return value;
}

String? _absoluteUrl(String value) {
  if (value.isEmpty) return null;
  if (value.startsWith('http')) return value;
  return '${AppConfig.baseUrl}$value';
}

// ─── Appointment Request Model ────────────────────────────────────────────────

class _AppointmentRequest {
  final String id;
  final String doctorName;
  final String patientIssue;
  final String patientDescription;
  final String status;
  final String createdAt;

  const _AppointmentRequest({
    required this.id,
    required this.doctorName,
    required this.patientIssue,
    required this.patientDescription,
    required this.status,
    required this.createdAt,
  });

  factory _AppointmentRequest.fromJson(Map<String, dynamic> j) {
    final doctor = j['doctor'] is Map ? Map<String, dynamic>.from(j['doctor'] as Map) : const <String, dynamic>{};
    final doctorUser = doctor['user'] is Map ? Map<String, dynamic>.from(doctor['user'] as Map) : const <String, dynamic>{};
    final doctorName = _firstNonEmpty([
      j['doctor_name'],
      doctor['full_name'],
      doctor['name'],
      doctorUser['full_name'],
      doctorUser['name'],
      '${_string(doctor['f_name'])} ${_string(doctor['l_name'])}'.trim(),
      '${_string(doctorUser['f_name'])} ${_string(doctorUser['l_name'])}'.trim(),
      'Unknown Doctor',
    ]);
    return _AppointmentRequest(
      id: _firstNonEmpty([j['id'], j['request_id'], j['doctor_request_id']]),
      doctorName: doctorName.startsWith('Dr.') ? doctorName : 'Dr. $doctorName',
      patientIssue: _firstNonEmpty([j['patient_issue'], j['issue'], j['chief_complaint']]),
      patientDescription: _firstNonEmpty([j['patient_description'], j['description'], j['notes']]),
      status: _firstNonEmpty([j['status'], 'sent']),
      createdAt: _firstNonEmpty([j['created_at'], j['requested_at'], j['updated_at']]),
    );
  }
}

// ─── Schedule Screen ──────────────────────────────────────────────────────────

class _ScheduleScreen extends StatefulWidget {
  final VoidCallback onProfileTap;

  const _ScheduleScreen({required this.onProfileTap});

  @override
  State<_ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<_ScheduleScreen> {
  List<_AppointmentRequest> _requests = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchRequests();
  }

  Future<void> _fetchRequests() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final token = await AuthService.instance.ensureAccessToken();
      final data = await ApiClient.instance.get(
        '/api/v1/doctor-requests/mine',
        token: token,
      );
      final list = _extractAppointmentList(data);
      if (!mounted) return;
      setState(() {
        _requests = list.whereType<Map>().map((e) => _AppointmentRequest.fromJson(Map<String, dynamic>.from(e))).toList();
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = e.toString().replaceFirst(RegExp(r'ApiException\(\d+\): '), '');
      });
    }
  }

  List<dynamic> _extractAppointmentList(Map<String, dynamic> data) {
    final raw = data['data'];
    if (raw is List) return raw;
    if (raw is Map) {
      for (final key in ['requests', 'appointments', 'items', 'results', 'data']) {
        final value = raw[key];
        if (value is List) return value;
      }
    }
    for (final key in ['requests', 'appointments', 'items', 'results']) {
      final value = data[key];
      if (value is List) return value;
    }
    return const [];
  }

  String _formatDate(String iso) {
    try {
      final dt = DateTime.parse(iso).toLocal();
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
      final min = dt.minute.toString().padLeft(2, '0');
      final ampm = dt.hour >= 12 ? 'PM' : 'AM';
      return '${months[dt.month - 1]} ${dt.day}, ${dt.year}  $hour:$min $ampm';
    } catch (_) {
      return iso;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'My Appointments',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A1A2E),
                        height: 1.2,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Track your sent appointment requests.',
                      style: TextStyle(fontSize: 13, color: Color(0xFF9CA3AF)),
                    ),
                  ],
                ),
              ),
              // Refresh button
              _ProfileIconButton(onTap: widget.onProfileTap),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: _fetchRequests,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: const Icon(
                    Icons.refresh_rounded,
                    color: _brand,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ),
        // Status chip row
        Padding(
          padding: const EdgeInsets.only(left: 20, bottom: 16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: _brand,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Sent Requests',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ),
        // Content
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: _brand))
              : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.wifi_off_rounded,
                          size: 48,
                          color: Color(0xFFD1D5DB),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Failed to load requests',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            color: Color(0xFF1A1A2E),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF9CA3AF),
                          ),
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          onPressed: _fetchRequests,
                          icon: const Icon(Icons.refresh, size: 16),
                          label: const Text('Retry'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _brand,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : _requests.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEDE9FF),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: const Icon(
                          Icons.calendar_today_outlined,
                          color: _brand,
                          size: 36,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'No requests yet',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 17,
                          color: Color(0xFF1A1A2E),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Your sent appointment requests\nwill appear here.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF9CA3AF),
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  color: _brand,
                  onRefresh: _fetchRequests,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    itemCount: _requests.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => _RequestCard(
                      request: _requests[i],
                      formatDate: _formatDate,
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

// ─── Request Card ─────────────────────────────────────────────────────────────

class _RequestCard extends StatelessWidget {
  final _AppointmentRequest request;
  final String Function(String) formatDate;

  const _RequestCard({required this.request, required this.formatDate});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AppointmentDetailScreen(
              requestId: request.id,
              doctorName: request.doctorName,
            ),
          ),
        );
      },
      child: Container(
      padding: const EdgeInsets.all(16),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: doctor avatar + name + status badge
          Row(
            children: [
              // Avatar placeholder
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE9FF),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.person,
                  color: Color(0xFF9B8EC4),
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.doctorName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A1A2E),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time_rounded,
                          size: 12,
                          color: Color(0xFF9CA3AF),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          formatDate(request.createdAt),
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF9CA3AF),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              // Status badge (color-coded per status)
              _AppointmentStatusBadge(status: request.status),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(color: Color(0xFFF3F4F6), height: 1),
          const SizedBox(height: 12),
          // Issue
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE9FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.medical_information_outlined,
                  size: 14,
                  color: _brand,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Issue',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF9CA3AF),
                        letterSpacing: 0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      request.patientIssue,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1A2E),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (request.patientDescription.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.notes_rounded,
                    size: 14,
                    color: Color(0xFF10B981),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Description',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF9CA3AF),
                          letterSpacing: 0.4,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        request.patientDescription,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF374151),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    ),
    );
  }
}

// ─── Appointment Status Badge ──────────────────────────────────────────────────

class _AppointmentStatusBadge extends StatelessWidget {
  final String status;
  const _AppointmentStatusBadge({required this.status});

  static String _cap(String s) => s.trim().isEmpty
      ? ''
      : s.trim()[0].toUpperCase() +
          s.trim().substring(1).replaceAll('_', ' ');

  (Color, Color, Color, IconData, String) get _style {
    switch (status.trim().toLowerCase()) {
      case 'sent':
      case 'pending':
      case 'requested':
        return (
          const Color(0xFFFFFBEB),
          const Color(0xFFFDE68A),
          const Color(0xFFD97706),
          Icons.send_rounded,
          status.trim().isEmpty ? 'Sent' : _cap(status),
        );
      case 'confirmed':
      case 'approved':
      case 'accepted':
        return (
          const Color(0xFFEFF6FF),
          const Color(0xFFBFDBFE),
          const Color(0xFF1D6FDB),
          Icons.check_circle_outline_rounded,
          _cap(status),
        );
      case 'scheduled':
        return (
          const Color(0xFFEDE9FF),
          const Color(0xFFC4B5FD),
          const Color(0xFF5B21B6),
          Icons.event_available_rounded,
          'Scheduled',
        );
      case 'in_progress':
      case 'inprogress':
      case 'ongoing':
        return (
          const Color(0xFFECFDF5),
          const Color(0xFF6EE7B7),
          const Color(0xFF059669),
          Icons.timelapse_rounded,
          'In Progress',
        );
      case 'completed':
      case 'done':
      case 'visited':
        return (
          const Color(0xFFE6FAF0),
          const Color(0xFF6EE7B7),
          const Color(0xFF0A7E53),
          Icons.task_alt_rounded,
          _cap(status),
        );
      case 'cancelled':
      case 'canceled':
      case 'rejected':
      case 'declined':
        return (
          const Color(0xFFFFEDED),
          const Color(0xFFFCA5A5),
          const Color(0xFFD93025),
          Icons.cancel_outlined,
          _cap(status),
        );
      case 'no_show':
      case 'noshow':
      case 'absent':
        return (
          const Color(0xFFF3F4F6),
          const Color(0xFFD1D5DB),
          const Color(0xFF6B7280),
          Icons.person_off_outlined,
          'No Show',
        );
      default:
        return (
          const Color(0xFFF3F4F6),
          const Color(0xFFD1D5DB),
          const Color(0xFF6B7280),
          Icons.help_outline_rounded,
          status.trim().isEmpty ? 'Sent' : _cap(status),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final (bg, border, fg, icon, label) = _style;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
