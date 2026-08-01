import 'package:flutter/material.dart';
import '../core/services/health_services_api.dart';
import '../core/services/auth_service.dart';
import '../core/network/api_client.dart';
import 'doctors_screen.dart';

const _purple = Color(0xFF5B2EC6);
const _text   = Color(0xFF11111A);
const _subtle = Color(0xFF8B8798);
const _border = Color(0xFFE9E6F1);

// ─────────────────────────────────────────────────────────────────────────────
// Helpers — parse doctor's visiting-days & consultation-hours into usable data
// ─────────────────────────────────────────────────────────────────────────────

/// Returns a Set of weekday integers (1=Mon … 7=Sun) from a visiting_days string
/// like "Mon, Wed, Fri" or "Monday to Friday" or "Mon-Fri".
Set<int> _parseVisitingDays(String raw) {
  final s = raw.toLowerCase().trim();
  final dayMap = {
    'mon': 1, 'monday': 1,
    'tue': 2, 'tuesday': 2,
    'wed': 3, 'wednesday': 3,
    'thu': 4, 'thursday': 4,
    'fri': 5, 'friday': 5,
    'sat': 6, 'saturday': 6,
    'sun': 7, 'sunday': 7,
  };

  // Range form: "monday to friday" or "mon-fri"
  final rangeMatch = RegExp(r'(\w+)\s*(?:to|-)\s*(\w+)').firstMatch(s);
  if (rangeMatch != null) {
    final from = dayMap[rangeMatch.group(1)] ?? 0;
    final to   = dayMap[rangeMatch.group(2)] ?? 0;
    if (from > 0 && to > 0) {
      return Set.from(List.generate(
        (to >= from ? to - from : 7 - from + to) + 1,
        (i) => ((from - 1 + i) % 7) + 1,
      ));
    }
  }

  // Comma / slash list: "Mon, Wed, Fri"
  final result = <int>{};
  for (final part in s.split(RegExp(r'[,/&\s]+'))) {
    final day = dayMap[part.trim()];
    if (day != null) result.add(day);
  }
  return result;
}

/// Returns which time-of-day buckets ("Morning","Afternoon","Evening") are
/// covered by a visiting-hours string like "10:00 AM - 5:00 PM".
Set<String> _parseAvailableTimes(String raw) {
  final result = <String>{};
  if (raw.isEmpty) return {'Morning', 'Afternoon', 'Evening'}; // unknown → show all

  // Extract all hour values (24h or 12h)
  final hourPat = RegExp(r'(\d{1,2})(?::\d{2})?\s*(am|pm)?', caseSensitive: false);
  final hours = <int>[];
  for (final m in hourPat.allMatches(raw.toLowerCase())) {
    var h = int.tryParse(m.group(1)!) ?? 0;
    final period = m.group(2) ?? '';
    if (period == 'pm' && h != 12) h += 12;
    if (period == 'am' && h == 12) h = 0;
    hours.add(h);
  }
  if (hours.isEmpty) return {'Morning', 'Afternoon', 'Evening'};

  // Fill range between first and last hour
  final from = hours.reduce((a, b) => a < b ? a : b);
  final to   = hours.reduce((a, b) => a > b ? a : b);
  for (var h = from; h <= to; h++) {
    if (h < 12) result.add('Morning');
    else if (h < 17) result.add('Afternoon');
    else result.add('Evening');
  }
  return result;
}

/// Collects visiting-days and consultation-hours from doctor's affiliations +
/// clinic details to build calendar availability.
class _DoctorAvailability {
  final Set<int>    availableWeekdays; // 1-7, empty = all days
  final Set<String> availableTimes;    // Morning/Afternoon/Evening, empty = all
  final bool        inPerson;
  final bool        online;
  final bool        phoneFollowUp;

  const _DoctorAvailability({
    required this.availableWeekdays,
    required this.availableTimes,
    required this.inPerson,
    required this.online,
    required this.phoneFollowUp,
  });

