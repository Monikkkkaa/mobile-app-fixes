import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/routes/route_names.dart';
import '../../../profile/presentation/provider/user_provider.dart';
import '../../../../core/utils/error_handler.dart';

const _brand = Color(0xFF4B1FBF);

class _PageDef {
  final String title;
  final String subtitle;
  final List<_FieldDef> fields;

  const _PageDef({
    required this.title,
    required this.subtitle,
    required this.fields,
  });
}

enum _FieldKind { text, link, dropdown, multiSelect, radio, medication, linkList, json }

class _FieldDef {
  final String key;
  final _FieldKind kind;
  final bool readOnly;
  final List<String> options;

  const _FieldDef(
    this.key, {
    this.kind = _FieldKind.text,
    this.readOnly = false,
    this.options = const [],
  });
}

class CompleteProfileScreen extends ConsumerStatefulWidget {
  const CompleteProfileScreen({super.key});

  @override
  ConsumerState<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends ConsumerState<CompleteProfileScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  bool _loading = false;
  bool _fetching = true;
  String? _error;

  Map<String, dynamic> _profile = {};

  static const _readOnlyKeys = {
    'id',
    'roles',
    'invitation_status',
    'status',
    'create_by',
    'created_at',
    'parent_user_id',
    'children_count',
    'children',
    'full_name',
  };

  static const _nestedObjectKeys = {
    'primaryEmergencyContact',
    'secondaryEmergencyContact',
    'familyDoctor',
    'healthInsurance',
    'lifestyle',
    'seniorCareAssessment',
  };

