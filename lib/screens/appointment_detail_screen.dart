import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/network/api_client.dart';
import '../core/services/auth_service.dart';

const _brand = Color(0xFF2D1B8E);

class AppointmentDetailScreen extends StatefulWidget {
  final String requestId;
  final String doctorName;

  const AppointmentDetailScreen({
    super.key,
    required this.requestId,
    required this.doctorName,
  });

  @override
  State<AppointmentDetailScreen> createState() =>
      _AppointmentDetailScreenState();
}

class _AppointmentDetailScreenState extends State<AppointmentDetailScreen> {
  Map<String, dynamic>? _request;
  Map<String, dynamic>? _user;
  bool _isLoading = true;
  bool _isUpdating = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchDetail();
  }

  Future<void> _fetchDetail() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final token = await AuthService.instance.ensureAccessToken();
      final data = await ApiClient.instance.get(
        '/api/v1/doctor-requests/${widget.requestId}',
        token: token,
      );
      final detail = _extractDetail(data);
      if (!mounted) return;
      setState(() {
        _request = detail.$1;
        _user = detail.$2;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = e.toString().replaceFirst(RegExp(r'ApiException\(\d+\): '), '');
      });
    }
  }

  (Map<String, dynamic>?, Map<String, dynamic>?) _extractDetail(Map<String, dynamic> data) {
    final raw = data['data'];
    if (raw is Map) {
      final body = Map<String, dynamic>.from(raw);
      final request = body['request'] is Map
          ? Map<String, dynamic>.from(body['request'] as Map)
          : body['doctor_request'] is Map
              ? Map<String, dynamic>.from(body['doctor_request'] as Map)
              : body;
      final userContainer = body['user'];
      final user = userContainer is Map && userContainer['data'] is Map
          ? Map<String, dynamic>.from(userContainer['data'] as Map)
          : userContainer is Map
              ? Map<String, dynamic>.from(userContainer)
              : request['user'] is Map
                  ? Map<String, dynamic>.from(request['user'] as Map)
                  : null;
      return (request, user);
    }
    return (null, null);
  }

  Future<void> _updateStatus(String status, String reason) async {
    setState(() => _isUpdating = true);
    try {
      final token = await AuthService.instance.ensureAccessToken();
      await ApiClient.instance.patch(
        '/api/v1/doctor-appointments/${widget.requestId}/status',
        {'status': status, 'reason': reason},
        token: token,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(children: [
              const Icon(Icons.check_circle, color: Colors.white, size: 18),
              const SizedBox(width: 10),
              Text('Appointment marked as ${status[0].toUpperCase()}${status.substring(1)}'),
            ]),
            backgroundColor: status == 'cancelled'
                ? const Color(0xFFEF4444)
                : const Color(0xFF10B981),
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
          ),
        );
        await _fetchDetail();
        if (mounted) setState(() => _isUpdating = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUpdating = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 18),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  e.toString().replaceFirst(RegExp(r'ApiException\(\d+\): '), ''),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ]),
            backgroundColor: const Color(0xFFEF4444),
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    }
  }

  void _showStatusSheet(String action) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _StatusActionSheet(
        action: action,
        onConfirm: (reason) => _updateStatus(action, reason),
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────────────────

  String _fmt(String? iso) {
    if (iso == null || iso.isEmpty) return '—';
    try {
      final dt = DateTime.parse(iso).toLocal();
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      final hour =
          dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
      final min = dt.minute.toString().padLeft(2, '0');
      final ampm = dt.hour >= 12 ? 'PM' : 'AM';
      return '${months[dt.month - 1]} ${dt.day}, ${dt.year}  $hour:$min $ampm';
    } catch (_) {
      return iso;
    }
  }

  String _fmtDate(String? iso) {
    if (iso == null || iso.isEmpty) return '—';
    try {
      final dt = DateTime.parse(iso).toLocal();
      const months = [
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ];
      return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
    } catch (_) {
      return iso;
    }
  }

  Widget _statusBadge(String status) {
    final cfg = _statusConfig(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: cfg['bg'] as Color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cfg['border'] as Color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(cfg['icon'] as IconData,
              size: 13, color: cfg['fg'] as Color),
          const SizedBox(width: 5),
          Text(
            status[0].toUpperCase() + status.substring(1),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: cfg['fg'] as Color,
            ),
          ),
        ],
      ),
    );
  }

  Map<String, dynamic> _statusConfig(String status) {
    switch (status.toLowerCase()) {
      case 'scheduled':
        return {
          'bg': const Color(0xFFECFDF5),
          'border': const Color(0xFFA7F3D0),
          'fg': const Color(0xFF059669),
          'icon': Icons.event_available_rounded,
        };
      case 'complete':
      case 'completed':
        return {
          'bg': const Color(0xFFEFF6FF),
          'border': const Color(0xFFBFDBFE),
          'fg': const Color(0xFF3B82F6),
          'icon': Icons.verified_rounded,
        };
      case 'sent':
        return {
          'bg': const Color(0xFFFFFBEB),
          'border': const Color(0xFFFDE68A),
          'fg': const Color(0xFFF59E0B),
          'icon': Icons.schedule_rounded,
        };
      case 'cancelled':
        return {
          'bg': const Color(0xFFFEF2F2),
          'border': const Color(0xFFFECACA),
          'fg': const Color(0xFFEF4444),
          'icon': Icons.cancel_outlined,
        };
      default:
        return {
          'bg': const Color(0xFFF3F4F6),
          'border': const Color(0xFFE5E7EB),
          'fg': const Color(0xFF6B7280),
          'icon': Icons.info_outline,
        };
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final currentStatus = _request?['status']?.toString() ?? '';
    final isFinal = currentStatus == 'cancelled' ||
        currentStatus == 'complete' ||
        currentStatus == 'completed';

    return Scaffold(
      backgroundColor: const Color(0xFFF8F8FB),
      body: SafeArea(
        child: Column(
          children: [
            // App bar
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 20, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_ios_new_rounded,
                        size: 18, color: Color(0xFF1A1A2E)),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Appointment Details',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1A1A2E),
                          ),
                        ),
                        Text(
                          widget.doctorName,
                          style: const TextStyle(
                              fontSize: 12, color: Color(0xFF9CA3AF)),
                        ),
                      ],
                    ),
                  ),
                  // Refresh
                  GestureDetector(
                    onTap: _isLoading ? null : _fetchDetail,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border:
                            Border.all(color: const Color(0xFFE5E7EB)),
                      ),
                      child: const Icon(Icons.refresh_rounded,
                          color: _brand, size: 18),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Content
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: _brand))
                  : _error != null
                      ? _ErrorView(
                          error: _error!, onRetry: _fetchDetail)
                      : _request == null
                          ? const Center(
                              child: Text('No data found',
                                  style: TextStyle(
                                      color: Color(0xFF9CA3AF))))
                          : _DetailBody(
                              request: _request!,
                              user: _user,
                              statusBadge: _statusBadge,
                              fmt: _fmt,
                              fmtDate: _fmtDate,
                            ),
            ),
            // ── Action buttons ────────────────────────────────────────────
            if (!_isLoading && _request != null && !isFinal)
              _ActionBar(
                isUpdating: _isUpdating,
                onComplete: () => _showStatusSheet('complete'),
                onCancel: () => _showStatusSheet('cancelled'),
              ),
          ],
        ),
      ),
    );
  }
}

