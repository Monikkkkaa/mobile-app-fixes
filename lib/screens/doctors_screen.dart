import 'dart:convert';
import 'package:flutter/material.dart';
import '../core/network/api_client.dart';
import '../core/services/auth_service.dart';
import 'profile_screen.dart';
import 'dashboard_screen.dart';

const _brand = Color(0xFF2D1B8E);

class DoctorsScreen extends StatefulWidget {
  const DoctorsScreen({super.key});

  @override
  State<DoctorsScreen> createState() => _DoctorsScreenState();
}

class _DoctorsScreenState extends State<DoctorsScreen> {
  int _selectedCategory = 0;
  int _selectedTab = 1;

  final _categories = const ['Cardiology', 'Neurology', 'Oncology', 'Pediatrics'];

  List<_Doctor> _doctors = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchDoctors();
  }

  Future<void> _fetchDoctors() async {
    try {
      final data = await ApiClient.instance.get('/api/v1/doctor', token: AuthService.instance.accessToken);
      if (data['status'] == true && data['data'] != null) {
        final List<dynamic> doctorsData = data['data'];
          setState(() {
            _doctors = doctorsData.map((d) {
              final title = d['title']?.toString() ?? 'Dr.';
              final name = d['full_name']?.toString() ?? 'Unknown';
              final exp = d['years_of_experience']?.toString() ?? '0';
              final status = d['status']?.toString() == 'active';
              final primarySpecialty = d['primary_specialty']?.toString() ?? 'Specialist';
              final specialty = primarySpecialty.isNotEmpty ? primarySpecialty : 'General Physician';
              
              return _Doctor(
                name: '$title $name'.trim(),
                specialty: specialty,
                hospital: 'Apollo Hospitals', // Placeholder
                rating: 4.8, // Placeholder
                reviews: 120, // Placeholder
                experience: '$exp+ yrs exp',
                languages: 'English, Hindi', // Placeholder
                available: status,
                nextSlot: 'Next: 3:30 PM', // Placeholder
                avatarColor: const Color(0xFFEDE9FF),
                avatarIconColor: const Color(0xFF9B8EC4),
                tags: const [
                  DoctorTag(label: 'Video', icon: Icons.videocam_outlined, isPrimary: false),
                  DoctorTag(label: 'In-Person', icon: Icons.check_circle_outline, isPrimary: true),
                ],
                email: d['email']?.toString(),
                mobile: d['mobile']?.toString(),
                profilePhoto: d['profile_photo']?.toString(),
              );
            }).toList();
            _isLoading = false;
          });
        }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      // Handle error gracefully, maybe show a snackbar or fallback to hardcoded list
      debugPrint('Error fetching doctors: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8FB),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _selectedTab == 3
                  ? const ProfileScreen()
                  : CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Find Your\nSpecialist',
                            style: TextStyle(
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1A1A2E),
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Verified experts matched to your healthcare needs.',
                            style: TextStyle(
                                fontSize: 13, color: Color(0xFF9CA3AF)),
                          ),
                          const SizedBox(height: 20),
                          // Search bar
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: const Color(0xFFE5E7EB)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.search,
                                    color: Color(0xFF9CA3AF), size: 20),
                                const SizedBox(width: 10),
                                const Expanded(
                                  child: Text(
                                    'Search doctors, specialties...',
                                    style: TextStyle(
                                        color: Color(0xFFD1D5DB),
                                        fontSize: 14),
                                  ),
                                ),
                                const Icon(Icons.tune,
                                    color: Color(0xFF9CA3AF), size: 20),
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
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: _categories.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, i) {
                          final selected = i == _selectedCategory;
                          return GestureDetector(
                            onTap: () =>
                                setState(() => _selectedCategory = i),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 18, vertical: 8),
                              decoration: BoxDecoration(
                                color: selected
                                    ? _brand
                                    : Colors.white,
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
                            child: Center(child: CircularProgressIndicator(color: _brand)),
                          )
                        : _doctors.isEmpty
                            ? const SliverFillRemaining(
                                child: Center(child: Text('No doctors found', style: TextStyle(color: Color(0xFF9CA3AF)))),
                              )
                            : SliverList(
                                delegate: SliverChildBuilderDelegate(
                                  (_, i) => Padding(
                                    padding: const EdgeInsets.only(bottom: 16),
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
              selectedIndex: _selectedTab,
              onTap: (i) {
                if (i == 0) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => const DashboardScreen()),
                  );
                } else {
                  setState(() => _selectedTab = i);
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
  final _Doctor doctor;
  const _DoctorCard({required this.doctor});

  @override
  Widget build(BuildContext context) {
    return Container(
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
                child: (doctor.profilePhoto != null && doctor.profilePhoto!.isNotEmpty)
                    ? Image.network(doctor.profilePhoto!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Icon(Icons.person, color: doctor.avatarIconColor, size: 32))
                    : Icon(Icons.person, color: doctor.avatarIconColor, size: 32),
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
                          fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined,
                              size: 12, color: Color(0xFF9CA3AF)),
                          const SizedBox(width: 2),
                          Expanded(
                            child: Text(
                              doctor.hospital,
                              style: const TextStyle(
                                  fontSize: 12, color: Color(0xFF9CA3AF)),
                            ),
                          ),
                        ],
                      ),
                      if (doctor.email != null && doctor.email!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              const Icon(Icons.email_outlined,
                                  size: 12, color: Color(0xFF9CA3AF)),
                              const SizedBox(width: 2),
                              Expanded(
                                child: Text(
                                  doctor.email!,
                                  style: const TextStyle(
                                      fontSize: 12, color: Color(0xFF9CA3AF)),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (doctor.mobile != null && doctor.mobile!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Row(
                            children: [
                              const Icon(Icons.phone_outlined,
                                  size: 12, color: Color(0xFF9CA3AF)),
                              const SizedBox(width: 2),
                              Expanded(
                                child: Text(
                                  doctor.mobile!,
                                  style: const TextStyle(
                                      fontSize: 12, color: Color(0xFF9CA3AF)),
                                ),
                              ),
                            ],
                          ),
                        ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: doctor.available
                          ? const Color(0xFFECFDF5)
                          : const Color(0xFFFFF7ED),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          doctor.available
                              ? Icons.circle
                              : Icons.access_time,
                          size: 8,
                          color: doctor.available
                              ? const Color(0xFF10B981)
                              : const Color(0xFFF59E0B),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          doctor.available ? 'Available' : 'Busy',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: doctor.available
                                ? const Color(0xFF10B981)
                                : const Color(0xFFF59E0B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    doctor.nextSlot,
                    style: const TextStyle(
                        fontSize: 11, color: Color(0xFF9CA3AF)),
                  ),
                ],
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
                style: const TextStyle(
                    fontSize: 12, color: Color(0xFF6B7280)),
              ),
              const SizedBox(width: 12),
              const Icon(Icons.access_time_outlined,
                  size: 13, color: Color(0xFF9CA3AF)),
              const SizedBox(width: 4),
              Text(
                doctor.experience,
                style: const TextStyle(
                    fontSize: 12, color: Color(0xFF6B7280)),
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
                style: const TextStyle(
                    fontSize: 12, color: Color(0xFF6B7280)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              ...doctor.tags.map((t) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _TagChip(tag: t),
              )),
              const Spacer(),
              SizedBox(
                height: 36,
                child: ElevatedButton(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _brand,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  child: const Row(
                    children: [
                      Text(
                        'View Slots',
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Colors.white),
                      ),
                      SizedBox(width: 4),
                      Icon(Icons.arrow_forward,
                          size: 14, color: Colors.white),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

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
          color: tag.isPrimary ? const Color(0xFFC4B5FD) : const Color(0xFFE5E7EB),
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
    final items = [
      (Icons.home_outlined, 'Home'),
      (Icons.bookmark_outlined, 'Doctors'),
      (Icons.calendar_today_outlined, 'Schedule'),
      (Icons.person_outline, 'Profile'),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFF3F4F6))),
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(items.length, (i) {
          final selected = i == selectedIndex;
          return GestureDetector(
            onTap: () => onTap(i),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    items[i].$1,
                    size: 22,
                    color: selected ? _brand : const Color(0xFF9CA3AF),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    items[i].$2,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: selected
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: selected ? _brand : const Color(0xFF9CA3AF),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _Doctor {
  final String name, specialty, hospital, experience, languages, nextSlot;
  final double rating;
  final int reviews;
  final bool available;
  final Color avatarColor, avatarIconColor;
  final List<DoctorTag> tags;
  final String? email;
  final String? mobile;
  final String? profilePhoto;

  const _Doctor({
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
  });
}

class DoctorTag {
  final String label;
  final IconData icon;
  final bool isPrimary;
  const DoctorTag({required this.label, required this.icon, required this.isPrimary});
}
