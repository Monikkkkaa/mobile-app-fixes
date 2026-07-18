import 'package:flutter/material.dart';
import '../core/services/health_services_api.dart';

const _brand = Color(0xFF5B2EC6);
const _ink = Color(0xFF11111A);
const _muted = Color(0xFF8B8798);
const _bg = Color(0xFFF8F7FB);
const _line = Color(0xFFE9E6F1);

// ─── Family Members Screen ─────────────────────────────────────────────────────

class FamilyMembersScreen extends StatefulWidget {
  const FamilyMembersScreen({super.key});

  @override
  State<FamilyMembersScreen> createState() => _FamilyMembersScreenState();
}

class _FamilyMembersScreenState extends State<FamilyMembersScreen> {
  List<ServicePatientOption> _members = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  Future<void> _loadMembers() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final members = await HealthServicesApi.instance.listRequestPatients();
      if (!mounted) return;
      setState(() => _members = members);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: _ink),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Family Members',
          style: TextStyle(
            color: _ink,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: _line),
        ),
        actions: [
          if (!_loading)
            IconButton(
              icon: const Icon(Icons.refresh_rounded, color: _brand, size: 22),
              onPressed: _loadMembers,
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _brand))
          : _error != null
              ? _ErrorState(message: _error!, onRetry: _loadMembers)
              : _members.isEmpty
                  ? const _EmptyState()
                  : RefreshIndicator(
                      color: _brand,
                      onRefresh: _loadMembers,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(18, 20, 18, 32),
                        itemCount: _members.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, i) => _MemberCard(member: _members[i]),
                      ),
                    ),
    );
  }
}

// ─── Member Card ───────────────────────────────────────────────────────────────

class _MemberCard extends StatelessWidget {
  final ServicePatientOption member;
  const _MemberCard({required this.member});

  // Returns relation-based style: bg color, fg color, icon
  (Color, Color, IconData) get _relationStyle {
    switch (member.relation.toLowerCase()) {
      case 'self':
        return (const Color(0xFFF0EAFB), _brand, Icons.person_rounded);
      case 'child':
      case 'son':
      case 'daughter':
        return (const Color(0xFFE8F7F1), const Color(0xFF229A6F), Icons.child_care_rounded);
      case 'spouse':
      case 'partner':
        return (const Color(0xFFFFEEF3), const Color(0xFFD94C7B), Icons.favorite_outline_rounded);
      case 'parent':
      case 'mother':
      case 'father':
        return (const Color(0xFFFFF3DF), const Color(0xFFC58017), Icons.elderly_rounded);
      default:
        return (const Color(0xFFE9E6F1), const Color(0xFF777988), Icons.group_outlined);
    }
  }

  String get _initials {
    final parts = member.name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return member.name.isNotEmpty ? member.name[0].toUpperCase() : '?';
  }

  @override
  Widget build(BuildContext context) {
    final (relBg, relFg, relIcon) = _relationStyle;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          // ── Avatar ──
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: relBg,
                  shape: BoxShape.circle,
                ),
                child: member.profilePhoto.isNotEmpty
                    ? ClipOval(
                        child: Image.network(
                          member.profilePhoto,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Center(
                            child: Text(
                              _initials,
                              style: TextStyle(
                                color: relFg,
                                fontWeight: FontWeight.w800,
                                fontSize: 18,
                              ),
                            ),
                          ),
                        ),
                      )
                    : Center(
                        child: Text(
                          _initials,
                          style: TextStyle(
                            color: relFg,
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                      ),
              ),
              // Relation icon badge
              Positioned(
                bottom: -2,
                right: -2,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: relBg,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                  child: Icon(relIcon, size: 11, color: relFg),
                ),
              ),
            ],
          ),
          const SizedBox(width: 14),
          // ── Info ──
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Name + relation badge in same row
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        member.name,
                        style: const TextStyle(
                          color: _ink,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: relBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        member.relation,
                        style: TextStyle(
                          color: relFg,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                // Contact details
                if (member.mobile.isNotEmpty)
                  _InfoRow(
                    icon: Icons.phone_outlined,
                    text: member.mobile,
                  ),
                if (member.email.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  _InfoRow(
                    icon: Icons.email_outlined,
                    text: member.email,
                  ),
                ],
                if (member.mobile.isEmpty && member.email.isEmpty)
                  const _InfoRow(
                    icon: Icons.info_outline_rounded,
                    text: 'No contact info available',
                    muted: true,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Info Row ─────────────────────────────────────────────────────────────────

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool muted;

  const _InfoRow({required this.icon, required this.text, this.muted = false});

  @override
  Widget build(BuildContext context) {
    final color = muted ? _muted : const Color(0xFF5A566A);
    return Row(
      children: [
        Icon(icon, size: 13, color: _muted),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: muted ? FontWeight.w400 : FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

// ─── Empty State ──────────────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFFF7F0E7),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(
                Icons.group_outlined,
                color: Color(0xFFC07B18),
                size: 38,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'No family members',
              style: TextStyle(
                color: _ink,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Family members added to your plan will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: _muted,
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Error State ──────────────────────────────────────────────────────────────

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded, size: 48, color: Color(0xFFD1D5DB)),
            const SizedBox(height: 16),
            const Text(
              'Could not load members',
              style: TextStyle(
                color: _ink,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 13),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _brand,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
