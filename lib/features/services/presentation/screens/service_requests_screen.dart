import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/health_services_api.dart';
import '../provider/services_provider.dart';
const _brand = Color(0xFF4B1FBF);
const _bg = Color(0xFFFAF9FE);
const _ink = Color(0xFF11111A);
const _muted = Color(0xFF828092);
const _line = Color(0xFFE9E6F1);
const _ok = Color(0xFF15915D);
const _warn = Color(0xFFB5781B);

class ServiceRequestsScreen extends ConsumerStatefulWidget {
  const ServiceRequestsScreen({super.key});

  @override
  ConsumerState<ServiceRequestsScreen> createState() => _ServiceRequestsScreenState();
}

class _ServiceRequestsScreenState extends ConsumerState<ServiceRequestsScreen> {
  bool _loading = true;
  String _error = '';
  int _tab = 0;
  List<ServiceRequestItem> _requests = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(serviceRequestsProvider.notifier).fetchRequests();
    });
  }

  Future<void> _loadRequests() async {
    await ref.read(serviceRequestsProvider.notifier).fetchRequests();
  }

  List<ServiceRequestItem> get _visibleRequests {
    final active = _requests.where((item) => !_isPastStatus(item.status));
    final past = _requests.where((item) => _isPastStatus(item.status));
    return (_tab == 0 ? active : past).toList();
  }

  void _openCatalog() {
    Navigator.maybePop(context);
  }

  void _openDetail(ServiceRequestItem request) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ServiceRequestDetailScreen(
          requestId: request.id,
          initialRequest: request,
        ),
      ),
    ).then((_) => _loadRequests());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(serviceRequestsProvider);
    _loading = state.isLoading;
    _error = state.error ?? '';
    _requests = state.requests;

    final activeCount = _requests
        .where((item) => !_isPastStatus(item.status))
        .length;
    final pastCount = _requests.length - activeCount;

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: RefreshIndicator(
          color: _brand,
          onRefresh: _loadRequests,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'My Services',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 38,
                        fontWeight: FontWeight.w900,
                        height: 1,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: _openCatalog,
                    behavior: HitTestBehavior.opaque,
                    child: Container(
                      width: 54,
                      height: 54,
                      decoration: const BoxDecoration(
                        color: _brand,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.add,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  _TabPill(
                    selected: _tab == 0,
                    label: 'Active · $activeCount',
                    onTap: () => setState(() => _tab = 0),
                  ),
                  const SizedBox(width: 12),
                  _TabPill(
                    selected: _tab == 1,
                    label: 'Past · $pastCount',
                    onTap: () => setState(() => _tab = 1),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              if (_loading)
                const _StatePanel.loading()
              else if (_error.isNotEmpty)
                _StatePanel.error(message: _error, onRetry: _loadRequests)
              else if (_visibleRequests.isEmpty)
                const _StatePanel.empty()
              else
                ..._visibleRequests.map(
                  (request) => Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _RequestCard(
                      request: request,
                      onTap: () => _openDetail(request),
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              const _FootNote(),
            ],
          ),
        ),
      ),
    );
  }
}

class ServiceRequestDetailScreen extends ConsumerStatefulWidget {
  final String requestId;
  final ServiceRequestItem? initialRequest;

  const ServiceRequestDetailScreen({
    super.key,
    required this.requestId,
    this.initialRequest,
  });

  @override
  ConsumerState<ServiceRequestDetailScreen> createState() =>
      _ServiceRequestDetailScreenState();
}

