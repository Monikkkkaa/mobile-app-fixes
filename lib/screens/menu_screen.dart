import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../core/network/api_client.dart';
import '../core/services/auth_service.dart';
import '../core/services/care_plan_service.dart';
import '../core/services/health_services_api.dart';
import '../core/services/wearables_service.dart';
import 'app_bottom_nav.dart';
import 'ai_health_analysis_screen.dart';
import 'apps_screen.dart';
import 'care_plan_screen.dart';
import 'dashboard_screen.dart';
import 'doctors_screen.dart';
import 'family_members_screen.dart';
import 'medical_records_vault_screen.dart';
import 'medications_screen.dart';
import 'notification_screen.dart';
import 'profile_screen.dart';
import 'sage_screen.dart';
import 'wearables_screen.dart';

const _brand = Color(0xFF5B2EC6);
const _ink = Color(0xFF11111A);
const _muted = Color(0xFF8B8798);
const _bg = Color(0xFFF8F7FB);
const _line = Color(0xFFE9E6F1);

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  Map<String, dynamic> _profile = {};
  List<Map<String, dynamic>> _latestVitals = const [];
  List<Map<String, dynamic>> _carePlans = const [];
  List<Map<String, dynamic>> _careActions = const [];
  List<ServiceRequestItem> _serviceRequests = const [];
  List<Map<String, dynamic>> _appointmentRequests = const [];
  List<ServicePatientOption> _members = const [];
  bool _uploadingTestReport = false;

  @override
  void initState() {
    super.initState();
    _loadMenuData();
  }

  Future<void> _loadMenuData() async {
    final results = await Future.wait<Object?>([
      _safeLoad(() => AuthService.instance.getProfile()),
      _safeLoad(() => WearablesService.instance.latestReadings()),
      _safeLoad(() => CarePlanService.instance.getCarePlans()),
      _safeLoad(() => CarePlanService.instance.getTodayActions()),
      _safeLoad(() => HealthServicesApi.instance.listMyRequests()),
      _safeLoad(_loadAppointmentRequests),
      _safeLoad(() => HealthServicesApi.instance.listRequestPatients()),
    ]);

    if (!mounted) return;
    setState(() {
      _profile = results[0] is Map
          ? Map<String, dynamic>.from(results[0] as Map)
          : <String, dynamic>{};
      _latestVitals = _mapList(results[1]);
      _carePlans = _mapList(results[2]);
      _careActions = _mapList(results[3]);
      _serviceRequests = results[4] is List<ServiceRequestItem>
          ? results[4] as List<ServiceRequestItem>
          : const [];
      _appointmentRequests = _mapList(results[5]);
      _members = results[6] is List<ServicePatientOption>
          ? results[6] as List<ServicePatientOption>
          : const [];
    });
  }

  Future<Object?> _safeLoad(Future<Object?> Function() load) async {
    try {
      return await load();
    } catch (_) {
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> _loadAppointmentRequests() async {
    final token = await AuthService.instance.ensureAccessToken();
    final data = await ApiClient.instance.get(
      '/api/v1/doctor-requests/mine',
      token: token,
    );
    return _extractList(data);
  }

  List<Map<String, dynamic>> _mapList(Object? value) {
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  List<Map<String, dynamic>> _extractList(Map<String, dynamic> data) {
    final raw = data['data'];
    if (raw is List) return _mapList(raw);
    if (raw is Map) {
      for (final key in ['requests', 'appointments', 'items', 'results', 'data']) {
        final value = raw[key];
        if (value is List) return _mapList(value);
      }
    }
    for (final key in ['requests', 'appointments', 'items', 'results']) {
      final value = data[key];
      if (value is List) return _mapList(value);
    }
    return const [];
  }

  void _open(BuildContext context, Widget screen, {bool replace = false}) {
    final route = MaterialPageRoute(builder: (_) => screen);
    if (replace) {
      Navigator.pushReplacement(context, route);
    } else {
      Navigator.push(context, route);
    }
  }

  void _showPlaceholder(BuildContext context, String title, IconData icon) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _MenuPlaceholderScreen(title: title, icon: icon),
      ),
    );
  }

  Future<void> _uploadTestReport() async {
    if (_uploadingTestReport) return;

    final file = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'webp'],
      allowMultiple: false,
      withData: true,
    );
    if (!mounted || file == null || file.files.isEmpty) return;

    final selected = file.files.single;
    final bytes = selected.bytes;
    final path = selected.path;
    final ext = selected.name.contains('.') ? selected.name.split('.').last.toLowerCase() : '';

    if (!const {'pdf', 'png', 'jpg', 'jpeg', 'webp'}.contains(ext)) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.orange),
              SizedBox(width: 8),
              Text('Invalid File Format'),
            ],
          ),
          content: const Text(
            'Only PDF, PNG, JPG, JPEG, and WebP files are allowed.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    if ((bytes == null || bytes.isEmpty) && (path == null || path.isEmpty)) {
      _showSnack('This file cannot be uploaded from this device.');
      return;
    }

    final reportName = await _askReportName(selected.name);
    if (!mounted || reportName == null) return;

    setState(() => _uploadingTestReport = true);
    _showSnack('Uploading test report...');
    try {
      final token = await AuthService.instance.ensureAccessToken();
      await ApiClient.instance.uploadFile(
        filePath: path,
        fileBytes: bytes,
        fileName: selected.name,
        type: 'aadhaar',
        token: token,
        metadata: {
          if (reportName.trim().isNotEmpty) 'name': reportName.trim(),
        },
      );
      if (!mounted) return;
      _showSnack('Test report uploaded successfully');
    } on ApiException catch (e) {
      if (!mounted) return;
      _showSnack(e.message);
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString());
    } finally {
      if (mounted) {
        setState(() => _uploadingTestReport = false);
      }
    }
  }

  Future<String?> _askReportName(String fileName) {
    return showDialog<String>(
      context: context,
      builder: (context) => _ReportNameDialog(
        initialName: _defaultReportName(fileName),
      ),
    );
  }

  String _defaultReportName(String fileName) {
    final dot = fileName.lastIndexOf('.');
    final name = dot > 0 ? fileName.substring(0, dot) : fileName;
    return name.trim().isEmpty ? 'Test Report' : name.trim();
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showTaskCheckIn(BuildContext context, Map<String, dynamic> task) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => ActionCheckInSheet(
        action: task,
        onLogged: () {
          _loadMenuData();
        },
      ),
    );
  }

  void _onNavTap(BuildContext context, int index) {
    if (index == appNavHome) {
      _open(context, const DashboardScreen(), replace: true);
    } else if (index == appNavAppointments) {
      _open(context, const DoctorsScreen(initialTab: 2), replace: true);
    } else if (index == appNavServices) {
      _open(context, const AppsScreen(), replace: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = _firstNonEmpty([
      _profile['name'],
      _profile['full_name'],
      '${_string(_profile['f_name'])} ${_string(_profile['l_name'])}'.trim(),
      AuthService.instance.userName,
    ]);
    final initials = _initials(name);
    final careManager = _careManagerName(_profile);

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
                children: [
                  _MenuHeader(initials: initials),
                  const SizedBox(height: 16),
                  const _AskSageBanner(),
                  const SizedBox(height: 12),
                  _UpcomingCard(
                    appointments: _appointmentRequests,
                    serviceRequests: _serviceRequests,
                  ),
                  const SizedBox(height: 12),
                  _VitalsRow(readings: _latestVitals),
                  const SizedBox(height: 12),
                  _PrioritiesCard(
                    readings: _latestVitals,
                    careActions: _careActions,
                    onPlanTap: () => _open(context, const CarePlanScreen(initialTab: 0)),
                    onActivityTap: () => _open(context, const WearablesScreen()),
                    onCareTasksTap: () => _open(context, const CarePlanScreen(initialTab: 0)),
                    onMedicationTap: () => _open(context, const MedicationsScreen()),
                    onTaskTap: (task) => _showTaskCheckIn(context, task),
                  ),
                  const SizedBox(height: 12),
                  _GoalsCard(
                    carePlans: _carePlans,
                    onViewTap: () => _open(context, const CarePlanScreen(initialTab: 1)),
                  ),
                  const SizedBox(height: 12),
                  _MedicationCard(
                    careActions: _careActions,
                    onAllTap: () => _open(context, const MedicationsScreen()),
                    onMedicationRowTap: (med) => _open(context, const MedicationsScreen()),
                  ),
                  const SizedBox(height: 24),
                  const _SectionLabel('Everything else'),
                  const SizedBox(height: 10),
                  _MenuGrid(
                    items: [
                      _MenuTileData(
                        icon: Icons.auto_awesome,
                        iconColor: const Color(0xFF7C3AED),
                        iconBg: const Color(0xFFF3EEFF),
                        title: 'AI Health Analysis',
                        subtitle: 'Insights powered by AI',
                        onTap: () => _open(context, const AiHealthAnalysisScreen()),
                      ),
                      _MenuTileData(
                        icon: Icons.science_outlined,
                        iconColor: const Color(0xFF188EA2),
                        iconBg: const Color(0xFFE6F5F7),
                        title: 'Lab results',
                        subtitle: _latestReadingSubtitle(
                          _latestVitals,
                          'blood_glucose',
                          fallback: 'HbA1c 8.2% · 01 Jun',
                        ),
                        onTap: () => _showPlaceholder(
                          context,
                          'Lab results',
                          Icons.science_outlined,
                        ),
                      ),
                      _MenuTileData(
                        icon: Icons.description_outlined,
                        iconColor: const Color(0xFF777988),
                        iconBg: const Color(0xFFF0F0F3),
                        title: 'Health records',
                        subtitle: _healthRecordsSubtitle(_profile),
                        onTap: () => _open(context, const MedicalRecordsVaultScreen()),
                      ),
                      _MenuTileData(
                        icon: Icons.upload_file_outlined,
                        iconColor: const Color(0xFF229A6F),
                        iconBg: const Color(0xFFE8F7F1),
                        title: 'Upload test report',
                        subtitle: 'PDF, image, or document',
                        onTap: () => _open(context, const MedicalRecordsVaultScreen()),
                      ),
                      _MenuTileData(
                        icon: Icons.local_hospital_outlined,
                        iconColor: const Color(0xFF3158B7),
                        iconBg: const Color(0xFFEAF0FF),
                        title: 'Book doctor',
                        subtitle: 'Find doctors & request appointments',
                        onTap: () =>
                            _open(context, const DoctorsScreen(initialTab: 1)),
                      ),
                      _MenuTileData(
                        icon: Icons.assignment_outlined,
                        iconColor: const Color(0xFF5B2EC6),
                        iconBg: const Color(0xFFF0EAFB),
                        title: 'Care plan',
                        subtitle: _carePlanSubtitle(
                          _carePlans,
                          _careActions,
                          fallback: 'Plans, tasks & daily check-ins',
                        ),
                        onTap: () => _open(context, const CarePlanScreen()),
                      ),
                      _MenuTileData(
                        icon: Icons.medication_outlined,
                        iconColor: const Color(0xFFE11D48),
                        iconBg: const Color(0xFFFCE8EC),
                        title: 'Medications',
                        subtitle: 'Doses, reminders & adherence',
                        onTap: () => _open(context, const MedicationsScreen()),
                      ),
                      _MenuTileData(
                        icon: Icons.explore_outlined,
                        iconColor: const Color(0xFFA343A8),
                        iconBg: const Color(0xFFF5EAF7),
                        title: 'Book a service',
                        subtitle: 'Home visits, diagnostics, more',
                        onTap: () => _open(context, const AppsScreen()),
                      ),
                      _MenuTileData(
                        icon: Icons.medical_services_outlined,
                        iconColor: const Color(0xFF229A6F),
                        iconBg: const Color(0xFFE8F7F1),
                        title: 'My care team',
                        subtitle: '$careManager · care manager',
                        onTap: () =>
                            _open(context, const DoctorsScreen(initialTab: 1)),
                      ),
                      _MenuTileData(
                        icon: Icons.group_outlined,
                        iconColor: const Color(0xFFC07B18),
                        iconBg: const Color(0xFFF7F0E7),
                        title: 'Family',
                        subtitle: _members.isEmpty
                            ? 'View family members'
                            : _members.length == 1
                                ? '1 member'
                                : '${_members.length} members',
                        onTap: () => _open(context, const FamilyMembersScreen()),
                      ),
                      _MenuTileData(
                        icon: Icons.notifications_none_outlined,
                        iconColor: const Color(0xFFC58017),
                        iconBg: const Color(0xFFFFF3DF),
                        title: 'Notifications',
                        subtitle: 'Reminders & alerts',
                        badge: '4',
                        onTap: () =>
                            _open(context, const NotificationScreen()),
                      ),
                      _MenuTileData(
                        icon: Icons.star_border_rounded,
                        iconColor: _brand,
                        iconBg: const Color(0xFFF0EAFB),
                        title: 'Membership',
                        subtitle: 'Beyond Black',
                        onTap: () => _showPlaceholder(
                          context,
                          'Membership',
                          Icons.star_border_rounded,
                        ),
                      ),
                      _MenuTileData(
                        icon: Icons.settings_outlined,
                        iconColor: const Color(0xFF777988),
                        iconBg: const Color(0xFFF0F0F3),
                        title: 'Settings',
                        subtitle: 'Privacy, language, devices',
                        onTap: () => _open(
                          context,
                          const Scaffold(
                            backgroundColor: Color(0xFFF8F8FB),
                            body: SafeArea(child: ProfileScreen()),
                          ),
                        ),
                      ),
                      _MenuTileData(
                        icon: Icons.chat_bubble_outline_rounded,
                        iconColor: const Color(0xFF777988),
                        iconBg: const Color(0xFFF0F0F3),
                        title: 'Help & support',
                        subtitle: '24/7 concierge',
                        onTap: () => _showPlaceholder(
                          context,
                          'Help & support',
                          Icons.chat_bubble_outline_rounded,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            AppBottomNav(
              selectedIndex: appNavMore,
              activeColor: _brand,
              inactiveColor: const Color(0xFFA4A0B2),
              borderColor: _line,
              onTap: (index) => _onNavTap(context, index),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportNameDialog extends StatefulWidget {
  final String initialName;

  const _ReportNameDialog({required this.initialName});

  @override
  State<_ReportNameDialog> createState() => _ReportNameDialogState();
}

class _ReportNameDialogState extends State<_ReportNameDialog> {
  late String _reportName;

  @override
  void initState() {
    super.initState();
    _reportName = widget.initialName;
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    Navigator.pop(context, _reportName);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Upload test report'),
      content: TextFormField(
        initialValue: widget.initialName,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onChanged: (value) => _reportName = value,
        decoration: const InputDecoration(
          labelText: 'Report name',
          hintText: 'CBC Report',
        ),
        onFieldSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Upload'),
        ),
      ],
    );
  }
}

class _MenuHeader extends StatelessWidget {
  final String initials;

  const _MenuHeader({required this.initials});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Good morning',
                style: TextStyle(
                  color: Color(0xFFA5A1AE),
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 2),
              Text(
                'Menu',
                style: TextStyle(
                  color: _ink,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
            ],
          ),
        ),
        _CircleIconButton(icon: Icons.search, onTap: () {}),
        const SizedBox(width: 10),
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFF4F2FA),
                shape: BoxShape.circle,
                border: Border.all(color: _line),
              ),
              child: Text(
                initials,
                style: const TextStyle(
                  color: _brand,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            Positioned(
              right: 1,
              bottom: 1,
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: _ink,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AskSageBanner extends StatelessWidget {
  const _AskSageBanner();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SageScreen()),
      ),
      child: Container(
        height: 74,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF7C3AED), Color(0xFF5B2EC6)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF5B2EC6).withValues(alpha: 0.30),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(Icons.auto_awesome, color: Colors.white),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ask Sage',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'Your 24/7 health concierge',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Color(0xFFE7DDFE),
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              color: Colors.white,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }
}

class _UpcomingCard extends StatelessWidget {
  final List<Map<String, dynamic>> appointments;
  final List<ServiceRequestItem> serviceRequests;

  const _UpcomingCard({
    required this.appointments,
    required this.serviceRequests,
  });

  @override
  Widget build(BuildContext context) {
    final appointment = appointments.isNotEmpty ? appointments.first : null;
    final service = serviceRequests.isNotEmpty ? serviceRequests.first : null;

    if (appointment == null && service == null) {
      return _Panel(
        padding: const EdgeInsets.fromLTRB(16, 13, 16, 16),
        child: Column(
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Upcoming',
                    style: TextStyle(color: _ink, fontSize: 14, fontWeight: FontWeight.w900),
                  ),
                ),
                TextButton(
                  onPressed: () {},
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    foregroundColor: _brand,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('See all', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text('No upcoming events at the moment.', style: TextStyle(color: _muted, fontSize: 13)),
          ],
        ),
      );
    }

    return _Panel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 13, 16, 10),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Upcoming',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () {},
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    foregroundColor: _brand,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'See all',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: _line),
          if (appointment != null)
            _UpcomingRow(
              icon: Icons.videocam_outlined,
              iconColor: const Color(0xFF4F73C8),
              iconBg: const Color(0xFFEAF0FF),
              label: 'Appointment',
              title: _appointmentTitle(appointment),
              subtitle: _appointmentSubtitle(appointment),
              action: _appointmentAction(appointment),
            ),
          if (appointment != null && service != null)
            const Divider(height: 1, color: _line),
          if (service != null)
            _UpcomingRow(
              icon: Icons.home_outlined,
              iconColor: const Color(0xFF269B70),
              iconBg: const Color(0xFFE9F8F0),
              label: 'Home visit',
              title: service.serviceTitle.isNotEmpty
                  ? service.serviceTitle
                  : 'Home visit',
              subtitle: service.displaySchedule.isNotEmpty
                  ? service.displaySchedule
                  : service.status,
              action: 'Details',
            ),
        ],
      ),
    );
  }
}