  static const _pages = [
    _PageDef(
      title: 'Overview',
      subtitle: 'Your account summary and profile photo.',
      fields: [
        _FieldDef('profile_photo', kind: _FieldKind.link),
        _FieldDef('id', readOnly: true),
        _FieldDef('f_name'),
        _FieldDef('l_name'),
        _FieldDef('email'),
        _FieldDef('mobile'),
        _FieldDef('alternate_mobile'),
        _FieldDef('roles', readOnly: true),
        _FieldDef('invitation_status', readOnly: true),
        _FieldDef('status', readOnly: true),
        _FieldDef('children_count', readOnly: true),
        _FieldDef('parent_user_id', readOnly: true),
        _FieldDef('create_by', readOnly: true),
        _FieldDef('created_at', readOnly: true),
      ],
    ),
    _PageDef(
      title: 'Personal Information',
      subtitle: 'Basic identity and demographic details.',
      fields: [
        _FieldDef('dob'),
        _FieldDef('gender', kind: _FieldKind.dropdown, options: ['Male', 'Female']),
        _FieldDef('blood_group', kind: _FieldKind.dropdown, options: ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-']),
        _FieldDef('marital_status', kind: _FieldKind.dropdown, options: ['Single', 'Married', 'Divorced', 'Widowed']),
        _FieldDef('nationality', kind: _FieldKind.dropdown, options: ['Indian', 'NRI', 'Other']),
        _FieldDef('aadhaar'),
        _FieldDef('aadhaar_file_url', kind: _FieldKind.link),
        _FieldDef('aadhaar_file_back_url', kind: _FieldKind.link),
        _FieldDef('occupation'),
        _FieldDef('preferred_language', kind: _FieldKind.multiSelect, options: ['English', 'Hindi', 'Gujarati', 'Marathi', 'Bengali']),
        _FieldDef('organDonorStatus', kind: _FieldKind.radio, options: ['Yes', 'No', 'Not Sure']),
      ],
    ),
    _PageDef(
      title: 'Contact & Location',
      subtitle: 'How we reach you and where you live.',
      fields: [
        _FieldDef('communication_method', kind: _FieldKind.multiSelect, options: ['Call', 'WhatsApp', 'Email', 'SMS']),
        _FieldDef('address'),
        _FieldDef('off_address'),
        _FieldDef('city', kind: _FieldKind.dropdown, options: ['Ahmedabad', 'Bengaluru', 'Chennai', 'Delhi', 'Hyderabad', 'Kolkata', 'Mumbai', 'Pune', 'Other']),
        _FieldDef('state', kind: _FieldKind.dropdown, options: ['Gujarat', 'Karnataka', 'Maharashtra', 'Delhi', 'Tamil Nadu', 'Telangana', 'West Bengal', 'Other']),
        _FieldDef('pin_code'),
        _FieldDef('country', kind: _FieldKind.dropdown, options: ['India', 'Other']),
        _FieldDef('emergency_contact_status'),
      ],
    ),
    _PageDef(
      title: 'Emergency Contacts',
      subtitle: 'People to call in an emergency.',
      fields: [
        _FieldDef('primaryEmergencyContact.name'),
        _FieldDef('primaryEmergencyContact.relationship', kind: _FieldKind.dropdown, options: ['Father', 'Mother', 'Spouse', 'Son', 'Daughter', 'Brother', 'Sister', 'Friend', 'Other']),
        _FieldDef('primaryEmergencyContact.mobile'),
        _FieldDef('primaryEmergencyContact.alternateMobile'),
        _FieldDef('primaryEmergencyContact.email'),
        _FieldDef('secondaryEmergencyContact.name'),
        _FieldDef('secondaryEmergencyContact.relationship', kind: _FieldKind.dropdown, options: ['Father', 'Mother', 'Spouse', 'Son', 'Daughter', 'Brother', 'Sister', 'Friend', 'Other']),
        _FieldDef('secondaryEmergencyContact.mobile'),
        _FieldDef('secondaryEmergencyContact.alternateMobile'),
        _FieldDef('secondaryEmergencyContact.email'),
        _FieldDef('preferredHospital'),
        _FieldDef('preferredFamilyMemberToNotify'),
      ],
    ),
    _PageDef(
      title: 'Health Conditions',
      subtitle: 'Medical history, allergies, and conditions.',
      fields: [
        _FieldDef('health_conditions', kind: _FieldKind.multiSelect, options: ['Diabetes', 'Hypertension', 'Cardiac Disease', 'Stroke', 'Kidney Disease', 'Asthma', 'COPD', 'Cancer', 'Arthritis', 'Osteoporosis', 'Parkinson\'s Disease', 'Alzheimer\'s / Dementia', 'Thyroid Disorder', 'Mental Health Conditions', 'Other']),
        _FieldDef('yearDiagnosed', kind: _FieldKind.dropdown, options: ['2026', '2025', '2024', '2023', '2022', '2021', '2020', '2015-2019', '2010-2014', 'Before 2010']),
        _FieldDef('treatingDoctor'),
        _FieldDef('currentStatus', kind: _FieldKind.dropdown, options: ['Active', 'Controlled', 'Resolved', 'Under Treatment', 'Monitoring', 'Recurring', 'Other']),
        _FieldDef('knownDrugAllergies'),
        _FieldDef('foodAllergies'),
        _FieldDef('environmentalAllergies'),
        _FieldDef('adverseDrugReactions'),
        _FieldDef('medicalConditions', kind: _FieldKind.json),
        _FieldDef('surgicalHistory', kind: _FieldKind.json),
        _FieldDef('hospitalizationHistory', kind: _FieldKind.json),
      ],
    ),
    _PageDef(
      title: 'Medications & Doctors',
      subtitle: 'Current medications and care team.',
      fields: [
        _FieldDef('medications', kind: _FieldKind.medication),
        _FieldDef('familyDoctor.id'),
        _FieldDef('familyDoctor.name'),
        _FieldDef('familyDoctor.hospital'),
        _FieldDef('familyDoctor.mobile'),
        _FieldDef('familyDoctor.email'),
        _FieldDef('familyDoctor.specialty', kind: _FieldKind.dropdown, options: ['Cardiologist', 'Diabetologist', 'Neurologist', 'Oncologist', 'Orthopedic', 'Other']),
        _FieldDef('treatingSpecialists', kind: _FieldKind.multiSelect, options: ['Cardiologist', 'Diabetologist', 'Neurologist', 'Oncologist', 'Orthopedic', 'Other']),
      ],
    ),
    _PageDef(
      title: 'Insurance',
      subtitle: 'Coverage details and policy documents.',
      fields: [
        _FieldDef('healthInsurance.company'),
        _FieldDef('healthInsurance.policyNumber'),
        _FieldDef('healthInsurance.sumInsured'),
        _FieldDef('healthInsurance.coverageType'),
        _FieldDef('healthInsurance.expiryDate'),
        _FieldDef('corporateInsurance'),
        _FieldDef('internationalInsurance'),
        _FieldDef('preferredNetworks', kind: _FieldKind.json),
        _FieldDef('policyDocuments', kind: _FieldKind.linkList),
        _FieldDef('tpaCard', kind: _FieldKind.link),
      ],
    ),
    _PageDef(
      title: 'Lifestyle',
      subtitle: 'Daily habits and wellness preferences.',
      fields: [
        _FieldDef('lifestyle.height'),
        _FieldDef('lifestyle.weight'),
        _FieldDef('lifestyle.bmi'),
        _FieldDef('lifestyle.smokingStatus', kind: _FieldKind.dropdown, options: ['Non-Smoker', 'Occasional', 'Regular Smoker', 'Former Smoker']),
        _FieldDef('lifestyle.alcoholConsumption', kind: _FieldKind.dropdown, options: ['Non-Drinker', 'Occasional', 'Regular Drinker']),
        _FieldDef('lifestyle.sleepHours'),
        _FieldDef('lifestyle.exerciseFrequency', kind: _FieldKind.dropdown, options: ['Rarely/Never', '1-2 times/week', '3-4 times/week', '5+ times/week']),
        _FieldDef('lifestyle.nutrition', kind: _FieldKind.radio, options: ['Vegetarian', 'Eggetarian', 'Non-Vegetarian', 'Vegan']),
        _FieldDef('lifestyle.specialDiets'),
        _FieldDef('lifestyle.wellnessInterests', kind: _FieldKind.multiSelect, options: ['Yoga', 'Meditation', 'Fitness Coaching', 'Weight Management', 'Healthy Aging Programs', 'Other']),
      ],
    ),
    _PageDef(
      title: 'Senior Care',
      subtitle: 'Mobility, support, and daily living assessment.',
      fields: [
        _FieldDef('seniorCareAssessment.independentLivingStatus', kind: _FieldKind.dropdown, options: ['Fully Independent', 'Needs Some Assistance', 'Dependent']),
        _FieldDef('seniorCareAssessment.mobilityStatus', kind: _FieldKind.dropdown, options: ['Walks Independently', 'Uses Cane/Walker', 'Wheelchair Bound', 'Bedbound']),
        _FieldDef('seniorCareAssessment.fallHistory', kind: _FieldKind.dropdown, options: ['None', '1-2 times', '3+ times']),
        _FieldDef('seniorCareAssessment.walkingAidUsage'),
        _FieldDef('seniorCareAssessment.hearingDifficulty', kind: _FieldKind.dropdown, options: ['None', 'Mild', 'Uses Hearing Aid', 'Severe']),
        _FieldDef('seniorCareAssessment.visionDifficulty', kind: _FieldKind.dropdown, options: ['None', 'Uses Glasses/Contacts', 'Severe/Blind']),
        _FieldDef('seniorCareAssessment.memoryConcerns'),
        _FieldDef('seniorCareAssessment.dementiaDiagnosis', kind: _FieldKind.radio, options: ['Yes', 'No']),
        _FieldDef('seniorCareAssessment.caregiverSupport'),
        _FieldDef('seniorCareAssessment.nursingSupport'),
        _FieldDef('seniorCareAssessment.physiotherapy'),
        _FieldDef('seniorCareAssessment.attendantServices'),
        _FieldDef('seniorCareAssessment.medicalEquipment'),
      ],
    ),
    _PageDef(
      title: 'Medical Reports',
      subtitle: 'Lab results, imaging, and clinical records.',
      fields: [
        _FieldDef('bloodTests', kind: _FieldKind.json),
        _FieldDef('healthCheckups', kind: _FieldKind.json),
        _FieldDef('specializedLabReports', kind: _FieldKind.json),
        _FieldDef('xRays', kind: _FieldKind.json),
        _FieldDef('ctScans', kind: _FieldKind.json),
        _FieldDef('mri', kind: _FieldKind.json),
        _FieldDef('petScans', kind: _FieldKind.json),
        _FieldDef('ultrasound', kind: _FieldKind.json),
        _FieldDef('prescriptions', kind: _FieldKind.json),
        _FieldDef('dischargeSummaries', kind: _FieldKind.json),
        _FieldDef('surgeryReports', kind: _FieldKind.json),
        _FieldDef('vaccinationRecords', kind: _FieldKind.json),
        _FieldDef('diabetesRecords', kind: _FieldKind.json),
        _FieldDef('bpLogs', kind: _FieldKind.json),
        _FieldDef('cardiacReports', kind: _FieldKind.json),
        _FieldDef('cancerTreatmentRecords', kind: _FieldKind.json),
      ],
    ),
    _PageDef(
      title: 'Devices',
      subtitle: 'Digital health records, wearables, and home health devices.',
      fields: [
        _FieldDef('medicalRecordsVault'),
        _FieldDef('wearableDevices', kind: _FieldKind.multiSelect, options: ['Apple Watch', 'Fitbit', 'Garmin', 'Samsung Watch', 'Other']),
        _FieldDef('homeDevices', kind: _FieldKind.multiSelect, options: ['BP Monitor', 'Glucometer', 'Pulse Oximeter', 'ECG Device', 'Weight Scale', 'Other']),
      ],
    ),
    _PageDef(
      title: 'Secondary Member',
      subtitle: 'Add or link a family member under this profile.',
      fields: [
        _FieldDef('relationshipToPrimaryMember', kind: _FieldKind.dropdown, options: ['Spouse', 'Son', 'Daughter', 'Father', 'Mother', 'Brother', 'Sister', 'Other']),
        _FieldDef('add_under', kind: _FieldKind.dropdown, options: ['Primary Profile', 'Family Plan', 'Care Plan', 'Other']),
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _fetching = true;
      _error = null;
    });
    try {
      await ref.read(userProvider.notifier).fetchProfile();
      final profile = ref.read(userProvider).profile;
      if (profile == null) throw Exception('Failed to load profile');
      if (!mounted) return;
      setState(() {
        _profile = _normalizeProfile(Map<String, dynamic>.from(profile));
        _fetching = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ErrorHandler.getMessage(e);
        _fetching = false;
      });
    }
  }

  Map<String, dynamic> _normalizeProfile(Map<String, dynamic> profile) {
    for (final key in _nestedObjectKeys) {
      final value = profile[key];
      if (value == null) {
        profile[key] = <String, dynamic>{};
      } else if (value is Map) {
        profile[key] = Map<String, dynamic>.from(value);
      }
    }
    if (profile['medications'] == null) {
      profile['medications'] = <dynamic>[];
    }
    if (profile['policyDocuments'] == null) {
      profile['policyDocuments'] = <dynamic>[];
    }
    return profile;
  }

  Future<void> _saveAndNext() async {
    FocusScope.of(context).unfocus();
    final isLast = _currentPage == _pages.length - 1;
    if (!isLast) {
      _goToPage(_currentPage + 1);
      return;
    }
    
    final payload = Map<String, dynamic>.from(_profile);
    for (final key in _readOnlyKeys) {
      payload.remove(key);
    }
    
    final success = await ref.read(userProvider.notifier).updateProfile(payload);
    if (!mounted) return;
    
    if (success) {
      context.go(RouteNames.welcome);
    } else {
      final error = ref.read(userProvider).error;
      setState(() => _error = error ?? 'An error occurred.');
    }
  }

  void _skip() {
    context.go(RouteNames.welcome);
  }

  void _goToPage(int page) {
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  String _resolveUrl(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    final value = raw.trim();
    if (value.startsWith('http://') || value.startsWith('https://')) return value;
    final baseUrl = dotenv.env['API_BASE_URL'] ?? ApiEndpoints.baseUrl;
    return '$baseUrl$value';
  }

  String _formatLabel(String key) {
    const customLabels = {
      'f_name': 'First Name',
      'l_name': 'Last Name',
      'aadhaar': 'Aadhaar / Passport Number',
      'address': 'Residential Address',
      'off_address': 'Office Address',
      'pin_code': 'PIN Code',
      'primaryEmergencyContact.name': 'Primary Emergency Contact Name',
      'primaryEmergencyContact.relationship': 'Primary Emergency Contact Relationship',
      'primaryEmergencyContact.mobile': 'Primary Emergency Contact Mobile Number',
      'primaryEmergencyContact.alternateMobile': 'Primary Emergency Contact Alternate Number',
      'primaryEmergencyContact.email': 'Primary Emergency Contact Email',
      'secondaryEmergencyContact.name': 'Secondary Emergency Contact Name',
      'secondaryEmergencyContact.relationship': 'Secondary Emergency Contact Relationship',
      'secondaryEmergencyContact.mobile': 'Secondary Emergency Contact Mobile Number',
      'secondaryEmergencyContact.alternateMobile': 'Secondary Emergency Contact Alternate Number',
      'secondaryEmergencyContact.email': 'Secondary Emergency Contact Email',
      'health_conditions': 'Existing Medical Conditions',
      'yearDiagnosed': 'Year Diagnosed',
      'treatingDoctor': 'Treating Doctor',
      'knownDrugAllergies': 'Known Drug Allergies',
      'familyDoctor.name': 'Family Doctor Name',
      'familyDoctor.hospital': 'Clinic / Hospital Name',
      'familyDoctor.mobile': 'Doctor Mobile Number',
      'familyDoctor.email': 'Doctor Email',
      'familyDoctor.specialty': 'Doctor Specialty',
      'preferredNetworks': 'Preferred Healthcare Network',
      'healthInsurance.company': 'Insurance Company',
      'healthInsurance.policyNumber': 'Policy Number',
      'healthInsurance.sumInsured': 'Sum Insured',
      'healthInsurance.coverageType': 'Coverage Type',
      'healthInsurance.expiryDate': 'Expiry Date',
      'corporateInsurance': 'Corporate Insurance Details',
      'internationalInsurance': 'International Insurance Details',
      'policyDocuments': 'Insurance Documents',
      'medicalRecordsVault': 'Medical Records Vault',
      'relationshipToPrimaryMember': 'Relationship to Primary Member',
      'add_under': 'Add Under Profile',
    };
    final customLabel = customLabels[key];
    if (customLabel != null) return customLabel;
    if (key.contains('.')) {
      final parts = key.split('.');
      return _formatLabel(parts.last);
    }
    final spaced = key
        .replaceAll('_', ' ')
        .replaceAllMapped(RegExp(r'([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}');
    return spaced.split(' ').map((word) {
      if (word.isEmpty) return word;
      final lower = word.toLowerCase();
      if (lower == 'id') return 'ID';
      if (lower == 'dob') return 'Date of Birth';
      if (lower == 'bmi') return 'BMI';
      if (lower == 'tpa') return 'TPA';
      return '${word[0].toUpperCase()}${word.substring(1)}';
    }).join(' ');
  }

  dynamic _getValue(String key) {
    if (!key.contains('.')) return _profile[key];
    final parts = key.split('.');
    final parent = _profile[parts[0]];
    if (parent is Map) return parent[parts[1]];
    return null;
  }

  String _getValueAsString(String key) {
    final val = _getValue(key);
    if (val == null) return '';
    if (val is List) return val.map((e) => e.toString()).join(', ');
    if (val is Map) return val.entries.map((e) => '${e.key}: ${e.value}').join('; ');
    return val.toString();
  }

  List<String> _getValueAsList(String key) {
    final val = _getValue(key);
    if (val is List) return val.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    if (val == null || val.toString().trim().isEmpty) return [];
    return val
        .toString()
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  void _setValue(String key, dynamic value) {
    setState(() {
      if (!key.contains('.')) {
        _profile[key] = value;
        return;
      }
      final parts = key.split('.');
      final parentKey = parts[0];
      final childKey = parts[1];
      if (_profile[parentKey] is! Map) {
        _profile[parentKey] = <String, dynamic>{};
      }
      (_profile[parentKey] as Map<String, dynamic>)[childKey] = value;
    });
  }

  void _setValueFromString(String key, String value, _FieldKind kind) {
    switch (kind) {
      case _FieldKind.multiSelect:
        _setValue(
          key,
          value.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
        );
      case _FieldKind.json:
        _setValue(key, value.trim().isEmpty ? null : value.trim());
      default:
        _setValue(key, value);
    }
  }

  List<Map<String, dynamic>> _medications() {
    final raw = _profile['medications'];
    if (raw is! List) return [];
    return raw.map((e) {
      if (e is Map<String, dynamic>) return Map<String, dynamic>.from(e);
      if (e is Map) return Map<String, dynamic>.from(e);
      return <String, dynamic>{};
    }).toList();
  }

  void _updateMedications(List<Map<String, dynamic>> meds) {
    setState(() => _profile['medications'] = meds);
  }

  List<String> _linkList(String key) {
    final raw = _getValue(key);
    if (raw is! List) return [];
    return raw.map((e) => e.toString()).toList();
  }

  void _updateLinkList(String key, List<String> links) {
    _setValue(key, links);
  }

  @override
  Widget build(BuildContext context) {
    final page = _pages[_currentPage];
    return Scaffold(
      backgroundColor: const Color(0xFFF5F4FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.chevron_left, color: Color(0xFF1A1A2E)),
          onPressed: () {
            if (_currentPage > 0) {
              _goToPage(_currentPage - 1);
            } else {
              Navigator.maybePop(context);
            }
          },
        ),
        title: Column(
          children: [
            Text(
              page.title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A1A2E),
              ),
            ),
            Text(
              'Step ${_currentPage + 1} of ${_pages.length}',
              style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)),
            ),
          ],
        ),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: _skip,
            child: const Text('Skip', style: TextStyle(color: _brand, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
      body: _fetching
          ? const Center(child: CircularProgressIndicator(color: _brand))
          : _error != null && _profile.isEmpty
              ? _errorView()
              : Column(
                  children: [
                    _buildProgressIndicator(),
                    Expanded(
                      child: PageView.builder(
                        controller: _pageController,
                        physics: const NeverScrollableScrollPhysics(),
                        onPageChanged: (index) => setState(() => _currentPage = index),
                        itemCount: _pages.length,
                        itemBuilder: (context, index) => _buildPage(_pages[index]),
                      ),
                    ),
                    if (_error != null && _profile.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                        child: Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
                      ),
                    _buildBottomNavigation(),
                  ],
                ),
    );
  }

  Widget _buildProgressIndicator() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
      child: Column(
        children: [
          Row(
            children: List.generate(_pages.length, (index) {
              return Expanded(
                child: GestureDetector(
                  onTap: () => _goToPage(index),
                  child: Container(
                    margin: EdgeInsets.only(right: index == _pages.length - 1 ? 0 : 4),
                    height: 4,
                    decoration: BoxDecoration(
                      color: index <= _currentPage ? _brand : const Color(0xFFDDD9F0),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            alignment: WrapAlignment.center,
            children: List.generate(_pages.length, (index) {
              final active = index == _currentPage;
              return GestureDetector(
                onTap: () => _goToPage(index),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: active ? const Color(0xFFEDE9FA) : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${index + 1}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: active ? _brand : const Color(0xFF9CA3AF),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildPage(_PageDef pageDef) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_currentPage == 0) ...[
            _buildProfileHeader(),
            const SizedBox(height: 20),
          ],
          Text(
            pageDef.title,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E)),
          ),
          const SizedBox(height: 6),
          Text(
            pageDef.subtitle,
            style: const TextStyle(fontSize: 14, color: Color(0xFF6B7280), height: 1.5),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                for (var i = 0; i < pageDef.fields.length; i++) ...[
                  _buildField(pageDef.fields[i]),
                  if (i < pageDef.fields.length - 1)
                    const Divider(height: 24, color: Color(0xFFF0EEF8)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileHeader() {
    final photoRaw = _profile['profile_photo']?.toString();
    final photoUrl = photoRaw != null ? _resolveUrl(photoRaw) : null;
    final name = [
      _profile['f_name']?.toString() ?? '',
      _profile['l_name']?.toString() ?? '',
    ].join(' ').trim();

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
                    width: 72,
                    height: 72,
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
                  name.isEmpty ? 'Your profile' : name,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E)),
                ),
                const SizedBox(height: 4),
                Text(
                  _profile['email']?.toString() ?? '',
                  style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
                ),
                const SizedBox(height: 4),
                Text(
                  _profile['status']?.toString() ?? '',
                  style: const TextStyle(fontSize: 12, color: _brand, fontWeight: FontWeight.w600),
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
      width: 72,
      height: 72,
      color: const Color(0xFFEDE9FA),
      child: const Icon(Icons.person, color: _brand, size: 36),
    );
  }

  Widget _buildField(_FieldDef field) {
    if (field.kind == _FieldKind.medication) {
      return _MedicationsSection(
        medications: _medications(),
        onChanged: _updateMedications,
      );
    }
    if (field.kind == _FieldKind.linkList) {
      return _LinkListEditor(
        label: _formatLabel(field.key),
        links: _linkList(field.key),
        onChanged: (links) => _updateLinkList(field.key, links),
        resolveUrl: _resolveUrl,
      );
    }
    if (field.kind == _FieldKind.link) {
      return _LinkField(
        label: _formatLabel(field.key),
        value: _getValueAsString(field.key),
        readOnly: field.readOnly,
        resolvedUrl: _resolveUrl(_getValueAsString(field.key)),
        onChanged: (v) => _setValueFromString(field.key, v, field.kind),
      );
    }
    if (field.kind == _FieldKind.dropdown) {
      return _DropdownField(
        label: _formatLabel(field.key),
        value: _getValueAsString(field.key),
        options: field.options,
        readOnly: field.readOnly,
        onChanged: (v) => _setValue(field.key, v),
      );
    }
    if (field.kind == _FieldKind.radio) {
      return _RadioField(
        label: _formatLabel(field.key),
        value: _getValueAsString(field.key),
        options: field.options,
        readOnly: field.readOnly,
        onChanged: (v) => _setValue(field.key, v),
      );
    }
    if (field.kind == _FieldKind.multiSelect) {
      return _MultiSelectField(
        label: _formatLabel(field.key),
        values: _getValueAsList(field.key),
        options: field.options,
        readOnly: field.readOnly,
        onChanged: (values) => _setValue(field.key, values),
      );
    }
    return _EditableField(
      label: _formatLabel(field.key),
      value: _getValueAsString(field.key),
      readOnly: field.readOnly,
      multiline: field.kind == _FieldKind.json,
      onChanged: (v) => _setValueFromString(field.key, v, field.kind),
    );
  }

  Widget _buildBottomNavigation() {
    final isLastPage = _currentPage == _pages.length - 1;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          if (_currentPage > 0)
            Expanded(
              child: OutlinedButton(
                onPressed: () => _goToPage(_currentPage - 1),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  side: const BorderSide(color: _brand),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Previous', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _brand)),
              ),
            ),
          if (_currentPage > 0) const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: ElevatedButton(
              onPressed: _loading
                  ? null
                  : isLastPage
                      ? _saveAndNext
                      : () => _goToPage(_currentPage + 1),
              style: ElevatedButton.styleFrom(
                backgroundColor: _brand,
                padding: const EdgeInsets.symmetric(vertical: 16),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: _loading
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : Text(
                      isLastPage ? 'Save & Complete' : 'Next',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
            ),
          ),
        ],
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
}

class _DropdownField extends StatelessWidget {
  final String label;
  final String value;
  final List<String> options;
  final bool readOnly;
  final ValueChanged<String> onChanged;

  const _DropdownField({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.readOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    final selectedValue = options.contains(value) ? value : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF))),
        const SizedBox(height: 6),
        if (readOnly)
          Text(
            value.isEmpty ? '-' : value,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF1A1A2E)),
          )
        else
          DropdownButtonFormField<String>(
            value: selectedValue,
            isExpanded: true,
            icon: const Icon(Icons.keyboard_arrow_down_rounded, color: _brand),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Select $label',
              filled: true,
              fillColor: const Color(0xFFF8F7FC),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFEDE9FA)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFEDE9FA)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: _brand),
              ),
            ),
            items: options
                .map(
                  (option) => DropdownMenuItem<String>(
                    value: option,
                    child: Text(option, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: (newValue) {
              if (newValue != null) onChanged(newValue);
            },
          ),
      ],
    );
  }
}

class _RadioField extends StatelessWidget {
  final String label;
  final String value;
  final List<String> options;
  final bool readOnly;
  final ValueChanged<String> onChanged;

  const _RadioField({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.readOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF))),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.map((option) {
            final selected = value == option;
            return ChoiceChip(
              label: Text(option),
              selected: selected,
              onSelected: readOnly ? null : (_) => onChanged(option),
              selectedColor: const Color(0xFFEDE9FA),
              backgroundColor: const Color(0xFFF8F7FC),
              side: BorderSide(color: selected ? _brand : const Color(0xFFEDE9FA)),
              labelStyle: TextStyle(
                color: selected ? _brand : const Color(0xFF1A1A2E),
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _MultiSelectField extends StatelessWidget {
  final String label;
  final List<String> values;
  final List<String> options;
  final bool readOnly;
  final ValueChanged<List<String>> onChanged;

  const _MultiSelectField({
    required this.label,
    required this.values,
    required this.options,
    required this.onChanged,
    this.readOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF))),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: options.map((option) {
            final selected = values.contains(option);
            return FilterChip(
              label: Text(option),
              selected: selected,
              onSelected: readOnly
                  ? null
                  : (isSelected) {
                      final nextValues = [...values];
                      if (isSelected) {
                        nextValues.add(option);
                      } else {
                        nextValues.remove(option);
                      }
                      onChanged(nextValues);
                    },
              selectedColor: const Color(0xFFEDE9FA),
              backgroundColor: const Color(0xFFF8F7FC),
              checkmarkColor: _brand,
              side: BorderSide(color: selected ? _brand : const Color(0xFFEDE9FA)),
              labelStyle: TextStyle(
                color: selected ? _brand : const Color(0xFF1A1A2E),
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            );
          }).toList(),
        ),
        if (values.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('Select one or more', style: TextStyle(fontSize: 13, color: Colors.grey.shade400)),
          ),
      ],
    );
  }
}

class _EditableField extends StatefulWidget {
  final String label;
  final String value;
  final bool readOnly;
  final bool multiline;
  final String? hint;
  final ValueChanged<String> onChanged;

  const _EditableField({
    required this.label,
    required this.value,
    required this.onChanged,
    this.readOnly = false,
    this.multiline = false,
    this.hint,
  });

  @override
  State<_EditableField> createState() => _EditableFieldState();
}

class _EditableFieldState extends State<_EditableField> {
  late TextEditingController _controller;
  bool _editing = false;
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus && _editing) _save();
    });
  }

  @override
  void didUpdateWidget(_EditableField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && !_editing) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _save() {
    setState(() => _editing = false);
    widget.onChanged(_controller.text);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.label,
                style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)),
              ),
            ),
            if (widget.readOnly)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3F4F6),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text('Read only', style: TextStyle(fontSize: 10, color: Color(0xFF9CA3AF))),
              ),
          ],
        ),
        const SizedBox(height: 4),
        if (widget.readOnly)
          Text(
            widget.value.isEmpty ? '—' : widget.value,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF1A1A2E)),
          )
        else if (_editing)
          TextField(
            controller: _controller,
            focusNode: _focusNode,
            autofocus: true,
            maxLines: widget.multiline ? 4 : 1,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF1A1A2E)),
            decoration: InputDecoration(
              isDense: true,
              hintText: widget.hint,
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
              border: const UnderlineInputBorder(borderSide: BorderSide(color: _brand)),
              focusedBorder: const UnderlineInputBorder(borderSide: BorderSide(color: _brand)),
            ),
            onSubmitted: (_) => _save(),
          )
        else
          GestureDetector(
            onTap: () => setState(() => _editing = true),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    widget.value.isEmpty ? 'Tap to add ${widget.label.toLowerCase()}' : widget.value,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: widget.value.isEmpty ? const Color(0xFFD1D5DB) : const Color(0xFF1A1A2E),
                    ),
                  ),
                ),
                const Icon(Icons.edit_outlined, size: 16, color: Color(0xFF9CA3AF)),
              ],
            ),
          ),
      ],
    );
  }
}

