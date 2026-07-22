import 'package:flutter/material.dart';

import '../core/services/health_services_api.dart';

const _brand = Color(0xFF5B2EC6);
const _ink = Color(0xFF24212B);
const _muted = Color(0xFF8B8798);
const _background = Color(0xFFFBF9FD);
const _line = Color(0xFFEAE6F0);

class FamilyMembersScreen extends StatefulWidget {
  const FamilyMembersScreen({super.key});

  @override
  State<FamilyMembersScreen> createState() => _FamilyMembersScreenState();
}

class _FamilyMembersScreenState extends State<FamilyMembersScreen> {
  List<ServicePatientOption> _members = const [];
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
      if (mounted) setState(() => _members = members);
    } catch (error) {
      if (mounted) {
        setState(() => _error = error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String get _familyName {
    final primary = _members.where(
      (member) => member.relation.toLowerCase() == 'self',
    );
    final source = primary.isNotEmpty
        ? primary.first.name
        : _members.isNotEmpty
            ? _members.first.name
            : 'Your';
    final names = source.trim().split(RegExp(r'\s+'));
    return names.length > 1 ? names.last : source;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: _brand))
            : _error != null
                ? _ErrorState(message: _error!, onRetry: _loadMembers)
                : RefreshIndicator(
                    color: _brand,
                    onRefresh: _loadMembers,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      children: [
                        Row(
                          children: [
                            IconButton(
                              tooltip: 'Back',
                              onPressed: () => Navigator.maybePop(context),
                              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: _ink),
                            ),
                            const Spacer(),
                            IconButton(
                              tooltip: 'Refresh',
                              onPressed: _loadMembers,
                              icon: const Icon(Icons.refresh_rounded, size: 21, color: _brand),
                            ),
                            IconButton(
                              tooltip: 'Add a family member',
                              onPressed: _showAddMemberMessage,
                              icon: const Icon(Icons.add_rounded, size: 24, color: _brand),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$_familyName Family',
                          style: const TextStyle(color: _ink, fontSize: 21, fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_members.length} ${_members.length == 1 ? 'member' : 'members'} · Beyond Black',
                          style: const TextStyle(color: _muted, fontSize: 11, fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(height: 12),
                        const _PrivacyNotice(),
                        const SizedBox(height: 12),
                        if (_members.isEmpty)
                          const _EmptyState()
                        else ...[
                          for (final member in _members) ...[
                            _MemberRow(
                              member: member,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => _MemberDetailsScreen(member: member),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                          const SizedBox(height: 2),
                          _AddMemberButton(onPressed: _showAddMemberMessage),
                          const SizedBox(height: 8),
                          const Center(
                            child: Text(
                              'Your Care Manager sends the invitation',
                              style: TextStyle(color: _muted, fontSize: 9),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
      ),
    );
  }

  void _showAddMemberMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Your Care Manager can send a family member invitation.')),
    );
  }
}

class _PrivacyNotice extends StatelessWidget {
  const _PrivacyNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: const Color(0xFFF6EFFF), borderRadius: BorderRadius.circular(13)),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.verified_user_outlined, color: _brand, size: 17),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'As primary member, you can view each family member’s profile, health insights & services.',
              style: TextStyle(color: Color(0xFF625D70), fontSize: 10, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  final ServicePatientOption member;
  final VoidCallback onTap;

  const _MemberRow({required this.member, required this.onTap});

  Color get _avatarBackground {
    switch (member.relation.toLowerCase()) {
      case 'self': return const Color(0xFFE7EFFF);
      case 'child': return const Color(0xFFF5E9FA);
      case 'mother':
      case 'father':
      case 'parent': return const Color(0xFFFFEAE8);
      default: return const Color(0xFFF0ECF5);
    }
  }

  Color get _avatarColor {
    switch (member.relation.toLowerCase()) {
      case 'self': return const Color(0xFF5570B5);
      case 'child': return const Color(0xFFA85AB9);
      case 'mother':
      case 'father':
      case 'parent': return const Color(0xFFD06C61);
      default: return _brand;
    }
  }

  String get _initials {
    final parts = member.name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
    if (parts.length > 1) return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    return parts.isEmpty ? '?' : parts.first[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final isSelf = member.relation.toLowerCase() == 'self';
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(border: Border.all(color: _line), borderRadius: BorderRadius.circular(13)),
          child: Row(
            children: [
              _MemberAvatar(member: member, initials: _initials, background: _avatarBackground, foreground: _avatarColor),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(member.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _ink, fontSize: 12, fontWeight: FontWeight.w800))),
                        if (isSelf) _Pill(label: 'You', color: _avatarBackground, textColor: _brand),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(member.relation.isEmpty ? 'Family member' : member.relation, style: const TextStyle(color: _muted, fontSize: 10)),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFFC1BCC9), size: 19),
            ],
          ),
        ),
      ),
    );
  }
}

class _MemberDetailsScreen extends StatelessWidget {
  final ServicePatientOption member;

  const _MemberDetailsScreen({required this.member});