class _UpcomingRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String label;
  final String title;
  final String subtitle;
  final String action;

  const _UpcomingRow({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.label,
    required this.title,
    required this.subtitle,
    required this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          _SoftIcon(icon: icon, iconColor: iconColor, iconBg: iconBg),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xFFA7A3B0),
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF7EAFE),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              action,
              style: const TextStyle(
                color: _brand,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VitalsRow extends StatelessWidget {
  final List<Map<String, dynamic>> readings;

  const _VitalsRow({required this.readings});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _VitalCard(
            icon: Icons.monitor_heart_outlined,
            iconColor: const Color(0xFF20965F),
            value: _metricValue(readings, 'steps', fallback: '0'),
            label: 'Steps',
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _VitalCard(
            icon: Icons.favorite_border,
            iconColor: const Color(0xFFD03C3C),
            value: _metricValue(readings, 'heart_rate', fallback: '-'),
            label: 'bpm',
            sublabel: 'Heart rate',
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _VitalCard(
            icon: Icons.dark_mode_outlined,
            iconColor: const Color(0xFF3C58B8),
            value: _metricValue(readings, 'sleep_asleep', fallback: '-'),
            label: 'Sleep',
          ),
        ),
        const SizedBox(width: 8),
        const Expanded(child: _CustomizeCard()),
      ],
    );
  }
}