// ─── Action Bar ───────────────────────────────────────────────────────────────

class _ActionBar extends StatelessWidget {
  final bool isUpdating;
  final VoidCallback onComplete;
  final VoidCallback onCancel;

  const _ActionBar({
    required this.isUpdating,
    required this.onComplete,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFF3F4F6))),
      ),
      child: isUpdating
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(8),
                child: CircularProgressIndicator(color: _brand, strokeWidth: 2.5),
              ),
            )
          : Row(
              children: [
                // Cancel button
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onCancel,
                    icon: const Icon(Icons.cancel_outlined,
                        size: 16, color: Color(0xFFEF4444)),
                    label: const Text(
                      'Cancel',
                      style: TextStyle(
                          color: Color(0xFFEF4444),
                          fontWeight: FontWeight.w700),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFEF4444)),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Complete button
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: onComplete,
                    icon: const Icon(Icons.verified_rounded,
                        size: 16, color: Colors.white),
                    label: const Text(
                      'Complete',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

// ─── Status Action Sheet ──────────────────────────────────────────────────────

class _StatusActionSheet extends StatefulWidget {
  final String action; // 'complete' | 'cancelled'
  final Future<void> Function(String reason) onConfirm;

  const _StatusActionSheet({
    required this.action,
    required this.onConfirm,
  });

  @override
  State<_StatusActionSheet> createState() => _StatusActionSheetState();
}

class _StatusActionSheetState extends State<_StatusActionSheet> {
  final _reasonController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isSubmitting = false;

  bool get _isCancel => widget.action == 'cancelled';

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    await widget.onConfirm(_reasonController.text.trim());
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + bottomInset),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5E7EB),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
            // Icon + Title
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _isCancel
                        ? const Color(0xFFFEF2F2)
                        : const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _isCancel
                        ? Icons.cancel_outlined
                        : Icons.verified_rounded,
                    color: _isCancel
                        ? const Color(0xFFEF4444)
                        : const Color(0xFF10B981),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isCancel
                            ? 'Cancel Appointment'
                            : 'Complete Appointment',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1A1A2E),
                        ),
                      ),
                      Text(
                        _isCancel
                            ? 'Please provide a reason for cancellation.'
                            : 'Add any notes about the completion.',
                        style: const TextStyle(
                            fontSize: 12, color: Color(0xFF9CA3AF)),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close, color: Color(0xFF9CA3AF)),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 20),
            const Divider(color: Color(0xFFF3F4F6), height: 1),
            const SizedBox(height: 20),
            Text(
              _isCancel ? 'Reason for Cancellation' : 'Completion Notes',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF374151),
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _reasonController,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: _isCancel
                    ? 'e.g. Doctor emergency; needs reschedule.'
                    : 'e.g. Consultation completed successfully.',
                hintStyle: const TextStyle(
                    color: Color(0xFFD1D5DB), fontSize: 14),
                filled: true,
                fillColor: const Color(0xFFF9FAFB),
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: _isCancel
                        ? const Color(0xFFEF4444)
                        : _brand,
                    width: 1.5,
                  ),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFFEF4444)),
                ),
                focusedErrorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                      color: Color(0xFFEF4444), width: 1.5),
                ),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) {
                  return _isCancel
                      ? 'Please enter a reason'
                      : 'Please enter a note';
                }
                return null;
              },
            ),
            const SizedBox(height: 20),
            // Confirm button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isCancel
                      ? const Color(0xFFEF4444)
                      : const Color(0xFF10B981),
                  disabledBackgroundColor: (_isCancel
                          ? const Color(0xFFEF4444)
                          : const Color(0xFF10B981))
                      .withOpacity(0.6),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2.5),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _isCancel
                                ? Icons.cancel_outlined
                                : Icons.verified_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _isCancel
                                ? 'Confirm Cancellation'
                                : 'Mark as Complete',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Detail Body ──────────────────────────────────────────────────────────────