  @override
  Widget build(BuildContext context) {
    final initials = member.name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).map((part) => part[0]).take(2).join().toUpperCase();
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        surfaceTintColor: _background,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: _ink), onPressed: () => Navigator.pop(context)),
        title: const Text('Member details', style: TextStyle(color: _ink, fontSize: 17, fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Center(child: _MemberAvatar(member: member, initials: initials.isEmpty ? '?' : initials, background: const Color(0xFFF0E9FB), foreground: _brand, size: 76)),
          const SizedBox(height: 12),
          Text(member.name, textAlign: TextAlign.center, style: const TextStyle(color: _ink, fontSize: 21, fontWeight: FontWeight.w900)),
          const SizedBox(height: 5),
          Center(child: _Pill(label: member.relation.isEmpty ? 'Family member' : member.relation, color: const Color(0xFFF0E9FB), textColor: _brand)),
          const SizedBox(height: 26),
          const Text('PROFILE INFORMATION', style: TextStyle(color: _muted, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.7)),
          const SizedBox(height: 8),
          _DetailsCard(rows: [
            _DetailRow(icon: Icons.person_outline_rounded, label: 'Full name', value: member.name),
            _DetailRow(icon: Icons.family_restroom_rounded, label: 'Relationship', value: member.relation.isEmpty ? 'Family member' : member.relation),
            if (member.id.isNotEmpty) _DetailRow(icon: Icons.badge_outlined, label: 'Member ID', value: member.id),
          ]),
          const SizedBox(height: 20),
          const Text('CONTACT INFORMATION', style: TextStyle(color: _muted, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 0.7)),
          const SizedBox(height: 8),
          _DetailsCard(rows: [
            _DetailRow(icon: Icons.phone_outlined, label: 'Phone', value: member.mobile.isEmpty ? 'Not available' : member.mobile),
            _DetailRow(icon: Icons.email_outlined, label: 'Email', value: member.email.isEmpty ? 'Not available' : member.email),
          ]),
        ],
      ),
    );
  }
}

class _MemberAvatar extends StatelessWidget {
  final ServicePatientOption member;
  final String initials;
  final Color background;
  final Color foreground;
  final double size;

  const _MemberAvatar({required this.member, required this.initials, required this.background, required this.foreground, this.size = 36});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      clipBehavior: Clip.antiAlias,
      child: member.profilePhoto.isEmpty
          ? Center(child: Text(initials, style: TextStyle(color: foreground, fontWeight: FontWeight.w800, fontSize: size * .34)))
          : Image.network(member.profilePhoto, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Center(child: Text(initials, style: TextStyle(color: foreground, fontWeight: FontWeight.w800, fontSize: size * .34)))),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color color;
  final Color textColor;
  const _Pill({required this.label, required this.color, required this.textColor});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
    child: Text(label, style: TextStyle(color: textColor, fontSize: 9, fontWeight: FontWeight.w800)),
  );
}

class _AddMemberButton extends StatelessWidget {
  final VoidCallback onPressed;
  const _AddMemberButton({required this.onPressed});
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 38,
    child: ElevatedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.add_rounded, size: 16),
      label: const Text('Add a family member'),
      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFF4ECFF), foregroundColor: _brand, elevation: 0, textStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
    ),
  );
}

class _DetailsCard extends StatelessWidget {
  final List<_DetailRow> rows;
  const _DetailsCard({required this.rows});
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: _line), borderRadius: BorderRadius.circular(14)),
    child: Column(children: [for (var index = 0; index < rows.length; index++) ...[rows[index], if (index < rows.length - 1) const Divider(height: 1, color: _line)]]),
  );
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _DetailRow({required this.icon, required this.label, required this.value});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(14),
    child: Row(children: [Icon(icon, color: _brand, size: 19), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label, style: const TextStyle(color: _muted, fontSize: 10)), const SizedBox(height: 3), Text(value, style: const TextStyle(color: _ink, fontSize: 13, fontWeight: FontWeight.w700))]))]),
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(28),
    decoration: BoxDecoration(color: Colors.white, border: Border.all(color: _line), borderRadius: BorderRadius.circular(14)),
    child: const Column(children: [Icon(Icons.group_outlined, color: _brand, size: 38), SizedBox(height: 10), Text('No family members yet', style: TextStyle(color: _ink, fontWeight: FontWeight.w800)), SizedBox(height: 5), Text('Your family members will appear here when they are added to your plan.', textAlign: TextAlign.center, style: TextStyle(color: _muted, fontSize: 12, height: 1.4))]),
  );
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});
  @override
  Widget build(BuildContext context) => Center(child: Padding(padding: const EdgeInsets.all(32), child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.wifi_off_rounded, color: _muted, size: 42), const SizedBox(height: 12), const Text('Could not load family members', style: TextStyle(color: _ink, fontWeight: FontWeight.w800)), const SizedBox(height: 6), Text(message, textAlign: TextAlign.center, style: const TextStyle(color: _muted, fontSize: 12)), const SizedBox(height: 16), OutlinedButton(onPressed: onRetry, child: const Text('Try again'))])));
}
