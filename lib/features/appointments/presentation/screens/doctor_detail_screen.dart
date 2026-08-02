import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routes/route_names.dart';
import '../provider/doctors_provider.dart';
import 'doctors_screen.dart';

// ── Colours ───────────────────────────────────────────────────────────────────
const _brand   = Color(0xFF2D1B8E);
const _purple  = Color(0xFF5B2EC6);
const _soft    = Color(0xFFEDE9FF);
const _text    = Color(0xFF1A1A2E);
const _sub     = Color(0xFF6B7280);
const _border  = Color(0xFFE9E6F1);
const _bg      = Color(0xFFF8F8FB);

class DoctorDetailScreen extends ConsumerStatefulWidget {
  final String doctorId;
  final Map<String, dynamic>? doctor;

  const DoctorDetailScreen({
    super.key,
    required this.doctorId,
    this.doctor,
  });

  @override
  ConsumerState<DoctorDetailScreen> createState() => _DoctorDetailScreenState();
}

class _DoctorDetailScreenState extends ConsumerState<DoctorDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  static const _tabs = [
    'Professional Info',
    'Contact',
    'Clinic & Affiliations',
    'Services & Fees',
    'Metrics & Operations',
  ];

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: _tabs.length, vsync: this);
    Future.microtask(() {
      ref.read(doctorsProvider.notifier).fetchDoctorDetails(widget.doctorId);
    });
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final docsState = ref.watch(doctorsProvider);
    final detailMap = docsState.doctorDetails[widget.doctorId];
    final mapToUse = detailMap ?? widget.doctor;
    
    if (mapToUse == null && docsState.isLoading) {
      return const Scaffold(
        backgroundColor: _bg,
        body: Center(child: CircularProgressIndicator(color: _purple)),
      );
    }
    if (mapToUse == null && docsState.error != null) {
      return Scaffold(
        backgroundColor: _bg,
        body: Center(child: Text(docsState.error!, style: const TextStyle(color: Colors.red))),
      );
    }
    
    // Safety check if no doctor data exists at all
    if (mapToUse == null) {
      return const Scaffold(
        backgroundColor: _bg,
        body: Center(child: Text('Doctor not found')),
      );
    }

    final d = Doctor.fromJson(mapToUse);
    final isLoading = docsState.isLoading;
    final error = docsState.error;

    return Scaffold(
      backgroundColor: _bg,
      body: Column(
        children: [
          // ── Header (sliver-style) ────────────────────────────────────────
          _Header(doctor: d),

          // ── Tab bar ───────────────────────────────────────────────────────
          Container(
            color: Colors.white,
            child: TabBar(
              controller: _tab,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              labelColor: _purple,
              unselectedLabelColor: _sub,
              indicatorColor: _purple,
              indicatorWeight: 2.5,
              labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              unselectedLabelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              tabs: _tabs.map((t) => Tab(text: t)).toList(),
            ),
          ),
          const Divider(height: 1, color: _border),

          // ── Tab body ──────────────────────────────────────────────────────
          if (error != null && detailMap == null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              color: const Color(0xFFFFF3CD),
              child: Row(
                children: [
                  const Icon(Icons.info_outline, size: 14, color: Color(0xFF92400E)),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'Showing cached data — some fields may be incomplete.',
                      style: TextStyle(color: Color(0xFF92400E), fontSize: 10),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: isLoading && detailMap == null
                ? const Center(child: CircularProgressIndicator(color: _purple))
                : TabBarView(
                    controller: _tab,
                    children: [
                      _ProfessionalTab(d: d),
                      _ContactTab(d: d),
                      _ClinicTab(d: d),
                      _ServicesTab(d: d),
                      _MetricsTab(d: d),
                    ],
                  ),
          ),

          // ── Sticky CTA ───────────────────────────────────────────────────
          _BottomCta(doctor: d),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Header
// ─────────────────────────────────────────────────────────────────────────────
class _Header extends StatelessWidget {
  final Doctor doctor;
  const _Header({required this.doctor});

  @override
  Widget build(BuildContext context) {
    final statusLabel = (doctor.status ?? 'active').toLowerCase();
    final isActive = statusLabel == 'active' || statusLabel.isEmpty;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2D1B8E), Color(0xFF5B2EC6)],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // back row
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 17, color: Colors.white),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  ),
                  const Spacer(),
                  const Text(
                    'Doctor Profile',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const Spacer(),
                  const SizedBox(width: 32),
                ],
              ),
              const SizedBox(height: 12),
              // doctor row
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // avatar
                  Container(
                    width: 72,
                    height: 72,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD4C8FF),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.35), width: 2),
                    ),
                    child: (doctor.profilePhoto != null && doctor.profilePhoto!.isNotEmpty)
                        ? Image.network(
                            doctor.profilePhoto!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _avatarFallback(doctor),
                          )
                        : _avatarFallback(doctor),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                doctor.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  height: 1.2,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: isActive
                                    ? const Color(0xFF34D399).withValues(alpha: 0.25)
                                    : const Color(0xFFFBBF24).withValues(alpha: 0.25),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isActive ? const Color(0xFF34D399) : const Color(0xFFFBBF24),
                                  width: 0.8,
                                ),
                              ),
                              child: Text(
                                statusLabel.isEmpty ? 'active' : statusLabel,
                                style: TextStyle(
                                  color: isActive ? const Color(0xFF6EE7B7) : const Color(0xFFFDE68A),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          doctor.specialty,
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                        const SizedBox(height: 6),
                        if (doctor.email != null || doctor.mobile != null)
                          Text(
                            [doctor.email, doctor.mobile].where((v) => v != null && v.isNotEmpty).join('  |  '),
                            style: const TextStyle(color: Colors.white54, fontSize: 10),
                          ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            _HeaderStat(Icons.star_rounded, '${doctor.rating}', 'Rating', const Color(0xFFFBBF24)),
                            const SizedBox(width: 10),
                            _HeaderStat(Icons.rate_review_outlined, '${doctor.reviews}', 'Reviews', Colors.white70),
                            const SizedBox(width: 10),
                            _HeaderStat(Icons.access_time_outlined,
                                doctor.experience.replaceAll('+ yrs exp', '+').replaceAll(' yrs exp', ''),
                                'Exp', Colors.white70),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _avatarFallback(Doctor d) {
    final initials = d.name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).map((p) => p[0]).take(2).join().toUpperCase();
    return Center(
      child: Text(
        initials,
        style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800),
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color iconColor;
  const _HeaderStat(this.icon, this.value, this.label, this.iconColor);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 12),
          const SizedBox(width: 4),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
              Text(label, style: const TextStyle(color: Colors.white54, fontSize: 9)),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Tab 1 – Professional Info
// ─────────────────────────────────────────────────────────────────────────────
class _ProfessionalTab extends StatelessWidget {
  final Doctor d;
  const _ProfessionalTab({required this.d});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Card(
          title: 'Basic Details',
          rows: [
            _Row('First Name', d.fName),
            _Row('Last Name', d.lName),
            _Row('Title', d.title),
            _Row('Gender', d.gender),
            _Row('Date of Birth', d.dob),
            _Row('Nationality', d.nationality),
            _Row('Experience', d.experience == 'Experience unavailable' ? null : d.experience),
          ],
        ),
        const SizedBox(height: 14),
        _Card(
          title: 'Registration & Verification',
          rows: [
            _Row('Medical Reg No.', d.medicalRegistrationNo),
            _Row('Issuing Council', d.issuingCouncil),
            _Row('NMC Reg No.', d.nmcRegistrationNo),
            _Row('Valid Till', d.registrationValidTill),
            _Row('Status', d.verificationStatus),
          ],
        ),
        const SizedBox(height: 14),
        _Card(
          title: 'Specialty & Expertise',
          rows: [
            _Row('Primary Qualification', d.primaryQualification),
            _Row('Super Specialty', d.superSpecialty),
            if (d.specialties.isNotEmpty) _Row('Specialties', d.specialties.join(', ')),
            if (d.expertiseTags.isNotEmpty) _Row('Expertise Tags', d.expertiseTags.join(', ')),
            _Row('Procedures', d.proceduresPerformed),
            _Row('Surgery Types', d.surgeryTypes),
            _Row('Clinical Interests', d.clinicalInterests),
          ],
        ),
        if (d.bio != null || d.detailedProfile != null) ...[
          const SizedBox(height: 14),
          _Card(
            title: 'Biography',
            rows: [
              _Row('Short Bio', d.bio, multiLine: true),
              _Row('Detailed Profile', d.detailedProfile, multiLine: true),
            ],
          ),
        ],
        const SizedBox(height: 80),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Tab 2 – Contact
// ─────────────────────────────────────────────────────────────────────────────
class _ContactTab extends StatelessWidget {
  final Doctor d;
  const _ContactTab({required this.d});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Card(
          title: 'Contact Information',
          rows: [
            _Row('Email', d.email, icon: Icons.email_outlined),
            _Row('Mobile', d.mobile, icon: Icons.phone_outlined),
            _Row('WhatsApp', d.whatsapp, icon: Icons.chat_outlined),
            _Row('Preferred Contact', d.preferredContact),
            _Row('Zoom ID', d.zoomId, icon: Icons.videocam_outlined),
          ],
        ),
        const SizedBox(height: 14),
        _Card(
          title: 'Secretary / Desk',
          rows: [
            _Row('Secretary Name', d.secretaryName),
            _Row('Secretary Mobile', d.secretaryMobile),
            _Row('Secretary WhatsApp', d.secretaryWhatsapp),
            _Row('Secretary Email', d.secretaryEmail),
          ],
        ),
        const SizedBox(height: 80),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Tab 3 – Clinic & Affiliations
// ─────────────────────────────────────────────────────────────────────────────
class _ClinicTab extends StatelessWidget {
  final Doctor d;
  const _ClinicTab({required this.d});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Card(
          title: 'Primary Clinic Details',
          rows: [
            _Row('Clinic Name', d.clinicName),
            _Row('Address', d.clinicAddress),
            _Row('Country', d.clinicCountry),
            _Row('City', d.clinicCity),
            _Row('State', d.clinicState),
            _Row('Pin Code', d.clinicPinCode),
            _Row('Landmark', d.clinicLandmark),
            _Row('Consultation Hours', d.clinicConsultationHours),
            _Row('Break Hours', d.clinicBreakHours),
            _Row('Google Maps', d.clinicGoogleMapsLink),
          ],
        ),
        const SizedBox(height: 14),
        _SectionHeader('Hospital Affiliations'),
        const SizedBox(height: 8),
        if (d.affiliations.isEmpty)
          const _EmptyCard('No affiliations recorded.')
        else
          ...d.affiliations.asMap().entries.map((entry) {
            final a = entry.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _AffiliationCard(data: a),
            );
          }),
        const SizedBox(height: 80),
      ],
    );
  }
}

class _AffiliationCard extends StatelessWidget {
  final Map<String, dynamic> data;
  const _AffiliationCard({required this.data});

  String _s(String key) => (data[key] ?? '').toString().trim();
  bool _b(String key) => data[key] == true;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 6, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_s('hospital_name').isNotEmpty)
            Text(
              _s('hospital_name'),
              style: const TextStyle(color: _text, fontSize: 13, fontWeight: FontWeight.w800),
            ),
          if (_s('department').isNotEmpty || _s('designation').isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                [_s('designation'), _s('department')].where((v) => v.isNotEmpty).join(' · '),
                style: const TextStyle(color: _purple, fontSize: 11),
              ),
            ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: _border),
          const SizedBox(height: 10),
          Wrap(
            spacing: 20,
            runSpacing: 8,
            children: [
              if (_s('city').isNotEmpty) _AffRow(Icons.location_on_outlined, _s('city')),
              if (_s('opd_location').isNotEmpty) _AffRow(Icons.room_outlined, _s('opd_location')),
              if (_s('visiting_days').isNotEmpty) _AffRow(Icons.calendar_today_outlined, _s('visiting_days')),
              if (_s('visiting_hours').isNotEmpty) _AffRow(Icons.access_time_outlined, _s('visiting_hours')),
            ],
          ),
          if (_b('admission_rights') || _b('is_primary')) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                if (_b('is_primary'))
                  _Chip('Primary', const Color(0xFF6D28D9), const Color(0xFFEDE9FF)),
                if (_b('is_primary') && _b('admission_rights')) const SizedBox(width: 6),
                if (_b('admission_rights'))
                  _Chip('Admission Rights', const Color(0xFF065F46), const Color(0xFFD1FAE5)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _AffRow extends StatelessWidget {
  final IconData icon;
  final String text;
  const _AffRow(this.icon, this.text);
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: _sub),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(color: _sub, fontSize: 11)),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final Color fg;
  final Color bg;
  const _Chip(this.label, this.fg, this.bg);
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.w700)),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Tab 4 – Services & Fees
// ─────────────────────────────────────────────────────────────────────────────
class _ServicesTab extends StatelessWidget {
  final Doctor d;
  const _ServicesTab({required this.d});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Card(
          title: 'Consultation Modes & Fees',
          child: Column(
            children: [
              _ConsultRow('In-Person', d.inPersonConsultation, d.inPersonFee),
              _ConsultRow('Online', d.onlineConsultation, d.onlineFee),
              _ConsultRow('Phone Follow-up', d.phoneFollowUp, d.phoneFollowUpFee),
              _ConsultRow('Home Visit', d.homeVisit, d.homeVisitFee),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _Card(
          title: 'Additional Services',
          rows: [
            _BoolRow('Emergency Consultation', d.emergencyConsultation),
            _BoolRow('Second Opinion', d.secondOpinion),
            _BoolRow('International Consultation', d.internationalConsultation),
          ],
        ),
        const SizedBox(height: 14),
        _Card(
          title: 'Appointment Details',
          rows: [
            _Row('Duration (New Patient)', d.durationNewPatient),
            _Row('Duration (Follow-up)', d.durationFollowUp),
            _Row('Buffer Time', d.appointmentBufferTime),
            _Row('Service Radius', d.serviceRadius),
            _Row('Home Visit Charges', d.homeVisitCharges),
            if (d.homeHealthcareServices.isNotEmpty)
              _Row('Home Healthcare Services', d.homeHealthcareServices.join(', ')),
            if (d.digitalHealthWillingness.isNotEmpty)
              _Row('Digital Health Willingness', d.digitalHealthWillingness.join(', ')),
          ],
        ),
        const SizedBox(height: 80),
      ],
    );
  }
}