  factory _DoctorAvailability.from(Doctor d) {
    var days  = <int>{};
    var times = <String>{};

    // Gather from all affiliations
    for (final aff in d.affiliations) {
      final vd = (aff['visiting_days'] ?? '').toString().trim();
      final vh = (aff['visiting_hours'] ?? '').toString().trim();
      if (vd.isNotEmpty) days.addAll(_parseVisitingDays(vd));
      if (vh.isNotEmpty) times.addAll(_parseAvailableTimes(vh));
    }

    // Clinic consultation hours as fallback
    if (times.isEmpty && (d.clinicConsultationHours ?? '').isNotEmpty) {
      times.addAll(_parseAvailableTimes(d.clinicConsultationHours!));
    }

    // If we still have nothing, allow all
    if (days.isEmpty) days = {1, 2, 3, 4, 5, 6, 7};
    if (times.isEmpty) times = {'Morning', 'Afternoon', 'Evening'};

    final hasInPerson = d.inPersonConsultation || d.affiliations.isNotEmpty;
    final hasOnline   = d.onlineConsultation;
    final hasPhone    = d.phoneFollowUp;

    return _DoctorAvailability(
      availableWeekdays: days,
      availableTimes:    times,
      inPerson:   hasInPerson || (!hasOnline && !hasPhone),
      online:     hasOnline,
      phoneFollowUp: hasPhone,
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Screen
// ─────────────────────────────────────────────────────────────────────────────
class DoctorAppointmentRequestScreen extends StatefulWidget {
  final Doctor? doctor;
  const DoctorAppointmentRequestScreen({super.key, this.doctor});

  @override
  State<DoctorAppointmentRequestScreen> createState() =>
      _DoctorAppointmentRequestScreenState();
}

class _DoctorAppointmentRequestScreenState
    extends State<DoctorAppointmentRequestScreen> {
  int  _step          = 0;
  bool _loadingMembers = true;
  bool _submitting    = false;
  List<ServicePatientOption> _members = [];

  ServicePatientOption? _selectedMember;
  late String           _specialty;
  late List<String>     _specialtyOptions;
  late DateTime         _selectedDate;
  late String           _timeOfDay;
  late String           _appointmentType;
  final _patientIssueController = TextEditingController();
  final _doctorController       = TextEditingController();

  // derived availability from doctor data
  late _DoctorAvailability _avail;

  // Next 14 days available to the user (filtered by doctor's visiting days)
  List<DateTime> _availableDates = [];

  static const _fallbackSpecialties = [
    'Longevity', 'General Physician', 'Cardiology',
    'Metabolic Health', 'Nutritionist',
  ];

  @override
  void initState() {
    super.initState();
    _buildFromDoctor();
    _loadMembers();
  }

  void _buildFromDoctor() {
    final d = widget.doctor;
    if (d != null && (d.doctorUserId ?? '').isNotEmpty) {
      _doctorController.text = d.doctorUserId!;
    }

    _avail = d != null ? _DoctorAvailability.from(d) : _DoctorAvailability(
      availableWeekdays: {1, 2, 3, 4, 5, 6, 7},
      availableTimes: {'Morning', 'Afternoon', 'Evening'},
      inPerson: true, online: true, phoneFollowUp: false,
    );

    // Build specialty list from doctor's actual specialties
    _specialtyOptions = [];
    if (d != null) {
      if (d.specialties.isNotEmpty) {
        _specialtyOptions = List.from(d.specialties);
      } else if (d.specialty.isNotEmpty &&
          d.specialty != 'General Physician' ||
          d.specialties.isEmpty) {
        _specialtyOptions = [d.specialty];
      }
    }
    if (_specialtyOptions.isEmpty) _specialtyOptions = List.from(_fallbackSpecialties);
    _specialty = _specialtyOptions.first;

    // Build available dates (next 14 days that match doctor's visiting days)
    _availableDates = [];
    for (var i = 1; i <= 14; i++) {
      final date = DateTime.now().add(Duration(days: i));
      if (_avail.availableWeekdays.contains(date.weekday)) {
        _availableDates.add(date);
      }
    }
    if (_availableDates.isEmpty) {
      // Fallback: next 7 days anyway
      _availableDates = List.generate(7, (i) => DateTime.now().add(Duration(days: i + 1)));
    }
    _selectedDate = _availableDates.first;

    // Default time to first available
    final times = ['Morning', 'Afternoon', 'Evening'];
    _timeOfDay = times.firstWhere(
      (t) => _avail.availableTimes.contains(t),
      orElse: () => 'Morning',
    );

    // Default appointment type
    if (_avail.inPerson) {
      _appointmentType = 'In-person';
    } else if (_avail.online) {
      _appointmentType = 'Online';
    } else if (_avail.phoneFollowUp) {
      _appointmentType = 'Phone';
    } else {
      _appointmentType = 'In-person';
    }
  }

  @override
  void dispose() {
    _doctorController.dispose();
    _patientIssueController.dispose();
    super.dispose();
  }

  Future<void> _loadMembers() async {
    try {
      final list = await HealthServicesApi.instance.listRequestPatients();
      setState(() {
        _members = list;
        _loadingMembers = false;
        if (_members.isNotEmpty) _selectedMember = _members.first;
      });
    } catch (_) {
      setState(() => _loadingMembers = false);
    }
  }

  Future<void> _submit() async {
    if (_selectedMember == null) return;

    final doctorId = _doctorController.text.trim().isNotEmpty
        ? _doctorController.text.trim()
        : (widget.doctor?.doctorUserId ?? '');

    final patientIssue = _patientIssueController.text.trim().isNotEmpty
        ? _patientIssueController.text.trim()
        : 'Consultation request for $_specialty';

    if (doctorId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Doctor ID is required. Please enter or select a doctor.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final token = await AuthService.instance.ensureAccessToken();
      await ApiClient.instance.post(
        '/api/v1/doctor-requests',
        {
          'patient_id':          _selectedMember!.id,
          'doctor_id':           doctorId,
          'doctor_user_id':      doctorId,
          'patient_issue':       patientIssue,
          'issue':               patientIssue,
          'patient_description': patientIssue,
          'description':         patientIssue,
          'specialty':           _specialty,
          'preferred_date':      _dateValue(_selectedDate),
          'preferred_time':      _timeOfDay,
          'type':                _appointmentType,
        },
        token: token,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appointment request submitted successfully.')),
      );
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to submit appointment request.')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _next() {
    if (_step == 1) {
      final doctorId = _doctorController.text.trim().isNotEmpty
          ? _doctorController.text.trim()
          : (widget.doctor?.doctorUserId ?? '');

      if (doctorId.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Doctor ID is required. Please enter or select a doctor.')),
        );
        return;
      }

      if (_patientIssueController.text.trim().isEmpty) {
        _patientIssueController.text = 'Consultation request for $_specialty';
      }
    }

    if (_step == 3) {
      _submit();
    } else {
      setState(() => _step++);
    }
  }

  void _back() {
    if (_step == 0) {
      Navigator.of(context).pop();
    } else {
      setState(() => _step--);
    }
  }

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FB),
      body: SafeArea(
        child: Column(
          children: [
            _RequestHeader(step: _step, onBack: _back, onClose: () => Navigator.of(context).pop()),
            // Doctor banner (shown on all steps when a doctor is attached)
            if (widget.doctor != null) _DoctorBanner(doctor: widget.doctor!),
            Expanded(child: _getBody()),
            Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _submitting ? null : _next,
                  style: FilledButton.styleFrom(
                    backgroundColor: _purple,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: _submitting
                      ? const SizedBox(
                          width: 20, height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(
                          _step == 3 ? 'Submit Request' : 'Continue',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _getBody() {
    switch (_step) {
      case 0:  return _memberPage();
      case 1:  return _needPage();
      case 2:  return _schedulePage();
      default: return _reviewPage();
    }
  }

  // ── Step 0: Who is this for? ───────────────────────────────────────────────
  Widget _memberPage() {
    return _PageBody(
      title: 'Who is this for?',
      subtitle: 'Select family member.',
      child: _loadingMembers
          ? const Padding(
              padding: EdgeInsets.only(top: 45),
              child: Center(child: CircularProgressIndicator(color: _purple)),
            )
          : _members.isEmpty
              ? const _EmptyMemberMessage()
              : Column(
                  children: _members.map((m) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _MemberChoice(
                        member: m,
                        selected: m.id == _selectedMember?.id,
                        onTap: () => setState(() => _selectedMember = m),
                      ),
                    );
                  }).toList(),
                ),
    );
  }

  // ── Step 1: What do you need? ─────────────────────────────────────────────
  Widget _needPage() {
    final d = widget.doctor;
    final hasDoctorObj = d != null && (d.doctorUserId ?? '').isNotEmpty;

    return _PageBody(
      title: 'What do you need?',
      subtitle: d != null
          ? 'Confirm specialty for ${d.name}.'
          : 'Tell us the specialty and reason.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _FieldLabel('Specialty'),
          const SizedBox(height: 7),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: _specialtyOptions.map((item) {
              return _ChoiceChip(
                label: item,
                selected: _specialty == item,
                onTap: () => setState(() => _specialty = item),
              );
            }).toList(),
          ),

          const SizedBox(height: 19),
          const _FieldLabel('Doctor'),
          const SizedBox(height: 7),

          // Doctor info chip (read-only) when doctor is set
          if (hasDoctorObj)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF1E9FF),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: const Color(0xFFAA7AFF)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.medical_services_outlined, size: 14, color: _purple),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          d.name,
                          style: const TextStyle(color: _text, fontSize: 11, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          d.specialty,
                          style: const TextStyle(color: _subtle, fontSize: 9),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.lock_outline_rounded, size: 12, color: Color(0xFFAA7AFF)),
                ],
              ),
            )
          else
            _Input(
              controller: _doctorController,
              hint: 'e.g. doctor user ID',
              icon: Icons.medical_services_outlined,
            ),

          const SizedBox(height: 17),
          const _FieldLabel('Patient issue'),
          const SizedBox(height: 7),
          _Input(
            controller: _patientIssueController,
            hint: 'Describe symptoms, concerns, or what you would like reviewed.',
            maxLines: 4,
          ),
        ],
      ),
    );
  }

  // ── Step 2: When works best? ──────────────────────────────────────────────
  Widget _schedulePage() {
    final d = widget.doctor;
    final allTimes = ['Morning', 'Afternoon', 'Evening'];
    final availTimes = allTimes.where((t) => _avail.availableTimes.contains(t)).toList();

    // Appointment type options based on what doctor supports
    final types = <_ApptType>[];
    if (_avail.inPerson)      types.add(_ApptType('In-person',    Icons.location_on_outlined));
    if (_avail.online)        types.add(_ApptType('Online',        Icons.videocam_outlined));
    if (_avail.phoneFollowUp) types.add(_ApptType('Phone',         Icons.phone_outlined));
    if (types.isEmpty)        types.add(_ApptType('In-person',    Icons.location_on_outlined));

    final hasVisitingDays = d != null && d.affiliations.any(
      (a) => (a['visiting_days'] ?? '').toString().trim().isNotEmpty,
    );

    return _PageBody(
      title: 'When works best?',
      subtitle: hasVisitingDays
          ? 'Showing ${d.name}\'s available days — Care Manager confirms the exact slot.'
          : 'Pick a preferred day & time — your Care Manager confirms the exact slot.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Visiting hours info banner (when we have real data)
          if (d != null) ...[
            _AvailabilityBanner(doctor: d),
            const SizedBox(height: 14),
          ],

          // Date picker — scrollable row of available dates
          const _FieldLabel('Preferred date'),
          const SizedBox(height: 7),
          SizedBox(
            height: 60,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _availableDates.length,
              separatorBuilder: (_, __) => const SizedBox(width: 7),
              itemBuilder: (_, i) {
                final date = _availableDates[i];
                final isAvailable = _avail.availableWeekdays.contains(date.weekday);
                return _DateChoice(
                  date: date,
                  selected: _sameDate(_selectedDate, date),
                  available: isAvailable,
                  onTap: () => setState(() => _selectedDate = date),
                );
              },
            ),
          ),

          const SizedBox(height: 18),
          const _FieldLabel('Time of day'),
          const SizedBox(height: 7),
          Row(
            children: availTimes.map((item) {
              final idx = availTimes.indexOf(item);
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: idx < availTimes.length - 1 ? 7 : 0),
                  child: _ChoiceChip(
                    label: item,
                    selected: _timeOfDay == item,
                    onTap: () => setState(() => _timeOfDay = item),
                    wide: true,
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 18),
          const _FieldLabel('Appointment type'),
          const SizedBox(height: 7),
          Row(
            children: types.asMap().entries.map((entry) {
              final idx  = entry.key;
              final type = entry.value;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: idx < types.length - 1 ? 8 : 0),
                  child: _TypeChoice(
                    label: type.label,
                    icon:  type.icon,
                    selected: _appointmentType == type.label,
                    onTap: () => setState(() => _appointmentType = type.label),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // ── Step 3: Review ────────────────────────────────────────────────────────
  Widget _reviewPage() {
    return _PageBody(
      title: 'Review request',
      subtitle: 'Confirm the details below.',
      child: Column(
        children: [
          if (widget.doctor != null)
            _ReviewRow(
              icon: Icons.medical_services_outlined,
              label: 'Doctor',
              value: widget.doctor!.name,
            ),
          _ReviewRow(icon: Icons.person_outline,          label: 'For',       value: _selectedMember?.name ?? '—'),
          _ReviewRow(icon: Icons.local_hospital_outlined, label: 'Specialty', value: _specialty),
          _ReviewRow(
            icon:  Icons.calendar_today_outlined,
            label: 'Preferred',
            value: '${_dateLabel(_selectedDate)} · $_timeOfDay',
          ),
          _ReviewRow(icon: Icons.location_on_outlined, label: 'Type', value: _appointmentType),
          if (_patientIssueController.text.isNotEmpty)
            _ReviewRow(
              icon:  Icons.note_outlined,
              label: 'Issue',
              value: _patientIssueController.text.trim(),
            ),
          const SizedBox(height: 11),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF5EEFF),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.verified_user_outlined, color: _purple, size: 17),
                SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'This is a request, not a confirmed booking. Your Care Manager will arrange everything and confirm your slot.',
                    style: TextStyle(color: Color(0xFF6A6278), fontSize: 10, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Doctor banner strip (shown on all steps)
// ─────────────────────────────────────────────────────────────────────────────
class _DoctorBanner extends StatelessWidget {
  final Doctor doctor;
  const _DoctorBanner({required this.doctor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      color: const Color(0xFFF1E9FF),
      child: Row(
        children: [
          // mini avatar
          Container(
            width: 30,
            height: 30,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: const Color(0xFFD4C8FF),
              borderRadius: BorderRadius.circular(8),
            ),
            child: (doctor.profilePhoto != null && doctor.profilePhoto!.isNotEmpty)
                ? Image.network(
                    doctor.profilePhoto!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _initials(),
                  )
                : _initials(),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(doctor.name,
                    style: const TextStyle(
                        color: Color(0xFF2D1B8E), fontSize: 11, fontWeight: FontWeight.w800)),
                Text(doctor.specialty,
                    style: const TextStyle(color: _subtle, fontSize: 9)),
              ],
            ),
          ),
          if (doctor.clinicName != null)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.location_on_outlined, size: 11, color: _subtle),
                const SizedBox(width: 3),
                Text(doctor.clinicName!,
                    style: const TextStyle(color: _subtle, fontSize: 9)),
              ],
            ),
        ],
      ),
    );
  }

  Widget _initials() {
    final t = doctor.name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).map((p) => p[0]).take(2).join().toUpperCase();
    return Center(child: Text(t, style: const TextStyle(color: _purple, fontSize: 11, fontWeight: FontWeight.w800)));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Availability banner (step 2)
// ─────────────────────────────────────────────────────────────────────────────
class _AvailabilityBanner extends StatelessWidget {
  final Doctor doctor;
  const _AvailabilityBanner({required this.doctor});

  @override
  Widget build(BuildContext context) {
    final lines = <String>[];

    // Clinic hours
    if ((doctor.clinicConsultationHours ?? '').isNotEmpty) {
      lines.add('Clinic hours: ${doctor.clinicConsultationHours}');
    }

    // Primary affiliation visiting info
    for (final aff in doctor.affiliations) {
      final days  = (aff['visiting_days']  ?? '').toString().trim();
      final hours = (aff['visiting_hours'] ?? '').toString().trim();
      final hosp  = (aff['hospital_name']  ?? '').toString().trim();
      if (days.isNotEmpty || hours.isNotEmpty) {
        final parts = [if (hosp.isNotEmpty) hosp, if (days.isNotEmpty) days, if (hours.isNotEmpty) hours];
        lines.add(parts.join(' · '));
        break; // show only primary affiliation
      }
    }

    if (lines.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF5EEFF),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0xFFD4B8FF)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.schedule_outlined, size: 13, color: _purple),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: lines.map((l) => Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(l, style: const TextStyle(color: Color(0xFF5B2EC6), fontSize: 10)),
              )).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Simple data class for appointment type options
// ─────────────────────────────────────────────────────────────────────────────
class _ApptType {
  final String   label;
  final IconData icon;
  const _ApptType(this.label, this.icon);
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared reusable widgets
// ─────────────────────────────────────────────────────────────────────────────
class _RequestHeader extends StatelessWidget {
  final int step;
  final VoidCallback onBack;
  final VoidCallback onClose;
  const _RequestHeader({required this.step, required this.onBack, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 7, 12, 0),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: onBack,
                icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 17, color: _text),
              ),
              Expanded(
                child: Text(
                  'Step ${step + 1} of 4',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _subtle, fontSize: 10, fontWeight: FontWeight.w600),
                ),
              ),
              IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded, size: 20, color: Color(0xFFB8B2C3)),
              ),
            ],
          ),
          Row(
            children: List.generate(4, (i) => Expanded(
              child: Container(
                height: 3,
                margin: EdgeInsets.only(right: i == 3 ? 0 : 4),
                color: i <= step ? _purple : const Color(0xFFE6E1EF),
              ),
            )),
          ),
        ],
      ),
    );
  }
}