class _LinkField extends StatefulWidget {
  final String label;
  final String value;
  final String resolvedUrl;
  final bool readOnly;
  final ValueChanged<String> onChanged;

  const _LinkField({
    required this.label,
    required this.value,
    required this.resolvedUrl,
    required this.onChanged,
    this.readOnly = false,
  });

  @override
  State<_LinkField> createState() => _LinkFieldState();
}

class _LinkFieldState extends State<_LinkField> {
  late TextEditingController _controller;
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(_LinkField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && !_editing) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _copyLink() {
    if (widget.resolvedUrl.isEmpty) return;
    Clipboard.setData(ClipboardData(text: widget.resolvedUrl));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Link copied to clipboard'), duration: Duration(seconds: 2)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF))),
        const SizedBox(height: 4),
        if (widget.readOnly)
          SelectableText(
            widget.value.isEmpty ? '—' : widget.value,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF1A1A2E)),
          )
        else if (_editing)
          TextField(
            controller: _controller,
            autofocus: true,
            style: const TextStyle(fontSize: 14, color: Color(0xFF1A1A2E)),
            decoration: const InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: 8),
              border: UnderlineInputBorder(borderSide: BorderSide(color: _brand)),
            ),
            onSubmitted: (_) {
              setState(() => _editing = false);
              widget.onChanged(_controller.text);
            },
          )
        else
          GestureDetector(
            onTap: () => setState(() => _editing = true),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.value.isEmpty ? 'Tap to add link' : widget.value,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: widget.value.isEmpty ? const Color(0xFFD1D5DB) : const Color(0xFF4B1FBF),
                      decoration: widget.value.isEmpty ? null : TextDecoration.underline,
                    ),
                  ),
                ),
                if (widget.resolvedUrl.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.copy_outlined, size: 18, color: _brand),
                    onPressed: _copyLink,
                    tooltip: 'Copy link',
                  ),
                const Icon(Icons.edit_outlined, size: 16, color: Color(0xFF9CA3AF)),
              ],
            ),
          ),
      ],
    );
  }
}