class _VitalCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;
  final String? sublabel;

  const _VitalCard({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
    this.sublabel,
  });

  @override
  Widget build(BuildContext context) {
    return _Panel(
      height: 95,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 19),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: const TextStyle(
                color: _ink,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sublabel ?? label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _muted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomizeCard extends StatelessWidget {
  const _CustomizeCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 95,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.52),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _line, style: BorderStyle.solid),
      ),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add, color: Color(0xFFA7A3B0), size: 24),
          SizedBox(height: 11),
          Text(
            'Customize',
            style: TextStyle(
              color: _muted,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _PrioritiesCard extends StatelessWidget {
  final List<Map<String, dynamic>> readings;
  final List<Map<String, dynamic>> careActions;
  final VoidCallback onPlanTap;
  final VoidCallback onActivityTap;
  final VoidCallback onCareTasksTap;
  final VoidCallback onMedicationTap;
  final ValueChanged<Map<String, dynamic>> onTaskTap;

  const _PrioritiesCard({
    required this.readings,
    required this.careActions,
    required this.onPlanTap,
    required this.onActivityTap,
    required this.onCareTasksTap,
    required this.onMedicationTap,
    required this.onTaskTap,
  });

  @override
  Widget build(BuildContext context) {
    final completed = careActions.where(_isCompletedAction).length;
    final total = careActions.length;
    final actionProgress = total == 0 ? 0.0 : completed / total;
    final percent = total == 0 ? '0%' : '${(actionProgress * 100).round()}%';
    final steps = _metricNumber(readings, 'steps');
    final stepsProgress = steps == null ? 0.0 : (steps / 8000).clamp(0, 1).toDouble();
    final stepsValue = steps == null
        ? '0 / 8,000 steps'
        : '${steps.toStringAsFixed(0)} / 8,000 steps';

    final meds = careActions.where(_looksLikeMedicationAction).toList();
    final tasks = careActions.where((a) => !_looksLikeMedicationAction(a)).toList();

    return _Panel(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        children: [
          GestureDetector(
            onTap: onPlanTap,
            behavior: HitTestBehavior.opaque,
            child: Row(
              children: [
                const _SoftIcon(
                  icon: Icons.track_changes,
                  iconColor: _brand,
                  iconBg: Color(0xFFF0EAFB),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    "Today's priorities",
                    style: TextStyle(
                      color: _ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                _ProgressRing(value: actionProgress, text: percent),
                const SizedBox(width: 8),
                const Text(
                  'Plan',
                  style: TextStyle(
                    color: _brand,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: onActivityTap,
            behavior: HitTestBehavior.opaque,
            child: _ProgressLine(
              label: 'Activity',
              value: stepsValue,
              progress: stepsProgress,
              color: const Color(0xFF20965F),
            ),
          ),
          if (tasks.isNotEmpty) ...[
            const SizedBox(height: 10),
            GestureDetector(
              onTap: onCareTasksTap,
              behavior: HitTestBehavior.opaque,
              child: _ProgressLine(
                label: 'Care tasks',
                value: _careActionProgressText(tasks, fallback: ''),
                progress: tasks.where(_isCompletedAction).length / tasks.length,
                color: const Color(0xFF2E73E6),
              ),
            ),
            const SizedBox(height: 8),
            Column(
              children: tasks.map((task) => _PriorityTaskRow(
                task: task,
                onTap: () => onTaskTap(task),
              )).toList(),
            ),
          ],
          if (meds.isNotEmpty) ...[
            const SizedBox(height: 10),
            GestureDetector(
              onTap: onMedicationTap,
              behavior: HitTestBehavior.opaque,
              child: _ProgressLine(
                label: 'Medication',
                value: _careActionProgressText(meds, fallback: ''),
                progress: meds.where(_isCompletedAction).length / meds.length,
                color: _brand,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PriorityTaskRow extends StatelessWidget {
  final Map<String, dynamic> task;
  final VoidCallback onTap;

  const _PriorityTaskRow({
    required this.task,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final status = _string(task['log_status']).toLowerCase();
    final isDone = status == 'completed' || status == 'done' || status == 'taken';
    final isSkipped = status == 'skipped';
    final isMissed = status == 'missed';

    final Color color = _domainColor(_string(task['domain']).toLowerCase());
    final IconData icon = _actionTypeIcon(_string(task['action_type']));

    Widget trailing;
    if (isDone) {
      trailing = const Icon(Icons.check_circle, color: Color(0xFF16A34A), size: 20);
    } else if (isSkipped) {
      trailing = const Icon(Icons.skip_next, color: Color(0xFFD97706), size: 20);
    } else if (isMissed) {
      trailing = const Icon(Icons.cancel, color: Color(0xFFDC2626), size: 20);
    } else {
      trailing = const Icon(Icons.radio_button_unchecked, color: Color(0xFFC4C0D0), size: 20);
    }

    return GestureDetector(
      onTap: (isDone || isSkipped || isMissed) ? null : onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 16),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _careActionTitle(task, fallback: 'Care task'),
                    style: TextStyle(
                      color: (isDone || isSkipped) ? const Color(0xFF9CA3AF) : _ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      decoration: (isDone || isSkipped) ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _actionSubtitle(task),
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing,
          ],
        ),
      ),
    );
  }
}

class _GoalsCard extends StatelessWidget {
  final List<Map<String, dynamic>> carePlans;
  final VoidCallback onViewTap;

  const _GoalsCard({
    required this.carePlans,
    required this.onViewTap,
  });

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic>? primary = carePlans.isNotEmpty ? carePlans.first : null;
    final Map<String, dynamic>? secondary = carePlans.length > 1 ? carePlans[1] : null;

    if (primary == null) {
      return _Panel(
        padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
        child: Column(
          children: [
            Row(
              children: [
                const _SoftIcon(
                  icon: Icons.flag_outlined,
                  iconColor: Color(0xFFAF7418),
                  iconBg: Color(0xFFF7F0E7),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Long-term goals',
                    style: TextStyle(color: _ink, fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                ),
                TextButton(
                  onPressed: onViewTap,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    foregroundColor: _brand,
                  ),
                  child: const Text('View', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text('No goals set yet.', style: TextStyle(color: _muted, fontSize: 13)),
          ],
        ),
      );
    }

    return GestureDetector(
      onTap: onViewTap,
      behavior: HitTestBehavior.opaque,
      child: _Panel(
        padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
        child: Column(
          children: [
            Row(
              children: [
                const _SoftIcon(
                  icon: Icons.flag_outlined,
                  iconColor: Color(0xFFAF7418),
                  iconBg: Color(0xFFF7F0E7),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Long-term goals',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onViewTap,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    foregroundColor: _brand,
                  ),
                  child: const Text(
                    'View',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _ProgressLine(
              label: _carePlanTitle(primary, fallback: ''),
              value: _carePlanSummary(primary, fallback: ''),
              progress: _carePlanProgress(primary, fallback: 0.0),
              color: const Color(0xFFC93636),
            ),
            if (secondary != null) ...[
              const SizedBox(height: 11),
              _ProgressLine(
                label: _carePlanTitle(secondary, fallback: ''),
                value: _carePlanSummary(secondary, fallback: ''),
                progress: _carePlanProgress(secondary, fallback: 0.0),
                color: const Color(0xFFA56610),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MedicationCard extends StatelessWidget {
  final List<Map<String, dynamic>> careActions;
  final VoidCallback onAllTap;
  final ValueChanged<Map<String, dynamic>> onMedicationRowTap;

  const _MedicationCard({
    required this.careActions,
    required this.onAllTap,
    required this.onMedicationRowTap,
  });

  @override
  Widget build(BuildContext context) {
    final medications = careActions.where(_looksLikeMedicationAction).toList();
    final due = medications.where((action) => !_isCompletedAction(action)).length;
    final Map<String, dynamic>? first = medications.isNotEmpty ? medications[0] : null;
    final Map<String, dynamic>? second = medications.length > 1 ? medications[1] : null;

    if (first == null) {
      return _Panel(
        padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
        child: Column(
          children: [
            Row(
              children: [
                const _SoftIcon(
                  icon: Icons.attach_file,
                  iconColor: Color(0xFF2F73E7),
                  iconBg: Color(0xFFEAF1FF),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Medications',
                    style: TextStyle(color: _ink, fontSize: 16, fontWeight: FontWeight.w900),
                  ),
                ),
                TextButton(
                  onPressed: onAllTap,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    foregroundColor: _brand,
                  ),
                  child: const Text('All', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w900)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text('No medications listed.', style: TextStyle(color: _muted, fontSize: 13)),
          ],
        ),
      );
    }

    return GestureDetector(
      onTap: onAllTap,
      behavior: HitTestBehavior.opaque,
      child: _Panel(
        padding: const EdgeInsets.fromLTRB(16, 15, 16, 16),
        child: Column(
          children: [
            Row(
              children: [
                const _SoftIcon(
                  icon: Icons.attach_file,
                  iconColor: Color(0xFF2F73E7),
                  iconBg: Color(0xFFEAF1FF),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Medications',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF1D9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    due == 0 ? '0 due' : '$due due',
                    style: const TextStyle(
                      color: Color(0xFFB26D10),
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: onAllTap,
                  child: const Text(
                    'All',
                    style: TextStyle(
                      color: _brand,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 17),
            GestureDetector(
              onTap: () => onMedicationRowTap(first),
              behavior: HitTestBehavior.opaque,
              child: _MedicationRow(
                dotColor: _isCompletedAction(first)
                    ? const Color(0xFFD4D0DB)
                    : const Color(0xFFC17A12),
                title: _careActionTitle(first, fallback: ''),
                subtitle: _careActionSubtitle(first, fallback: ''),
                time: _careActionTime(first, fallback: ''),
                timeColor: _isCompletedAction(first)
                    ? _muted
                    : const Color(0xFFC17A12),
              ),
            ),
            if (second != null) ...[
              const Divider(height: 22, color: _line),
              GestureDetector(
                onTap: () => onMedicationRowTap(second),
                behavior: HitTestBehavior.opaque,
                child: _MedicationRow(
                  dotColor: _isCompletedAction(second)
                      ? const Color(0xFFD4D0DB)
                      : const Color(0xFFC17A12),
                  title: _careActionTitle(second, fallback: ''),
                  subtitle: _careActionSubtitle(second, fallback: ''),
                  time: _careActionTime(second, fallback: ''),
                  timeColor: _isCompletedAction(second)
                      ? _muted
                      : const Color(0xFFC17A12),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MedicationRow extends StatelessWidget {
  final Color dotColor;
  final String title;
  final String subtitle;
  final String time;
  final Color timeColor;

  const _MedicationRow({
    required this.dotColor,
    required this.title,
    required this.subtitle,
    required this.time,
    required this.timeColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Text(
          time,
          style: TextStyle(
            color: timeColor,
            fontSize: 13,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _MenuGrid extends StatelessWidget {
  final List<_MenuTileData> items;

  const _MenuGrid({required this.items});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.45,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) => _MenuTile(data: items[index]),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final _MenuTileData data;

  const _MenuTile({required this.data});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: data.onTap,
      behavior: HitTestBehavior.opaque,
      child: _Panel(
        padding: const EdgeInsets.all(14),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SoftIcon(
                  icon: data.icon,
                  iconColor: data.iconColor,
                  iconBg: data.iconBg,
                ),
                const Spacer(),
                Text(
                  data.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  data.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    height: 1.12,
                  ),
                ),
              ],
            ),
            if (data.badge != null)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFE1DE),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    data.badge!,
                    style: const TextStyle(
                      color: Color(0xFFE6554E),
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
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

class _MenuTileData {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final String? badge;
  final VoidCallback onTap;

  const _MenuTileData({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.badge,
  });
}

class _Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double? height;

  const _Panel({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF25213B).withValues(alpha: 0.06),
            blurRadius: 11,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _SoftIcon extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;

  const _SoftIcon({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: iconBg,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, color: iconColor, size: 20),
    );
  }
}

class _ProgressLine extends StatelessWidget {
  final String label;
  final String value;
  final double progress;
  final Color color;

  const _ProgressLine({
    required this.label,
    required this.value,
    required this.progress,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              value,
              style: const TextStyle(
                color: _muted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            minHeight: 5,
            value: progress,
            backgroundColor: const Color(0xFFF0EDF4),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _ProgressRing extends StatelessWidget {
  final double value;
  final String text;

  const _ProgressRing({required this.value, required this.text});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: value,
            strokeWidth: 5,
            backgroundColor: const Color(0xFFECE8F4),
            valueColor: const AlwaysStoppedAnimation<Color>(_brand),
          ),
          Text(
            text,
            style: const TextStyle(
              color: _brand,
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        color: Color(0xFFA5A1AE),
        fontSize: 12,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      icon: Icon(icon, color: const Color(0xFF646071), size: 21),
      style: IconButton.styleFrom(
        fixedSize: const Size(44, 44),
        backgroundColor: Colors.white,
        shape: const CircleBorder(),
        side: const BorderSide(color: _line),
        elevation: 2,
        shadowColor: Colors.black.withValues(alpha: 0.15),
      ),
      tooltip: 'Search',
    );
  }
}

class _MenuPlaceholderScreen extends StatelessWidget {
  final String title;
  final IconData icon;

  const _MenuPlaceholderScreen({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        foregroundColor: _ink,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
      ),
      body: Center(
        child: _Panel(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SoftIcon(icon: icon, iconColor: _brand, iconBg: const Color(0xFFF0EAFB)),
              const SizedBox(height: 14),
              Text(
                title,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Coming soon',
                style: TextStyle(
                  color: _muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'RS';
  if (parts.length == 1) {
    return parts.first.substring(0, 1).toUpperCase();
  }
  return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
      .toUpperCase();
}

String _string(Object? value) => value?.toString().trim() ?? '';

String _firstNonEmpty(List<Object?> values) {
  for (final value in values) {
    final text = _string(value);
    if (text.isNotEmpty) return text;
  }
  return '';
}

String _healthRecordsSubtitle(Map<String, dynamic> profile) {
  final abha = _firstNonEmpty([
    profile['abha_id'],
    profile['abhaId'],
    profile['health_id'],
    profile['healthId'],
  ]);
  return abha.isEmpty ? 'ABHA linked' : 'ABHA $abha';
}

String _careManagerName(Map<String, dynamic> profile) {
  final manager = _firstMap([
    profile['care_manager'],
    profile['careManager'],
    profile['assigned_care_manager'],
    profile['assignedCareManager'],
    profile['care_team'],
  ]);
  return _firstNonEmpty([
    manager['name'],
    manager['full_name'],
    '${_string(manager['f_name'])} ${_string(manager['l_name'])}'.trim(),
    profile['care_manager_name'],
    profile['careManagerName'],
    'Care Manager',
  ]);
}

Map<String, dynamic> _firstMap(List<Object?> values) {
  for (final value in values) {
    if (value is Map) return Map<String, dynamic>.from(value);
    if (value is List) {
      for (final item in value) {
        if (item is Map) return Map<String, dynamic>.from(item);
      }
    }
  }
  return const {};
}

num? _metricNumber(List<Map<String, dynamic>> readings, String metric) {
  final reading = _metricReading(readings, metric);
  if (reading == null) return null;
  final raw = _firstNonEmpty([
    reading['value'],
    reading['numeric_value'],
    reading['reading'],
  ]);
  return num.tryParse(raw);
}

Map<String, dynamic>? _metricReading(
  List<Map<String, dynamic>> readings,
  String metric,
) {
  for (final reading in readings) {
    final name = _string(reading['metric']).toLowerCase();
    if (name == metric || name.contains(metric)) return reading;
  }
  return null;
}

String _metricValue(
  List<Map<String, dynamic>> readings,
  String metric, {
  required String fallback,
}) {
  final reading = _metricReading(readings, metric);
  if (reading == null) return fallback;
  final value = _firstNonEmpty([
    reading['display_value'],
    reading['value_label'],
    reading['value'],
    reading['numeric_value'],
  ]);
  return value.isEmpty ? fallback : value;
}

String _latestReadingSubtitle(
  List<Map<String, dynamic>> readings,
  String metric, {
  required String fallback,
}) {
  final reading = _metricReading(readings, metric);
  if (reading == null) return fallback;
  final value = _metricValue(readings, metric, fallback: '');
  final date = _shortDate(_firstNonEmpty([
    reading['recorded_at'],
    reading['created_at'],
    reading['updated_at'],
  ]));
  if (value.isEmpty) return fallback;
  return date.isEmpty ? value : '$value · $date';
}

String _appointmentTitle(Map<String, dynamic>? appointment) {
  if (appointment == null) return 'Dr. Mehta · Cardiology';
  final doctor = appointment['doctor'] is Map
      ? Map<String, dynamic>.from(appointment['doctor'] as Map)
      : const <String, dynamic>{};
  final user = doctor['user'] is Map
      ? Map<String, dynamic>.from(doctor['user'] as Map)
      : const <String, dynamic>{};
  final name = _firstNonEmpty([
    appointment['doctor_name'],
    doctor['full_name'],
    doctor['name'],
    user['full_name'],
    user['name'],
    '${_string(doctor['f_name'])} ${_string(doctor['l_name'])}'.trim(),
  ]);
  final specialty = _firstNonEmpty([
    appointment['specialty'],
    doctor['specialty'],
    doctor['specialization'],
  ]);
  final doctorName = name.startsWith('Dr.') ? name : 'Dr. $name';
  if (name.isEmpty) return 'Doctor appointment';
  return specialty.isEmpty ? doctorName : '$doctorName · $specialty';
}

String _appointmentSubtitle(Map<String, dynamic>? appointment) {
  if (appointment == null) return 'Thu, 26 Jun · 11:00';
  final schedule = _firstNonEmpty([
    appointment['scheduled_at'],
    appointment['appointment_at'],
    appointment['preferred_datetime'],
    appointment['preferred_date'],
    appointment['created_at'],
  ]);
  return _shortDateTime(schedule, fallback: _string(appointment['status']));
}

String _appointmentAction(Map<String, dynamic>? appointment) {
  final status = _string(appointment?['status']).toLowerCase();
  if (status.contains('confirmed') || status.contains('scheduled')) return 'Join';
  if (status.isNotEmpty) return _titleCase(status);
  return 'Join';
}

String _carePlanSubtitle(
  List<Map<String, dynamic>> plans,
  List<Map<String, dynamic>> actions, {
  required String fallback,
}) {
  if (plans.isEmpty && actions.isEmpty) return fallback;
  final active = plans.where((plan) => _string(plan['status']) == 'active').length;
  final due = actions.where((action) => !_isCompletedAction(action)).length;
  final planText = active == 1 ? '1 active plan' : '$active active plans';
  final dueText = due == 1 ? '1 task today' : '$due tasks today';
  return '$planText, $dueText';
}

String _carePlanTitle(Map<String, dynamic>? plan, {required String fallback}) {
  return _firstNonEmpty([plan?['title'], plan?['name'], fallback]);
}

String _carePlanSummary(Map<String, dynamic>? plan, {required String fallback}) {
  return _firstNonEmpty([
    plan?['summary'],
    plan?['description'],
    plan?['status'],
    fallback,
  ]);
}

double _carePlanProgress(
  Map<String, dynamic>? plan, {
  required double fallback,
}) {
  if (plan == null) return fallback;
  final raw = _firstNonEmpty([
    plan['progress'],
    plan['completion'],
    plan['completion_percentage'],
  ]);
  final value = num.tryParse(raw);
  if (value != null) {
    return (value > 1 ? value / 100 : value).clamp(0, 1).toDouble();
  }

  // Fallback: calculate from nested goals if present
  final goals = plan['goals'];
  if (goals is List && goals.isNotEmpty) {
    final completed = goals.where((g) {
      final status = _string(g['status']).toLowerCase();
      return status == 'completed' || status == 'done';
    }).length;
    return completed / goals.length;
  }

  return fallback;
}

bool _isCompletedAction(Map<String, dynamic> action) {
  final status = _string(action['status']).toLowerCase();
  final logStatus = _string(action['log_status']).toLowerCase();
  return status == 'completed' ||
      status == 'done' ||
      status == 'taken' ||
      logStatus == 'completed' ||
      logStatus == 'done' ||
      logStatus == 'taken';
}

bool _looksLikeMedicationAction(Map<String, dynamic> action) {
  final domain = _string(action['domain']).toLowerCase();
  final actionType = _string(action['action_type']).toLowerCase();
  if (domain == 'medication' || actionType == 'medication_checkin') {
    return true;
  }
  final text = [
    action['title'],
    action['name'],
    action['description'],
    action['action_type'],
    action['type'],
  ].map(_string).join(' ').toLowerCase();
  return text.contains('med') ||
      text.contains('tablet') ||
      text.contains('dose') ||
      text.contains('pill');
}

String _careActionProgressText(
  List<Map<String, dynamic>> actions, {
  required String fallback,
}) {
  if (actions.isEmpty) return fallback;
  final completed = actions.where(_isCompletedAction).length;
  return '$completed of ${actions.length} completed today';
}

String _careActionTitle(
  Map<String, dynamic> action, {
  required String fallback,
}) {
  return _firstNonEmpty([action['title'], action['name'], fallback]);
}

String _careActionSubtitle(
  Map<String, dynamic> action, {
  required String fallback,
}) {
  return _firstNonEmpty([
    action['description'],
    action['summary'],
    action['action_type'],
    fallback,
  ]);
}

String _careActionTime(
  Map<String, dynamic> action, {
  required String fallback,
}) {
  final raw = _firstNonEmpty([
    action['time'],
    action['scheduled_time'],
    action['due_time'],
    action['scheduled_at'],
  ]);
  return raw.isEmpty ? fallback : _shortTime(raw, fallback: raw);
}

String _shortDate(String raw) {
  final dt = DateTime.tryParse(raw);
  if (dt == null) return '';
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
  final local = dt.toLocal();
  return '${local.day} ${months[local.month - 1]}';
}

String _shortDateTime(String raw, {required String fallback}) {
  final dt = DateTime.tryParse(raw);
  if (dt == null) return fallback.isEmpty ? raw : fallback;
  final local = dt.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${_shortDate(raw)} · $hour:$minute';
}

String _shortTime(String raw, {required String fallback}) {
  final dt = DateTime.tryParse(raw);
  if (dt == null) return raw.isEmpty ? fallback : raw;
  final local = dt.toLocal();
  return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
}

String _titleCase(String value) {
  return value
      .replaceAll('_', ' ')
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');
}

String _actionSubtitle(Map<String, dynamic> action) {
  final parts = <String>[];
  final schedule = action['schedule_type']?.toString();
  if (schedule != null && schedule != 'none') parts.add(schedule);
  final time = action['scheduled_time']?.toString();
  if (time != null) parts.add('at $time');
  final target = action['target_value'];
  final unit = action['target_unit']?.toString();
  if (target != null) parts.add('$target ${unit ?? ''}');
  return parts.join(' · ');
}

IconData _actionTypeIcon(String? type) {
  switch (type) {
    case 'medication_checkin': return Icons.medication_outlined;
    case 'habit_checkin': return Icons.check_circle_outline;
    case 'metric_goal': return Icons.show_chart;
    case 'lab_upload': return Icons.upload_file_outlined;
    case 'lab_test': return Icons.biotech_outlined;
    case 'exercise_session':
    case 'exercise_target': return Icons.fitness_center_outlined;
    case 'nutrition_target': return Icons.restaurant_outlined;
    case 'hydration_checkin': return Icons.water_drop_outlined;
    case 'supplement_checkin': return Icons.medication_liquid_outlined;
    case 'appointment_booking':
    case 'consultation': return Icons.calendar_month_outlined;
    case 'education': return Icons.menu_book_outlined;
    default: return Icons.task_alt_outlined;
  }
}

Color _domainColor(String domain) {
  switch (domain) {
    case 'activity': return const Color(0xFF059669);
    case 'nutrition': return const Color(0xFFD97706);
    case 'medication': return const Color(0xFF7C3AED);
    case 'sleep': return const Color(0xFF2563EB);
    case 'mental_health': return const Color(0xFFDB2777);
    case 'vitals': return const Color(0xFFDC2626);
    case 'labs': return const Color(0xFF0891B2);
    case 'weight': return const Color(0xFF65A30D);
    case 'hydration': return const Color(0xFF0284C7);
    case 'cardiovascular': return const Color(0xFFE11D48);
    case 'metabolic': return const Color(0xFF7C3AED);
    case 'strength': return const Color(0xFFEA580C);
    case 'longevity': return const Color(0xFFB8860B);
    case 'preventive': return const Color(0xFF059669);
    default: return const Color(0xFF5B2EC6);
  }
}
