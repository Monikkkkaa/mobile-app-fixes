/// The care manager attached to the signed-in user's profile.
///
/// The API exposes this under several shapes depending on how the profile was
/// assembled, so parsing tries each known key in turn.
class CareManager {
  const CareManager({required this.name, required this.phone});

  /// Resolved name, empty when the profile carries none. Use [displayName] for
  /// UI that always needs something to render.
  final String name;
  final String phone;

  factory CareManager.fromProfile(Map<String, dynamic> profile) {
    final manager = _firstMap([
      profile['care_manager'],
      profile['careManager'],
      profile['assigned_care_manager'],
      profile['assignedCareManager'],
      profile['care_team'],
    ]);
    final firstName = _string(manager['f_name']);
    final lastName = _string(manager['l_name']);
    return CareManager(
      name: _firstNonEmpty([
        manager['name'],
        manager['full_name'],
        '$firstName $lastName'.trim(),
        profile['care_manager_name'],
        profile['careManagerName'],
      ]),
      phone: _firstNonEmpty([
        manager['mobile'],
        manager['phone'],
        manager['contact_phone'],
        profile['care_manager_mobile'],
        profile['care_manager_phone'],
        profile['careManagerPhone'],
      ]),
    );
  }

  bool get hasName => name.isNotEmpty;

  String get displayName => hasName ? name : 'Care Manager';

  /// First token of the name, or empty when unknown.
  ///
  /// Deliberately does not fall back to [displayName] — a caller that wants to
  /// address the care manager by name must omit the name rather than render
  /// "Care" at the reader.
  String get firstName {
    if (!hasName) return '';
    return name.split(RegExp(r'\s+')).first;
  }

  String get initials {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return parts.isEmpty ? 'C' : parts[0][0].toUpperCase();
  }
}

String _string(Object? value) => value?.toString().trim() ?? '';

String _firstNonEmpty(List<Object?> values) {
  for (final value in values) {
    final text = _string(value);
    if (text.isNotEmpty) return text;
  }
  return '';
}

Map<String, dynamic> _firstMap(List<Object?> values) {
  for (final value in values) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
  }
  return const {};
}