class _LinkListEditor extends StatefulWidget {
  final String label;
  final List<String> links;
  final ValueChanged<List<String>> onChanged;
  final String Function(String?) resolveUrl;

  const _LinkListEditor({
    required this.label,
    required this.links,
    required this.onChanged,
    required this.resolveUrl,
  });

  @override
  State<_LinkListEditor> createState() => _LinkListEditorState();
}

class _LinkListEditorState extends State<_LinkListEditor> {
  late List<TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    _controllers = widget.links.map((l) => TextEditingController(text: l)).toList();
  }

  @override
  void didUpdateWidget(_LinkListEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.links.length != widget.links.length) {
      for (final c in _controllers) {
        c.dispose();
      }
      _controllers = widget.links.map((l) => TextEditingController(text: l)).toList();
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _syncLink(int index) {
    final updated = _controllers.map((c) => c.text).toList();
    widget.onChanged(updated);
  }

  void _addLink() {
    setState(() {
      _controllers.add(TextEditingController());
    });
    widget.onChanged(_controllers.map((c) => c.text).toList());
  }

  void _removeLink(int index) {
    setState(() {
      _controllers[index].dispose();
      _controllers.removeAt(index);
    });
    widget.onChanged(_controllers.map((c) => c.text).toList());
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(widget.label, style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF))),
            TextButton.icon(
              onPressed: _addLink,
              icon: const Icon(Icons.add, size: 16, color: _brand),
              label: const Text('Add link', style: TextStyle(color: _brand, fontSize: 12)),
            ),
          ],
        ),
        if (_controllers.isEmpty)
          const Text('No links yet', style: TextStyle(fontSize: 14, color: Color(0xFFD1D5DB)))
        else
          ...List.generate(_controllers.length, (index) {
            final url = widget.resolveUrl(_controllers[index].text);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controllers[index],
                      style: const TextStyle(fontSize: 14, color: Color(0xFF1A1A2E)),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'https://...',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                      onChanged: (_) => _syncLink(index),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.copy_outlined, size: 18, color: _brand),
                    onPressed: url.isEmpty
                        ? null
                        : () {
                            Clipboard.setData(ClipboardData(text: url));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Link copied'), duration: Duration(seconds: 2)),
                            );
                          },
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFFEF4444)),
                    onPressed: () => _removeLink(index),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }
}

