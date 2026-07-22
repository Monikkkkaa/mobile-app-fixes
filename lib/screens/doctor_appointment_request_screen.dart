import 'package:flutter/material.dart';
import '../core/services/health_services_api.dart';
import '../core/services/auth_service.dart';
import '../core/network/api_client.dart';
import 'doctors_screen.dart';

const _purple = Color(0xFF5B2EC6);
const _text = Color(0xFF11111A);
const _subtle = Color(0xFF8B8798);
const _border = Color(0xFFE9E6F1);

class DoctorAppointmentRequestScreen extends StatefulWidget {
  const DoctorAppointmentRequestScreen({super.key});

  @override
  State<DoctorAppointmentRequestScreen> createState() => _DoctorAppointmentRequestScreenState();
}

class _DoctorAppointmentRequestScreenState extends State<DoctorAppointmentRequestScreen> {
  int _step = 0;
  bool _loadingMembers = true;
  bool _submitting = false;
  List<ServicePatientOption> _members = [];
  
  ServicePatientOption? _selectedMember;
  String _specialty = 'Longevity';
  final _doctorController = TextEditingController();
  final _reasonController = TextEditingController();
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  String _timeOfDay = 'Morning';
  String _appointmentType = 'In-person';

  final List<String> _specialties = [
    'Longevity',
    'General Physician',
    'Cardiology',
    'Metabolic Health',
    'Nutritionist',
  ];

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  @override
  void dispose() {
    _doctorController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _loadMembers() async {
    try {
      final list = await HealthServicesApi.instance.listRequestPatients();
      setState(() {
        _members = list;
        _loadingMembers = false;
        if (_members.isNotEmpty) {
          _selectedMember = _members.first;
        }
      });
    } catch (_) {
      setState(() => _loadingMembers = false);
    }
  }

  Future<void> _submit() async {
    if (_selectedMember == null) return;
    setState(() => _submitting = true);

    try {
      final token = await AuthService.instance.ensureAccessToken();
      await ApiClient.instance.post(
        '/api/v1/doctor-requests',
        {
          'patient_id': _selectedMember!.id,
          'specialty': _specialty,
          'doctor_name': _doctorController.text.trim(),
          'reason': _reasonController.text.trim(),
          'preferred_date': _dateValue(_selectedDate),
          'preferred_time': _timeOfDay,
          'type': _appointmentType,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FB),
      body: SafeArea(
        child: Column(
          children: [
            _RequestHeader(
              step: _step,
              onBack: _back,
              onClose: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: _getBody(),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _submitting ? null : _next,
                  style: FilledButton.styleFrom(
                    backgroundColor: _purple,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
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
      case 0:
        return _memberPage();
      case 1:
        return _needPage();
      case 2:
        return _schedulePage();
      default:
        return _reviewPage();
    }
  }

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
                  children: _members.map((member) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _MemberChoice(
                        member: member,
                        selected: member.id == _selectedMember?.id,
                        onTap: () => setState(() => _selectedMember = member),
                      ),
                    );
                  }).toList(),
                ),
    );
  }

  Widget _needPage() {
    return _PageBody(
      title: 'What do you need?',
      subtitle: 'Tell us the specialty and reason.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _FieldLabel('Specialty'),
          const SizedBox(height: 7),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: _specialties.map((item) {
              return _ChoiceChip(
                label: item,
                selected: _specialty == item,
                onTap: () => setState(() => _specialty = item),
              );
            }).toList(),
          ),
          const SizedBox(height: 19),
          const _FieldLabel('Preferred doctor (optional)'),
          const SizedBox(height: 7),
          _Input(
            controller: _doctorController,
            hint: 'e.g. Dr. Prashant Mehta',
            icon: Icons.medical_services_outlined,
          ),
          const SizedBox(height: 17),
          const _FieldLabel('Reason for visit'),
          const SizedBox(height: 7),
          _Input(
            controller: _reasonController,
            hint: 'Describe symptoms, concerns, or what you would like reviewed.',
            maxLines: 4,
          ),
        ],
      ),
    );
  }

  Widget _schedulePage() {
    return _PageBody(
      title: 'When works best?',
      subtitle: 'Pick a preferred day & time — your Care Manager confirms the exact slot.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: List.generate(5, (offset) {
              final date = DateTime.now().add(Duration(days: offset + 1));
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: offset < 4 ? 7 : 0),
                  child: _DateChoice(
                    date: date,
                    selected: _sameDate(_selectedDate, date),
                    onTap: () => setState(() => _selectedDate = date),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 18),
          const _FieldLabel('Time of day'),
          const SizedBox(height: 7),
          Row(
            children: ['Morning', 'Afternoon', 'Evening'].map((item) {
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: item == 'Evening' ? 0 : 7),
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
            children: [
              Expanded(
                child: _TypeChoice(
                  label: 'In-person',
                  icon: Icons.location_on_outlined,
                  selected: _appointmentType == 'In-person',
                  onTap: () => setState(() => _appointmentType = 'In-person'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _TypeChoice(
                  label: 'Online',
                  icon: Icons.videocam_outlined,
                  selected: _appointmentType == 'Online',
                  onTap: () => setState(() => _appointmentType = 'Online'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _reviewPage() {
    return _PageBody(
      title: 'Review request',
      subtitle: 'Confirm the details below.',
      child: Column(
        children: [
          _ReviewRow(
            icon: Icons.person_outline,
            label: 'For',
            value: _selectedMember?.name ?? '—',
          ),
          _ReviewRow(
            icon: Icons.medical_services_outlined,
            label: 'Specialty',
            value: _specialty,
          ),
          _ReviewRow(
            icon: Icons.calendar_today_outlined,
            label: 'Preferred',
            value: '${_dateLabel(_selectedDate)} · $_timeOfDay',
          ),
          _ReviewRow(
            icon: Icons.location_on_outlined,
            label: 'Type',
            value: _appointmentType,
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

class _RequestHeader extends StatelessWidget {
  final int step;
  final VoidCallback onBack;
  final VoidCallback onClose;

  const _RequestHeader({
    required this.step,
    required this.onBack,
    required this.onClose,
  });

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
            children: List.generate(4, (index) {
              return Expanded(
                child: Container(
                  height: 3,
                  margin: EdgeInsets.only(right: index == 3 ? 0 : 4),
                  color: index <= step ? _purple : const Color(0xFFE6E1EF),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _PageBody extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  const _PageBody({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 17, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(color: _text, fontSize: 17, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: const TextStyle(color: _subtle, fontSize: 10),
          ),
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

  const _MemberChoice({
    required this.member,
    required this.selected,
    required this.onTap,
  });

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
            border: Border.all(
              color: selected ? const Color(0xFF9D6BFF) : _border,
              width: selected ? 1.3 : 1,
            ),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: const Color(0xFFF0E8FA),
                child: Text(
                  _initials,
                  style: const TextStyle(color: _purple, fontSize: 10, fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      member.name,
                      style: const TextStyle(color: _text, fontSize: 11, fontWeight: FontWeight.w800),
                    ),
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
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(color: _subtle, fontSize: 9, fontWeight: FontWeight.w700),
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool wide;

  const _ChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.wide = false,
  });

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

  const _Input({
    required this.controller,
    required this.hint,
    this.icon,
    this.maxLines = 1,
  });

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
        border: OutlineInputBorder(borderSide: const BorderSide(color: _border), borderRadius: BorderRadius.circular(9)),
        enabledBorder: OutlineInputBorder(borderSide: const BorderSide(color: _border), borderRadius: BorderRadius.circular(9)),
        focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: _purple), borderRadius: BorderRadius.circular(9)),
      ),
    );
  }
}

class _DateChoice extends StatelessWidget {
  final DateTime date;
  final bool selected;
  final VoidCallback onTap;

  const _DateChoice({
    required this.date,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? _purple : Colors.white,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: selected ? _purple : _border),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _weekday(date),
                style: TextStyle(color: selected ? Colors.white70 : _subtle, fontSize: 8),
              ),
              const SizedBox(height: 3),
              Text(
                '${date.day}',
                style: TextStyle(color: selected ? Colors.white : _text, fontSize: 13, fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeChoice extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _TypeChoice({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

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
              Text(
                label,
                style: TextStyle(color: selected ? _purple : _text, fontSize: 10, fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ReviewRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: _border)),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF9E6CFF), size: 15),
          const SizedBox(width: 10),
          Text(label, style: const TextStyle(color: _subtle, fontSize: 10)),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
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
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 35),
      child: Center(
        child: Text('No family members are available.', style: TextStyle(color: _subtle)),
      ),
    );
  }
}

bool _sameDate(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
String _weekday(DateTime date) => const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][date.weekday - 1];
String _dateValue(DateTime date) => '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
String _dateLabel(DateTime date) => '${_weekday(date)} ${date.day} ${const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][date.month - 1]}';