class _ConsultRow extends StatelessWidget {
  final String label;
  final bool enabled;
  final double? fee;
  const _ConsultRow(this.label, this.enabled, this.fee);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: enabled ? _soft : const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              enabled ? Icons.check_circle_outline : Icons.cancel_outlined,
              color: enabled ? _purple : const Color(0xFFD1D5DB),
              size: 16,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: enabled ? _text : _sub,
                fontSize: 12,
                fontWeight: enabled ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
          if (enabled && fee != null)
            Text(
              '₹${fee!.toStringAsFixed(0)}',
              style: const TextStyle(color: _purple, fontSize: 12, fontWeight: FontWeight.w700),
            )
          else if (!enabled)
            const Text('Not available', style: TextStyle(color: Color(0xFFD1D5DB), fontSize: 11)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Tab 5 – Metrics & Operations
// ─────────────────────────────────────────────────────────────────────────────
class _MetricsTab extends StatelessWidget {
  final Doctor d;
  const _MetricsTab({required this.d});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Card(
          title: 'Internal Operations',
          rows: [
            _Row('HundredPlus Status', d.hundredPlusStatus),
            _Row('Doctor Category', d.doctorCategory),
            _Row('Preferred Contact', d.preferredContact),
            _Row('Preferred Communication', d.preferredCommunication),
            _Row('EMR System', d.emrSystemUsed),
            _BoolRow('API Integration Available', d.apiIntegrationAvailable),
            _BoolRow('Fast Track Available', d.fastTrackAvailability),
            _BoolRow('Emergency Available', d.emergencyAvailability),
          ],
        ),
        const SizedBox(height: 14),
        _Card(
          title: 'Performance Metrics',
          rows: [
            _Row('Satisfaction Score', d.patientSatisfactionScore),
            _Row('Response Time', d.responseTime),
            _Row('Appointment Acceptance Rate', d.appointmentAcceptanceRate),
            _Row('Home Visit Acceptance', d.homeVisitAcceptanceRate),
            _Row('Emergency Response Rating', d.emergencyResponseRating),
          ],
        ),
        if (d.conciergeTeamFeedback != null) ...[
          const SizedBox(height: 14),
          _Card(
            title: 'Concierge Feedback',
            rows: [_Row('Feedback', d.conciergeTeamFeedback, multiLine: true)],
          ),
        ],
        const SizedBox(height: 80),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared small widgets
// ─────────────────────────────────────────────────────────────────────────────

/// A card with either a list of row widgets or a custom child.
class _Card extends StatelessWidget {
  final String title;
  final List<Widget>? rows;
  final Widget? child;

  const _Card({required this.title, this.rows, this.child});

  @override
  Widget build(BuildContext context) {
    final content = child ?? Column(children: rows ?? []);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: _text, fontSize: 13, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          content,
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);
  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(color: _text, fontSize: 13, fontWeight: FontWeight.w800));
  }
}

class _EmptyCard extends StatelessWidget {
  final String message;
  const _EmptyCard(this.message);
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      child: Text(message, style: const TextStyle(color: _sub, fontSize: 12, fontStyle: FontStyle.italic)),
    );
  }
}