class _PageBody extends StatelessWidget {
  final String title, subtitle;
  final Widget child;
  const _PageBody({required this.title, required this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 17, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,    style: const TextStyle(color: _text, fontSize: 17, fontWeight: FontWeight.w900)),
          const SizedBox(height: 3),
          Text(subtitle, style: const TextStyle(color: _subtle, fontSize: 10)),
          const SizedBox(height: 13),
          child,
        ],
      ),
    );
  }
}

class _MemberChoice extends StatelessWidget {
  final ServicePatientOption member;
  final bool selected;
  final VoidCallback onTap;
  const _MemberChoice({required this.member, required this.selected, required this.onTap});

  String get _initials {
    final p = member.name.trim().split(RegExp(r'\s+'));
    return p.where((v) => v.isNotEmpty).map((v) => v[0]).take(2).join().toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            border: Border.all(color: selected ? const Color(0xFF9D6BFF) : _border, width: selected ? 1.3 : 1),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: const Color(0xFFF0E8FA),
                child: Text(_initials, style: const TextStyle(color: _purple, fontSize: 10, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(member.name, style: const TextStyle(color: _text, fontSize: 11, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(
                      member.relation.toLowerCase() == 'self' ? 'Self' : 'Dependent',
                      style: const TextStyle(color: _subtle, fontSize: 9),
                    ),
                  ],
                ),
              ),
              Icon(
                selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                color: selected ? _purple : const Color(0xFFE2DDED),
                size: 19,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);
  @override
  Widget build(BuildContext context) =>
      Text(text, style: const TextStyle(color: _subtle, fontSize: 9, fontWeight: FontWeight.w700));
}

class _ChoiceChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool wide;
  const _ChoiceChip({required this.label, required this.selected, required this.onTap, this.wide = false});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFF1E9FF) : Colors.white,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          alignment: Alignment.center,
          padding: EdgeInsets.symmetric(horizontal: wide ? 4 : 10, vertical: 7),
          decoration: BoxDecoration(
            border: Border.all(color: selected ? const Color(0xFFAA7AFF) : _border),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? _purple : const Color(0xFF676270),
              fontSize: 10,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _Input extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData? icon;
  final int maxLines;
  const _Input({required this.controller, required this.hint, this.icon, this.maxLines = 1});

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      textCapitalization: TextCapitalization.sentences,
      decoration: InputDecoration(
        prefixIcon: icon == null ? null : Icon(icon, size: 16, color: const Color(0xFFB5AFC0)),
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFFAAA5B2), fontSize: 10, height: 1.35),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.all(12),
        border:        OutlineInputBorder(borderSide: const BorderSide(color: _border), borderRadius: BorderRadius.circular(9)),
        enabledBorder: OutlineInputBorder(borderSide: const BorderSide(color: _border), borderRadius: BorderRadius.circular(9)),
        focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: _purple), borderRadius: BorderRadius.circular(9)),
      ),
    );
  }
}

