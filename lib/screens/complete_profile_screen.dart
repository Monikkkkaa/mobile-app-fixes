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
  final PageController _pageController = PageController();
  int _currentPage = 0;
  
  bool _loading = false;
  bool _fetching = true;
  String? _error;
  
  Map<String, dynamic> _editableProfile = {};

  static const List<Map<String, dynamic>> _groups = [
    {
      'title': 'Personal Information',
      'keys': ['f_name', 'l_name', 'dob', 'gender', 'blood_group', 'marital_status', 'nationality', 'aadhaar', 'occupation', 'preferred_language']
    },
    {
      'title': 'Contact & Location',
      'keys': ['mobile', 'alternate_mobile', 'email', 'address', 'city', 'state', 'pin_code', 'country', 'communication_method']
    },
    {
      'title': 'Emergency Contacts',
      'keys': [
        'primaryEmergencyContact.name', 'primaryEmergencyContact.relationship', 'primaryEmergencyContact.mobile',
        'secondaryEmergencyContact.name', 'secondaryEmergencyContact.relationship', 'secondaryEmergencyContact.mobile'
      ]
    },
    {
      'title': 'Medical Details',
      'keys': ['health_conditions', 'knownDrugAllergies', 'foodAllergies', 'environmentalAllergies', 'adverseDrugReactions', 'preferredHospital', 'familyDoctor.name', 'familyDoctor.hospital', 'familyDoctor.mobile']
    },
    {
      'title': 'Insurance & Lifestyle',
      'keys': [
        'healthInsurance.company', 'healthInsurance.policyNumber', 'healthInsurance.sumInsured',
        'lifestyle.height', 'lifestyle.weight', 'lifestyle.bmi', 'lifestyle.smokingStatus', 'lifestyle.alcoholConsumption'
      ]
    }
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
      final profile = await AuthService.instance.getProfile();
      if (!mounted) return;
      setState(() {
        _editableProfile = Map<String, dynamic>.from(profile);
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

  Future<void> _saveAndComplete() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Send the updated profile details
      final fieldsToUpdate = Map<String, dynamic>.from(_editableProfile);
      // Remove read-only or nested fields that shouldn't be PUT directly if needed,
      // but AuthService.instance.updateProfile usually ignores unknown or read-only fields.
      await AuthService.instance.updateProfile(fieldsToUpdate);
      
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
  }

  void _skip() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => WelcomeScreen(
          userName: AuthService.instance.userName,
        ),
      ),
    );
  }

  void _nextPage() {
    if (_currentPage < _groups.length - 1) {
      _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    }
  }

  void _previousPage() {
    if (_currentPage > 0) {
      _pageController.previousPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
    }
  }

  String _formatLabel(String key) {
    if (key.contains('.')) {
      final parts = key.split('.');
      return '${_formatLabel(parts[0])} ${_formatLabel(parts[1])}';
    }
    final spaced = key
        .replaceAll('_', ' ')
        .replaceAllMapped(RegExp(r'([a-z])([A-Z])'), (m) => '${m[1]} ${m[2]}');
    return spaced
        .split(' ')
        .map((word) {
          if (word.isEmpty) return word;
          final lower = word.toLowerCase();
          if (lower == 'id') return 'ID';
          if (lower == 'dob') return 'Date of Birth';
          if (lower == 'bmi') return 'BMI';
          return '${word[0].toUpperCase()}${word.substring(1)}';
        })
        .join(' ');
  }

  String _getValueAsString(String key) {
    dynamic val;
    if (key.contains('.')) {
      final parts = key.split('.');
      final parent = _editableProfile[parts[0]];
      if (parent is Map) {
        val = parent[parts[1]];
      }
    } else {
      val = _editableProfile[key];
    }

    if (val == null) return '';
    if (val is List) {
      return val.join(', ');
    }
    return val.toString();
  }

  void _setValueFromString(String key, String value) {
    setState(() {
      if (key.contains('.')) {
        final parts = key.split('.');
        final parentKey = parts[0];
        final childKey = parts[1];
        
        if (_editableProfile[parentKey] is! Map) {
          _editableProfile[parentKey] = <String, dynamic>{};
        }
        
        final parent = _editableProfile[parentKey] as Map<String, dynamic>;
        parent[childKey] = value;
      } else {
        final original = _editableProfile[key];
        if (original is List) {
          _editableProfile[key] = value.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
        } else {
          _editableProfile[key] = value;
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F4FA),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.chevron_left, color: Color(0xFF1A1A2E)),
          onPressed: () {
            if (_currentPage > 0) {
              _previousPage();
            } else {
              Navigator.maybePop(context);
            }
          },
        ),
        title: Text(
          'Step ${_currentPage + 1} of ${_groups.length}',
          style: const TextStyle(fontSize: 14, color: Color(0xFF9CA3AF), fontWeight: FontWeight.w500),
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
          : _error != null && _editableProfile.isEmpty
              ? _errorView()
              : Column(
                  children: [
                    _buildProgressIndicator(),
                    Expanded(
                      child: PageView.builder(
                        controller: _pageController,
                        physics: const NeverScrollableScrollPhysics(), // Disable swipe to force using buttons
                        onPageChanged: (index) {
                          setState(() {
                            _currentPage = index;
                          });
                        },
                        itemCount: _groups.length,
                        itemBuilder: (context, index) {
                          return _buildPage(index);
                        },
                      ),
                    ),
                    if (_error != null && _editableProfile.isNotEmpty)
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
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Row(
        children: List.generate(_groups.length, (index) {
          return Expanded(
            child: Container(
              margin: EdgeInsets.only(right: index == _groups.length - 1 ? 0 : 6),
              height: 4,
              decoration: BoxDecoration(
                color: index <= _currentPage ? _brand : const Color(0xFFDDD9F0),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildPage(int index) {
    final group = _groups[index];
    final title = group['title'] as String;
    final keys = group['keys'] as List<String>;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Color(0xFF1A1A2E)),
          ),
          const SizedBox(height: 8),
          const Text(
            'Tap on any field to edit. These details were pre-filled by your Care Manager.',
            style: TextStyle(fontSize: 14, color: Color(0xFF6B7280), height: 1.5),
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: keys.map((key) {
                final isLast = key == keys.last;
                return Column(
                  children: [
                    _InlineEditableField(
                      label: _formatLabel(key),
                      value: _getValueAsString(key),
                      onChanged: (val) {
                        _setValueFromString(key, val);
                      },
                    ),
                    if (!isLast) const Divider(height: 24, color: Color(0xFFF0EEF8)),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNavigation() {
    final isLastPage = _currentPage == _groups.length - 1;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        children: [
          if (_currentPage > 0)
            Expanded(
              child: OutlinedButton(
                onPressed: _previousPage,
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
              onPressed: isLastPage ? _saveAndComplete : _nextPage,
              style: ElevatedButton.styleFrom(
                backgroundColor: _brand,
                padding: const EdgeInsets.symmetric(vertical: 16),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: _loading
                  ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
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

class _InlineEditableField extends StatefulWidget {
  final String label;
  final String value;
  final ValueChanged<String> onChanged;

  const _InlineEditableField({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  State<_InlineEditableField> createState() => _InlineEditableFieldState();
}

class _InlineEditableFieldState extends State<_InlineEditableField> {
  late TextEditingController _controller;
  bool _isEditing = false;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus && _isEditing) {
        _save();
      }
    });
  }

  @override
  void didUpdateWidget(_InlineEditableField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && !_isEditing) {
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
    setState(() {
      _isEditing = false;
      widget.onChanged(_controller.text);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF))),
        const SizedBox(height: 4),
        _isEditing
            ? TextField(
                controller: _controller,
                focusNode: _focusNode,
                autofocus: true,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF1A1A2E)),
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 8),
                  border: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF4B1FBF))),
                  focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF4B1FBF))),
                ),
                onSubmitted: (_) => _save(),
              )
            : GestureDetector(
                onTap: () {
                  setState(() {
                    _isEditing = true;
                  });
                },
                child: Container(
                  width: double.infinity,
                  color: Colors.transparent, // Ensure the entire area is clickable
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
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
              ),
      ],
    );
  }
}