class _DetailBody extends StatelessWidget {
  final Map<String, dynamic> request;
  final Map<String, dynamic>? user;
  final Widget Function(String) statusBadge;
  final String Function(String?) fmt;
  final String Function(String?) fmtDate;

  const _DetailBody({
    required this.request,
    required this.user,
    required this.statusBadge,
    required this.fmt,
    required this.fmtDate,
  });

  @override
  Widget build(BuildContext context) {
    final status = request['status']?.toString() ?? 'sent';
    final scheduleDate = request['schedule_date']?.toString();
    final scheduleTime = request['schedule_time']?.toString();
    final scheduleDesc = request['schedule_description']?.toString() ?? '';
    final mode = request['mode']?.toString() ?? '';
    final meetingLink = request['meeting_link']?.toString() ?? '';
    final isScheduled = status.toLowerCase() == 'scheduled';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        // ── Hero card ──────────────────────────────────────────────────────
        _Card(
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDE9FF),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.person,
                        color: Color(0xFF9B8EC4), size: 30),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Doctor Appointment',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1A1A2E),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Requested ${fmt(request['created_at']?.toString())}',
                          style: const TextStyle(
                              fontSize: 11, color: Color(0xFF9CA3AF)),
                        ),
                      ],
                    ),
                  ),
                  statusBadge(status),
                ],
              ),
              if (isScheduled &&
                  (scheduleDate != null || scheduleTime != null)) ...[
                const SizedBox(height: 16),
                const Divider(color: Color(0xFFF3F4F6), height: 1),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2D1B8E), Color(0xFF4C35C9)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.event_rounded,
                          color: Colors.white, size: 22),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Scheduled For',
                            style: TextStyle(
                                fontSize: 11,
                                color: Colors.white70,
                                fontWeight: FontWeight.w500),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            scheduleDate != null
                                ? fmtDate(scheduleDate)
                                : '—',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          if (scheduleTime != null &&
                              scheduleTime.isNotEmpty)
                            Text(
                              'at $scheduleTime',
                              style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.white70,
                                  fontWeight: FontWeight.w500),
                            ),
                        ],
                      ),
                      const Spacer(),
                      if (mode.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                mode.toLowerCase() == 'virtual'
                                    ? Icons.videocam_outlined
                                    : Icons.location_on_outlined,
                                size: 13,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                mode[0].toUpperCase() + mode.substring(1),
                                style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ── Issue & Description ────────────────────────────────────────────
        _SectionHeader(
            icon: Icons.medical_information_outlined,
            label: 'Patient Issue'),
        _Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _InfoRow(
                label: 'Issue',
                value: request['patient_issue']?.toString() ?? '—',
                valueBold: true,
              ),
              if ((request['patient_description']?.toString() ?? '')
                  .isNotEmpty) ...[
                const SizedBox(height: 12),
                const Divider(color: Color(0xFFF3F4F6), height: 1),
                const SizedBox(height: 12),
                _InfoRow(
                  label: 'Description',
                  value:
                      request['patient_description']?.toString() ?? '—',
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // ── Schedule description ───────────────────────────────────────────
        if (scheduleDesc.isNotEmpty) ...[
          _SectionHeader(
              icon: Icons.notes_rounded, label: 'Schedule Notes'),
          _Card(
            child: _InfoRow(label: 'Notes', value: scheduleDesc),
          ),
          const SizedBox(height: 14),
        ],

        // ── Meeting link ───────────────────────────────────────────────────
        if (meetingLink.isNotEmpty) ...[
          _SectionHeader(
              icon: Icons.videocam_outlined, label: 'Meeting Link'),
          _Card(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    meetingLink,
                    style: const TextStyle(
                      fontSize: 13,
                      color: _brand,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                      decorationColor: _brand,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: meetingLink));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Row(children: [
                          Icon(Icons.check_circle,
                              color: Colors.white, size: 16),
                          SizedBox(width: 8),
                          Text('Link copied!'),
                        ]),
                        backgroundColor: const Color(0xFF10B981),
                        behavior: SnackBarBehavior.floating,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        margin: const EdgeInsets.all(16),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDE9FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.copy_rounded,
                        size: 16, color: _brand),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // ── Patient Info ───────────────────────────────────────────────────
        if (user != null) ...[
          _SectionHeader(
              icon: Icons.person_outline_rounded, label: 'Patient Info'),
          _Card(
            child: Column(
              children: [
                _InfoRow(
                  label: 'Name',
                  value:
                      '${user!['f_name'] ?? ''} ${user!['l_name'] ?? ''}'
                          .trim(),
                  valueBold: true,
                ),
                _Divider(),
                _InfoRow(
                    label: 'Email',
                    value: user!['email']?.toString() ?? '—'),
                _Divider(),
                _InfoRow(
                    label: 'Mobile',
                    value: user!['mobile']?.toString() ?? '—'),
                _Divider(),
                _InfoRow(
                    label: 'Gender',
                    value: user!['gender']?.toString() ?? '—'),
                _Divider(),
                _InfoRow(
                    label: 'Date of Birth',
                    value: user!['dob']?.toString() ?? '—'),
                _Divider(),
                _InfoRow(
                    label: 'Blood Group',
                    value: user!['blood_group']?.toString() ?? '—'),
                _Divider(),
                _InfoRow(
                    label: 'City',
                    value: user!['city']?.toString() ?? '—'),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // ── Emergency Contacts ─────────────────────────────────────────────
        if (user != null && user!['primaryEmergencyContact'] != null) ...[
          _SectionHeader(
              icon: Icons.emergency_outlined,
              label: 'Emergency Contact'),
          _Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ContactRow(
                  label: 'Primary',
                  contact: user!['primaryEmergencyContact']
                      as Map<String, dynamic>,
                ),
                if (user!['secondaryEmergencyContact'] != null &&
                    (user!['secondaryEmergencyContact']['name']
                            ?.toString()
                            .isNotEmpty ??
                        false)) ...[
                  _Divider(),
                  _ContactRow(
                    label: 'Secondary',
                    contact: user!['secondaryEmergencyContact']
                        as Map<String, dynamic>,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],

        // ── Request meta ───────────────────────────────────────────────────
        _SectionHeader(
            icon: Icons.info_outline_rounded, label: 'Request Info'),
        _Card(
          child: Column(
            children: [
              _InfoRow(
                  label: 'Request ID',
                  value: request['id']?.toString() ?? '—',
                  mono: true),
              _Divider(),
              _InfoRow(
                  label: 'Created',
                  value: fmt(request['created_at']?.toString())),
              _Divider(),
              _InfoRow(
                  label: 'Last Updated',
                  value: fmt(request['updated_at']?.toString())),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── Reusable widgets ─────────────────────────────────────────────────────────

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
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
      child: child,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final String label;
  const _SectionHeader({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 14, color: _brand),
          const SizedBox(width: 6),
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: _brand,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool valueBold;
  final bool mono;

  const _InfoRow({
    required this.label,
    required this.value,
    this.valueBold = false,
    this.mono = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: const TextStyle(
                  fontSize: 13, color: Color(0xFF9CA3AF)),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight:
                    valueBold ? FontWeight.w700 : FontWeight.w500,
                color: const Color(0xFF1A1A2E),
                fontFamily: mono ? 'monospace' : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Divider(color: Color(0xFFF3F4F6), height: 1),
    );
  }
}

class _ContactRow extends StatelessWidget {
  final String label;
  final Map<String, dynamic> contact;
  const _ContactRow({required this.label, required this.contact});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Color(0xFF9CA3AF),
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 6),
        _InfoRow(
            label: 'Name',
            value: contact['name']?.toString() ?? '—',
            valueBold: true),
        _InfoRow(
            label: 'Relationship',
            value: contact['relationship']?.toString() ?? '—'),
        _InfoRow(
            label: 'Mobile',
            value: contact['mobile']?.toString() ?? '—'),
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off_rounded,
                size: 52, color: Color(0xFFD1D5DB)),
            const SizedBox(height: 14),
            const Text(
              'Failed to load details',
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: Color(0xFF1A1A2E)),
            ),
            const SizedBox(height: 6),
            Text(
              error,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 12, color: Color(0xFF9CA3AF)),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Retry'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _brand,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