class _DateChoice extends StatelessWidget {
  final DateTime date;
  final bool selected;
  final bool available;
  final VoidCallback onTap;
  const _DateChoice({required this.date, required this.selected, required this.available, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? _purple : available ? Colors.white : const Color(0xFFF3F4F6),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 48,
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(
              color: selected ? _purple : available ? _border : const Color(0xFFE5E7EB),
              width: selected ? 1.5 : 1,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _weekday(date),
                style: TextStyle(
                  color: selected ? Colors.white70 : available ? _subtle : const Color(0xFFD1D5DB),
                  fontSize: 8,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '${date.day}',
                style: TextStyle(
                  color: selected ? Colors.white : available ? _text : const Color(0xFFD1D5DB),
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (!available && !selected)
                Container(
                  width: 14,
                  height: 2,
                  margin: const EdgeInsets.only(top: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5E7EB),
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeChoice extends StatelessWidget {
  final String   label;
  final IconData icon;
  final bool     selected;
  final VoidCallback onTap;
  const _TypeChoice({required this.label, required this.icon, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFF8F4FF) : Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            border: Border.all(color: selected ? const Color(0xFF9E6CFF) : _border),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            children: [
              Icon(icon, color: selected ? _purple : _subtle, size: 17),
              const SizedBox(height: 5),
              Text(label, style: TextStyle(color: selected ? _purple : _text, fontSize: 10, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  final IconData icon;
  final String   label, value;
  const _ReviewRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 12),
      decoration: const BoxDecoration(color: Colors.white, border: Border(bottom: BorderSide(color: _border))),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF9E6CFF), size: 15),
          const SizedBox(width: 10),
          Text(label, style: const TextStyle(color: _subtle, fontSize: 10)),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: const TextStyle(color: _text, fontSize: 10, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyMemberMessage extends StatelessWidget {
  const _EmptyMemberMessage();
  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.only(top: 35),
        child: Center(child: Text('No family members are available.', style: TextStyle(color: _subtle))),
      );
}

bool   _sameDate(DateTime a, DateTime b)  => a.year == b.year && a.month == b.month && a.day == b.day;
String _weekday(DateTime d)               => const ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'][d.weekday - 1];
String _dateValue(DateTime d)             => '${d.year}-${d.month.toString().padLeft(2,'0')}-${d.day.toString().padLeft(2,'0')}';
String _dateLabel(DateTime d)             => '${_weekday(d)} ${d.day} ${const ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][d.month - 1]}';