class _ServiceRequestDetailScreenState
    extends ConsumerState<ServiceRequestDetailScreen> {
  bool _loading = true;
  String _error = '';
  ServiceRequestDetail? _detail;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(serviceRequestsProvider.notifier).fetchRequestDetail(widget.requestId);
    });
  }

  Future<void> _loadDetail() async {
    await ref.read(serviceRequestsProvider.notifier).fetchRequestDetail(widget.requestId);
  }

  ServiceRequestItem get _request =>
      _detail?.request ?? widget.initialRequest ?? ServiceRequestItem.empty();

  HealthServiceItem? get _service => _detail?.service;

  HealthProviderItem? get _provider => _detail?.provider;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(serviceRequestsProvider);
    _loading = state.isLoading;
    _error = state.error ?? '';
    _detail = state.requestDetails[widget.requestId];

    final request = _request;
    final title = _service?.title.isNotEmpty == true
        ? _service!.title
        : request.serviceTitle.isNotEmpty
        ? request.serviceTitle
        : 'Service request';
    final providerName = request.serviceProviderName.isNotEmpty
        ? request.serviceProviderName
        : _provider?.name ?? '';
    final providerPhone = request.serviceProviderPhone.isNotEmpty
        ? request.serviceProviderPhone
        : _provider?.contactPhone ?? '';
    final scheduled = _formatDateTime(request.scheduledAt);
    final preferred = _formatPreferred(
      request.preferredStartDate,
      request.preferredTime,
    );
    final when = scheduled.isNotEmpty ? scheduled : preferred;
    final delivery = request.deliveryMode.isNotEmpty
        ? request.deliveryMode
        : request.preferredDeliveryMode;

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Stack(
          children: [
            RefreshIndicator(
              color: _brand,
              onRefresh: _loadDetail,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 112),
                children: [
                  Row(
                    children: [
                      _RoundIconButton(
                        icon: Icons.chevron_left,
                        onTap: () => Navigator.maybePop(context),
                      ),
                      const Spacer(),
                      _RoundIconButton(icon: Icons.more_horiz, onTap: () {}),
                    ],
                  ),
                  const SizedBox(height: 22),
                  _StatusBadge(status: request.status),
                  const SizedBox(height: 18),
                  Text(
                    title,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    request.patientName.isNotEmpty
                        ? 'For ${request.patientName}'
                        : 'For selected family member',
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _ScheduleBand(
                    when: when.isNotEmpty ? when : 'Care Manager arranging',
                    delivery: _deliveryLabel(delivery),
                  ),
                  const SizedBox(height: 26),
                  if (_loading) const LinearProgressIndicator(color: _brand),
                  if (_error.isNotEmpty) ...[
                    _StatePanel.error(message: _error, onRetry: _loadDetail),
                    const SizedBox(height: 18),
                  ],
                  const _SectionHeading('Provider'),
                  const SizedBox(height: 12),
                  _ProviderTile(
                    name: providerName.isNotEmpty
                        ? providerName
                        : 'Provider matching',
                    subtitle: providerName.isNotEmpty
                        ? _providerSubtitle(request)
                        : 'Your Care Manager will assign the best-fit provider.',
                    phone: providerPhone,
                  ),
                  const SizedBox(height: 26),
                  const _SectionHeading('Progress'),
                  const SizedBox(height: 12),
                  _TimelineCard(request: request),
                  if (request.patientNotes.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    const _SectionHeading('Your notes'),
                    const SizedBox(height: 10),
                    _NoteBox(text: request.patientNotes),
                  ],
                  if (request.cancellationReason.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    const _SectionHeading('Cancellation reason'),
                    const SizedBox(height: 10),
                    _NoteBox(text: request.cancellationReason, alert: true),
                  ],
                  const SizedBox(height: 22),
                  const _CareManagerInfo(),
                ],
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: _DetailBottomBar(
                canCancel: !_isPastStatus(request.status),
                onMessage: () =>
                    _showInfo('Care Manager chat will be available soon.'),
                onCancel: () => _showInfo(
                  'Cancellation is handled by your Care Manager for now.',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showInfo(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _RequestCard extends StatelessWidget {
  final ServiceRequestItem request;
  final VoidCallback onTap;

  const _RequestCard({required this.request, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final title = request.serviceTitle.isEmpty
        ? 'Service request'
        : request.serviceTitle;
    final delivery = request.deliveryMode.isNotEmpty
        ? request.deliveryMode
        : request.preferredDeliveryMode;
    final schedule = request.scheduledAt.isNotEmpty
        ? _formatDateTime(request.scheduledAt)
        : _formatPreferred(request.preferredStartDate, request.preferredTime);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2E244D).withValues(alpha: 0.06),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _IconBadge(type: request.serviceType),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _ink,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            height: 1.12,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 12,
                          runSpacing: 6,
                          children: [
                            if (delivery.isNotEmpty)
                              _InlineMeta(
                                icon: _deliveryIcon(delivery),
                                text: _deliveryLabel(delivery),
                              ),
                            if (schedule.isNotEmpty)
                              _InlineMeta(
                                icon: Icons.schedule_outlined,
                                text: schedule,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  _StatusBadge(status: request.status),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 11, 16, 13),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: _line)),
              ),
              child: Row(
                children: [
                  Icon(
                    request.serviceProviderName.isNotEmpty
                        ? Icons.business_outlined
                        : Icons.pending_actions_outlined,
                    color: _muted,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      request.serviceProviderName.isNotEmpty
                          ? request.serviceProviderName
                          : _statusHelperText(request.status),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Text(
                    'Details',
                    style: TextStyle(
                      color: _brand,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(width: 5),
                  const Icon(Icons.chevron_right, color: _brand, size: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineCard extends StatelessWidget {
  final ServiceRequestItem request;

  const _TimelineCard({required this.request});

  @override
  Widget build(BuildContext context) {
    final steps = _timelineSteps(request);
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _line),
      ),
      child: Column(
        children: List.generate(steps.length, (index) {
          final step = steps[index];
          final isLast = index == steps.length - 1;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: step.complete
                          ? _ok
                          : step.active
                          ? _brand
                          : const Color(0xFFF2EFF7),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: step.complete || step.active
                            ? Colors.transparent
                            : const Color(0xFFD9D5E3),
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      step.complete
                          ? Icons.check
                          : step.active
                          ? Icons.circle
                          : Icons.circle_outlined,
                      color: step.complete || step.active
                          ? Colors.white
                          : const Color(0xFFC4BED0),
                      size: step.active ? 10 : 16,
                    ),
                  ),
                  if (!isLast)
                    Container(
                      width: 2,
                      height: 46,
                      color: step.complete ? _ok : _line,
                    ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: isLast ? 8 : 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        step.title,
                        style: TextStyle(
                          color: step.active || step.complete ? _ink : _muted,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        step.subtitle,
                        style: const TextStyle(
                          color: _muted,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _DetailBottomBar extends StatelessWidget {
  final bool canCancel;
  final VoidCallback onMessage;
  final VoidCallback onCancel;

  const _DetailBottomBar({
    required this.canCancel,
    required this.onMessage,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        18,
        12,
        18,
        12 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: _line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: onMessage,
              icon: const Icon(Icons.chat_bubble_outline, size: 18),
              label: const Text('Message Care Manager'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _ink,
                minimumSize: const Size.fromHeight(50),
                side: const BorderSide(color: _line),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
          if (canCancel) ...[
            const SizedBox(width: 10),
            TextButton(
              onPressed: onCancel,
              child: const Text(
                'Cancel request',
                style: TextStyle(
                  color: Color(0xFFC0362C),
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ScheduleBand extends StatelessWidget {
  final String when;
  final String delivery;

  const _ScheduleBand({required this.when, required this.delivery});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      decoration: BoxDecoration(
        color: _brand,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: _BandValue(label: 'When', value: when),
          ),
          Container(width: 1, height: 44, color: Colors.white24),
          const SizedBox(width: 18),
          Expanded(
            child: _BandValue(label: 'Delivery', value: delivery),
          ),
        ],
      ),
    );
  }
}

class _BandValue extends StatelessWidget {
  final String label;
  final String value;

  const _BandValue({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w900,
            height: 1.12,
          ),
        ),
      ],
    );
  }
}

class _ProviderTile extends StatelessWidget {
  final String name;
  final String subtitle;
  final String phone;

  const _ProviderTile({
    required this.name,
    required this.subtitle,
    required this.phone,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _line),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFF0EAFF),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.business_outlined, color: _brand, size: 27),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (phone.isNotEmpty)
            const Icon(Icons.phone_outlined, color: _brand, size: 23),
        ],
      ),
    );
  }
}

class _StatePanel extends StatelessWidget {
  final String message;
  final IconData icon;
  final VoidCallback? onRetry;
  final bool loading;

  const _StatePanel.loading()
    : message = 'Loading service requests...',
      icon = Icons.sync,
      onRetry = null,
      loading = true;

  const _StatePanel.empty()
    : message = 'No service requests here yet.',
      icon = Icons.medical_services_outlined,
      onRetry = null,
      loading = false;

  const _StatePanel.error({required this.message, required this.onRetry})
    : icon = Icons.error_outline,
      loading = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
      ),
      child: Column(
        children: [
          if (loading)
            const CircularProgressIndicator(color: _brand)
          else
            Icon(icon, color: _muted, size: 32),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _muted,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 10),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  final bool selected;
  final String label;
  final VoidCallback onTap;

  const _TabPill({
    required this.selected,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? _ink : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: selected ? _ink : _line),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : _muted,
            fontSize: 15,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;

  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            _title(status),
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  final String type;

  const _IconBadge({required this.type});

  @override
  Widget build(BuildContext context) {
    final icon = _serviceIcon(type);
    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: const Color(0xFFE4F4F1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(icon, color: const Color(0xFF168C78), size: 27),
    );
  }
}

class _InlineMeta extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InlineMeta({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: _muted, size: 15),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(
            color: _muted,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _RoundIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: const Color(0xFF5F5B6E), size: 22),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  final String text;

  const _SectionHeading(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: _ink,
        fontSize: 19,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}

class _NoteBox extends StatelessWidget {
  final String text;
  final bool alert;

  const _NoteBox({required this.text, this.alert = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: alert ? const Color(0xFFFFF1F1) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: alert ? const Color(0xFFFFD4D4) : _line),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: alert ? const Color(0xFF8F2222) : _muted,
          fontSize: 14,
          fontWeight: FontWeight.w700,
          height: 1.4,
        ),
      ),
    );
  }
}

class _CareManagerInfo extends StatelessWidget {
  const _CareManagerInfo();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF1E9FF),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.health_and_safety_outlined, color: _brand, size: 20),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Your Care Manager arranges everything end-to-end. You will be notified as each request is confirmed and completed.',
              style: TextStyle(
                color: Color(0xFF6E6680),
                fontSize: 14,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FootNote extends StatelessWidget {
  const _FootNote();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 18),
      child: Text(
        'You will be notified as each request is confirmed and completed.',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Color(0xFFA29DAC),
          fontSize: 14,
          fontWeight: FontWeight.w600,
          height: 1.4,
        ),
      ),
    );
  }
}

class _TimelineStep {
  final String title;
  final String subtitle;
  final bool complete;
  final bool active;

  const _TimelineStep({
    required this.title,
    required this.subtitle,
    required this.complete,
    required this.active,
  });
}

List<_TimelineStep> _timelineSteps(ServiceRequestItem request) {
  final status = request.status.toLowerCase();
  final created = _formatDateTime(request.createdAt);
  final scheduled = _formatDateTime(request.scheduledAt);
  final expected = _formatDateTime(request.resultExpectedAt);
  final isConfirmed = [
    'confirmed',
    'in_progress',
    'completed',
    'complete',
  ].contains(status);
  final isInProgress = [
    'in_progress',
    'completed',
    'complete',
  ].contains(status);
  final isDone = ['completed', 'complete'].contains(status);
  final isCancelled = ['cancelled', 'no_show'].contains(status);

  if (isCancelled) {
    return [
      _TimelineStep(
        title: 'Requested',
        subtitle: created.isEmpty ? 'Request submitted' : created,
        complete: true,
        active: false,
      ),
      _TimelineStep(
        title: _title(status),
        subtitle: request.cancellationReason.isEmpty
            ? 'Request closed'
            : request.cancellationReason,
        complete: false,
        active: true,
      ),
    ];
  }

  return [
    _TimelineStep(
      title: 'Requested',
      subtitle: created.isEmpty ? 'Request submitted' : created,
      complete: true,
      active: false,
    ),
    _TimelineStep(
      title: 'Confirmed by Care Manager',
      subtitle: scheduled.isEmpty ? 'Waiting for confirmation' : scheduled,
      complete: isConfirmed,
      active: status == 'pending',
    ),
    _TimelineStep(
      title: 'Service delivery',
      subtitle: scheduled.isEmpty ? 'Scheduled after confirmation' : scheduled,
      complete: isInProgress,
      active: isConfirmed && !isInProgress,
    ),
    _TimelineStep(
      title: request.serviceType == 'labs' ? 'Results ready' : 'Completed',
      subtitle: expected.isEmpty ? 'Care Manager will update you' : expected,
      complete: isDone,
      active: isInProgress && !isDone,
    ),
  ];
}

bool _isPastStatus(String status) {
  return [
    'completed',
    'complete',
    'cancelled',
    'no_show',
  ].contains(status.toLowerCase());
}

Color _statusColor(String status) {
  switch (status.toLowerCase()) {
    case 'confirmed':
    case 'in_progress':
      return _brand;
    case 'completed':
    case 'complete':
      return _ok;
    case 'cancelled':
    case 'no_show':
      return const Color(0xFFC0362C);
    case 'pending':
    default:
      return _warn;
  }
}

String _statusHelperText(String status) {
  switch (status.toLowerCase()) {
    case 'confirmed':
      return 'Scheduled by your Care Manager';
    case 'in_progress':
      return 'Service is currently in progress';
    case 'completed':
    case 'complete':
      return 'Service completed';
    case 'cancelled':
      return 'Request cancelled';
    default:
      return 'Care Manager arranging dates';
  }
}

String _providerSubtitle(ServiceRequestItem request) {
  final parts = [
    if (request.address.isNotEmpty) request.address,
    if (request.deliveryMode.isNotEmpty) _deliveryLabel(request.deliveryMode),
  ];
  return parts.isEmpty ? 'Assigned provider' : parts.join(' · ');
}

String _formatPreferred(String date, String time) {
  final formattedDate = _formatDate(date);
  final formattedTime = _formatTime(time);
  final parts = [
    if (formattedDate.isNotEmpty) formattedDate,
    if (formattedTime.isNotEmpty) formattedTime,
  ];
  return parts.join(' · ');
}

String _formatDateTime(String value) {
  if (value.isEmpty) return '';
  try {
    final date = DateTime.parse(value).toLocal();
    return '${_weekday(date)} ${date.day} ${_month(date)} · ${_clock(date)}';
  } catch (_) {
    return value;
  }
}

String _formatDate(String value) {
  if (value.isEmpty) return '';
  try {
    final date = DateTime.parse(value).toLocal();
    return '${_weekday(date)} ${date.day} ${_month(date)}';
  } catch (_) {
    return value;
  }
}

String _formatTime(String value) {
  if (value.isEmpty) return '';
  if (RegExp(r'^\d{2}:\d{2}').hasMatch(value)) {
    final parts = value.split(':');
    final hour = int.tryParse(parts[0]) ?? 0;
    final minute = int.tryParse(parts[1]) ?? 0;
    final date = DateTime(2026, 1, 1, hour, minute);
    return _clock(date);
  }
  return _title(value);
}

String _clock(DateTime date) {
  final hour = date.hour == 0
      ? 12
      : date.hour > 12
      ? date.hour - 12
      : date.hour;
  final minute = date.minute.toString().padLeft(2, '0');
  final suffix = date.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $suffix';
}

String _weekday(DateTime date) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return days[date.weekday - 1];
}

String _month(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return months[date.month - 1];
}

String _title(String value) {
  final normalized = value.replaceAll('_', ' ').trim();
  if (normalized.isEmpty) return 'Pending';
  return normalized
      .split(' ')
      .where((part) => part.isNotEmpty)
      .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');
}

IconData _serviceIcon(String type) {
  switch (type) {
    case 'labs':
    case 'diagnostics':
      return Icons.science_outlined;
    case 'preventive':
      return Icons.health_and_safety_outlined;
    case 'home_care':
      return Icons.home_outlined;
    case 'nutrition':
      return Icons.restaurant_outlined;
    case 'mental_health':
      return Icons.favorite_border;
    case 'physiotherapy':
      return Icons.accessibility_new_outlined;
    case 'specialist':
      return Icons.medical_services_outlined;
    default:
      return Icons.medical_services_outlined;
  }
}

IconData _deliveryIcon(String mode) {
  switch (mode) {
    case 'at_lab':
      return Icons.science_outlined;
    case 'online':
      return Icons.videocam_outlined;
    case 'in_clinic':
      return Icons.local_hospital_outlined;
    case 'at_venue':
      return Icons.location_on_outlined;
    case 'home_visit':
    default:
      return Icons.home_outlined;
  }
}

String _deliveryLabel(String mode) {
  switch (mode) {
    case 'at_lab':
      return 'At lab';
    case 'at_venue':
      return 'At venue';
    case 'online':
      return 'Online';
    case 'in_clinic':
      return 'In clinic';
    case 'home_visit':
      return 'Home visit';
    default:
      final label = mode.replaceAll('_', ' ').trim();
      return label.isEmpty ? 'Care manager scheduled' : _title(label);
  }
}