/// A single label → value row.  Shows "Not specified" in grey when null/empty.
class _Row extends StatelessWidget {
  final String label;
  final String? value;
  final bool multiLine;
  final IconData? icon;

  const _Row(this.label, this.value, {this.multiLine = false, this.icon});

  @override
  Widget build(BuildContext context) {
    final hasValue = value != null && value!.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: multiLine ? CrossAxisAlignment.start : CrossAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: _purple),
                const SizedBox(width: 6),
              ],
              Expanded(
                flex: 4,
                child: Text(
                  label,
                  style: const TextStyle(color: _sub, fontSize: 11, fontWeight: FontWeight.w500),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 5,
                child: Text(
                  hasValue ? value! : 'Not specified',
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    color: hasValue ? _text : const Color(0xFFD1D5DB),
                    fontSize: 11,
                    fontWeight: hasValue ? FontWeight.w600 : FontWeight.w400,
                    fontStyle: hasValue ? FontStyle.normal : FontStyle.italic,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: _border),
        ],
      ),
    );
  }
}

/// A Yes / No boolean row.
class _BoolRow extends StatelessWidget {
  final String label;
  final bool value;

  const _BoolRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                flex: 5,
                child: Text(label, style: const TextStyle(color: _sub, fontSize: 11, fontWeight: FontWeight.w500)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: value ? const Color(0xFFD1FAE5) : const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  value ? 'Yes' : 'No',
                  style: TextStyle(
                    color: value ? const Color(0xFF065F46) : _sub,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: _border),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Bottom CTA
// ─────────────────────────────────────────────────────────────────────────────
class _BottomCta extends StatelessWidget {
  final Doctor doctor;
  const _BottomCta({required this.doctor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: _border)),
      ),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: () {
            context.pushNamed(
              RouteNames.doctorAppointmentRequest,
              extra: doctor.toJson(),
            );
          },
          icon: const Icon(Icons.calendar_month_outlined, size: 16, color: Colors.white),
          label: const Text(
            'Request Appointment',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: _brand,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 0,
          ),
        ),
      ),
    );
  }
}