class _MedicationsSection extends StatefulWidget {
  final List<Map<String, dynamic>> medications;
  final ValueChanged<List<Map<String, dynamic>>> onChanged;

  const _MedicationsSection({
    required this.medications,
    required this.onChanged,
  });

  @override
  State<_MedicationsSection> createState() => _MedicationsSectionState();
}

class _MedicationsSectionState extends State<_MedicationsSection> {
  static const _medFields = [
    'medicationName',
    'genericName',
    'strength',
    'dosage',
    'frequency',
    'purpose',
    'prescribingDoctor',
    'startDate',
    'endDate',
  ];

  late List<Map<String, dynamic>> _localMeds;

  @override
  void initState() {
    super.initState();
    _localMeds = widget.medications.map((m) => Map<String, dynamic>.from(m)).toList();
  }

  @override
  void didUpdateWidget(_MedicationsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.medications.length != widget.medications.length) {
      _localMeds = widget.medications.map((m) => Map<String, dynamic>.from(m)).toList();
    }
  }

  void _sync() => widget.onChanged(_localMeds);

  void _addMedication() {
    setState(() {
      _localMeds.add({for (final f in _medFields) f: ''});
    });
    _sync();
  }

  void _removeMedication(int index) {
    setState(() => _localMeds.removeAt(index));
    _sync();
  }

  void _updateField(int index, String field, String value) {
    setState(() => _localMeds[index][field] = value);
    _sync();
  }

  String _fieldLabel(String field) {
    return field.replaceAllMapped(RegExp(r'([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Medications', style: TextStyle(fontSize: 12, color: Color(0xFF9CA3AF))),
            TextButton.icon(
              onPressed: _addMedication,
              icon: const Icon(Icons.add, size: 16, color: _brand),
              label: const Text('Add', style: TextStyle(color: _brand, fontSize: 12)),
            ),
          ],
        ),
        if (_localMeds.isEmpty)
          const Text('No medications added', style: TextStyle(fontSize: 14, color: Color(0xFFD1D5DB)))
        else
          ...List.generate(_localMeds.length, (index) {
            final med = _localMeds[index];
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8F7FC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFEDE9FA)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        med['medicationName']?.toString().isNotEmpty == true
                            ? med['medicationName'].toString()
                            : 'Medication ${index + 1}',
                        style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF1A1A2E)),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFFEF4444)),
                        onPressed: () => _removeMedication(index),
                      ),
                    ],
                  ),
                  for (final field in _medFields)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: _MedicationField(
                        key: ValueKey('med-$index-$field'),
                        label: _fieldLabel(field),
                        value: med[field]?.toString() ?? '',
                        onChanged: (v) => _updateField(index, field, v),
                      ),
                    ),
                ],
              ),
            );
          }),
      ],
    );
  }
}

class _MedicationField extends StatefulWidget {
  final String label;
  final String value;
  final ValueChanged<String> onChanged;

  const _MedicationField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  State<_MedicationField> createState() => _MedicationFieldState();
}

class _MedicationFieldState extends State<_MedicationField> {
  late TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
  }

  @override
  void didUpdateWidget(_MedicationField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && _controller.text != widget.value) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      style: const TextStyle(fontSize: 14),
      decoration: InputDecoration(
        isDense: true,
        labelText: widget.label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      onChanged: widget.onChanged,
    );
  }
}
