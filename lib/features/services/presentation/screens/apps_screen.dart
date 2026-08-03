import 'package:flutter/material.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/health_services_api.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../provider/services_provider.dart';
import 'service_detail_screen.dart';
import 'service_requests_screen.dart';
import 'wearables_screen.dart';

const _brand = Color(0xFF4B1FBF);
const _bg = Color(0xFFFAF9FE);
const _ink = Color(0xFF11111A);
const _muted = Color(0xFF828092);
const _line = Color(0xFFE9E6F1);

class AppsScreen extends ConsumerStatefulWidget {
  const AppsScreen({super.key});

  @override
  ConsumerState<AppsScreen> createState() => _AppsScreenState();
}

class _AppsScreenState extends ConsumerState<AppsScreen> {
  int _categoryIndex = 0;
  bool _loading = true;
  String _error = '';
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  List<HealthServiceItem> _apiServices = [];
  List<ServiceRequestItem> _requests = [];

  static const _categories = [
    _ServiceCategory('All', null),
    _ServiceCategory('Labs', 'labs'),
    _ServiceCategory('Preventive', 'preventive'),
    _ServiceCategory('Wellness', 'wellness'),
    _ServiceCategory('Home Care', 'home_care'),
    _ServiceCategory('Diagnostics', 'diagnostics'),
    _ServiceCategory('Specialist', 'specialist'),
    _ServiceCategory('Physio', 'physiotherapy'),
    _ServiceCategory('Nutrition', 'nutrition'),
    _ServiceCategory('Mental Health', 'mental_health'),
  ];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
      });
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadServices();
      ref.read(serviceRequestsProvider.notifier).fetchRequests();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadServices() async {
    final selected = _categories[_categoryIndex];
    if (!mounted) return;
    await ref.read(servicesProvider.notifier).fetchServices(
      type: selected.type,
      status: 'active',
    );
  }

  List<_Service> get _visibleServices {
    var services = _apiServices.map(_Service.fromApi).toList();
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      services = services.where((s) => 
        s.title.toLowerCase().contains(query) || 
        s.category.toLowerCase().contains(query)).toList();
    }
    return services;
  }

  void _openService(_Service service) {
    if (service.title == 'Wearables') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const WearablesScreen()),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ServiceDetailScreen(
          serviceId: service.id,
          title: service.title,
          subtitle: service.subtitle,
          category: service.category,
          badge: service.badge,
          heroLabel: service.heroLabel,
          icon: service.icon,
          color: service.color,
          tint: service.tint,
          priceLabel: service.priceLabel,
          durationLabel: service.durationLabel,
          description: service.description,
          highlights: service.highlights,
          deliveryModes: service.deliveryModes,
          preparationInstructions: service.preparationInstructions,
          imageUrl: service.imageUrl,
          media: service.media,
        ),
      ),
    );
  }

  void _openRequest(ServiceRequestItem request) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ServiceRequestDetailScreen(
          requestId: request.id,
          initialRequest: request,
        ),
      ),
    ).then((_) => _loadServices());
  }

  void _openMyServices() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ServiceRequestsScreen()),
    ).then((_) => _loadServices());
  }

  @override
  Widget build(BuildContext context) {
    final servicesState = ref.watch(servicesProvider);
    final requestsState = ref.watch(serviceRequestsProvider);
    
    _loading = servicesState.isLoading;
    _error = servicesState.error ?? '';
    _apiServices = servicesState.services;
    _requests = requestsState.requests;
    
    final featured = _visibleServices
        .where((service) => service.featured || service.recommended)
        .toList();

    return Scaffold(
      backgroundColor: _bg,
      appBar: const AppTopBar(
        showBackButton: false,
        titleText: 'Services',
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.search, color: Color(0xFF9CA3AF), size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                style: const TextStyle(fontSize: 14),
                                decoration: const InputDecoration(
                                  hintText: 'Search services, categories...',
                                  hintStyle: TextStyle(color: Color(0xFFD1D5DB), fontSize: 14),
                                  border: InputBorder.none,
                                  isDense: true,
                                  contentPadding: EdgeInsets.symmetric(vertical: 12),
                                ),
                              ),
                            ),
                            const Icon(Icons.tune, color: Color(0xFF9CA3AF), size: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(0, 16, 0, 24),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate.fixed([
                        _CategoryBar(
                          categories: _categories,
                          selectedIndex: _categoryIndex,
                          onSelected: (index) {
                            setState(() => _categoryIndex = index);
                            _loadServices();
                          },
                        ),
                        const SizedBox(height: 32),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20),
                          child: _SectionTitle('Featured & recommended'),
                        ),
                        const SizedBox(height: 18),
                        if (_loading)
                          const _LoadingPanel()
                        else if (_error.isNotEmpty)
                          _ErrorPanel(message: _error, onRetry: _loadServices)
                        else
                          SizedBox(
                            height: 340,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              itemCount:
                                  (featured.isEmpty
                                          ? _visibleServices
                                          : featured)
                                      .length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(width: 14),
                              itemBuilder: (context, index) {
                                final list = featured.isEmpty
                                    ? _visibleServices
                                    : featured;
                                final service = list[index];
                                return _FeaturedCard(
                                  service: service,
                                  highlightAsRecommended: index.isOdd,
                                  onTap: () => _openService(service),
                                );
                              },
                            ),
                          ),
                        const SizedBox(height: 32),
                        if (!_loading &&
                            _error.isEmpty &&
                            _requests.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Row(
                              children: [
                                const Expanded(
                                  child: _SectionTitle('My service requests'),
                                ),
                                TextButton(
                                  onPressed: _openMyServices,
                                  child: const Text(
                                    'View all',
                                    style: TextStyle(
                                      color: _brand,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            height: 220,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              itemCount: _requests.take(5).length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(width: 12),
                              itemBuilder: (context, index) {
                                final request = _requests[index];
                                return _RequestPreviewCard(
                                  request: request,
                                  onTap: () => _openRequest(request),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 32),
                        ],
                        const Padding(
                          padding: EdgeInsets.only(right: 20),
                          child: _SectionTitle('All services'),
                        ),
                        const SizedBox(height: 18),
                      ]),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          if (_loading || _error.isNotEmpty) {
                            return const SizedBox.shrink();
                          }
                          if (_visibleServices.isEmpty) {
                            return const _EmptyServicesPanel();
                          }
                          if (index.isOdd) return const SizedBox(height: 12);
                          final service = _visibleServices[index ~/ 2];
                          return _ServiceTile(
                            service: service,
                            onTap: () => _openService(service),
                          );
                        },
                        childCount: _loading || _error.isNotEmpty
                            ? 0
                            : _visibleServices.isEmpty
                            ? 1
                            : _visibleServices.length * 2 - 1,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          ],
        ),
      ),
    );
  }
}

class _CategoryBar extends StatelessWidget {
  final List<_ServiceCategory> categories;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const _CategoryBar({
    required this.categories,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: categories.length,
        separatorBuilder: (context, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final selected = selectedIndex == index;
          return GestureDetector(
            onTap: () => onSelected(index),
            behavior: HitTestBehavior.opaque,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? _brand : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: selected ? _brand : const Color(0xFFE5E7EB),
                ),
              ),
              child: Text(
                categories[index].label,
                style: TextStyle(
                  color: selected ? Colors.white : _muted,
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.bold : FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _LoadingPanel extends StatelessWidget {
  const _LoadingPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 160,
      margin: const EdgeInsets.only(right: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _line),
      ),
      child: const Center(child: CircularProgressIndicator(color: _brand)),
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorPanel({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 20),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F1),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFFFD4D4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Color(0xFFD33333)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFF8F2222),
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

class _EmptyServicesPanel extends StatelessWidget {
  const _EmptyServicesPanel();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _line),
      ),
      child: const Column(
        children: [
          Icon(Icons.search_off_outlined, color: _muted, size: 34),
          SizedBox(height: 10),
          Text(
            'No services found',
            style: TextStyle(
              color: _ink,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Try another category or check again later.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _muted,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: Color(0xFF5F5B6E),
        fontSize: 19,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}

class _RequestPreviewCard extends StatelessWidget {
  final ServiceRequestItem request;
  final VoidCallback onTap;

  const _RequestPreviewCard({required this.request, required this.onTap});

  IconData _serviceIcon() {
    switch (request.serviceType.toLowerCase()) {
      case 'labs':
      case 'diagnostics':
        return Icons.science_outlined;
      case 'doctor':
      case 'consultation':
        return Icons.medical_services_outlined;
      case 'home_care':
      case 'homecare':
        return Icons.home_outlined;
      case 'pharmacy':
        return Icons.local_pharmacy_outlined;
      case 'physiotherapy':
        return Icons.self_improvement_outlined;
      case 'mental_health':
        return Icons.psychology_outlined;
      default:
        return Icons.health_and_safety_outlined;
    }
  }

  String _formatDate(String raw) {
    if (raw.isEmpty) return '';
    try {
      final dt = DateTime.parse(raw).toLocal();
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
    } catch (_) {
      return raw;
    }
  }

  @override
  Widget build(BuildContext context) {
    final formattedDate = _formatDate(request.preferredStartDate);
    final title = request.serviceTitle.isEmpty ? 'Service Request' : request.serviceTitle;
    final notes = request.patientNotes;
    final mode = request.preferredDeliveryMode.isNotEmpty
        ? request.preferredDeliveryMode
        : request.deliveryMode;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 270,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2E244D).withValues(alpha: 0.06),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon avatar + status badge
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0EAFF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(_serviceIcon(), color: _brand, size: 20),
                ),
                const Spacer(),
                _MiniStatus(text: request.status),
              ],
            ),
            const SizedBox(height: 12),
            // Title
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _ink,
                fontSize: 15,
                fontWeight: FontWeight.w800,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 8),
            // Date + time
            if (formattedDate.isNotEmpty || request.preferredTime.isNotEmpty)
              Row(
                children: [
                  const Icon(Icons.calendar_today_outlined, size: 13, color: _muted),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      [
                        if (formattedDate.isNotEmpty) formattedDate,
                        if (request.preferredTime.isNotEmpty)
                          '${request.preferredTime[0].toUpperCase()}${request.preferredTime.substring(1)}',
                      ].join('  ·  '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            // Delivery mode
            if (mode.isNotEmpty) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    mode.toLowerCase().contains('home')
                        ? Icons.home_outlined
                        : mode.toLowerCase().contains('online')
                            ? Icons.videocam_outlined
                            : Icons.local_hospital_outlined,
                    size: 13,
                    color: _muted,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    mode.replaceAll('_', ' '),
                    style: const TextStyle(color: _muted, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ],
            // Notes
            if (notes.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(height: 1, color: _line),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.notes_outlined, size: 13, color: _muted),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      notes,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Color(0xFF6F6B7B), fontSize: 12, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            // View details footer
            const Row(
              children: [
                Text(
                  'View details',
                  style: TextStyle(color: _brand, fontSize: 12, fontWeight: FontWeight.w700),
                ),
                SizedBox(width: 2),
                Icon(Icons.arrow_forward_rounded, size: 13, color: _brand),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniStatus extends StatelessWidget {
  final String text;

  const _MiniStatus({required this.text});

  (Color bg, Color fg, IconData icon) get _style {
    switch (text.toLowerCase()) {
      case 'completed':
      case 'done':
        return (const Color(0xFFE6FAF0), const Color(0xFF0A7E53), Icons.check_circle_outline_rounded);
      case 'cancelled':
      case 'canceled':
        return (const Color(0xFFFFEDED), const Color(0xFFD93025), Icons.cancel_outlined);
      case 'in_progress':
      case 'inprogress':
      case 'scheduled':
        return (const Color(0xFFFFF4E0), const Color(0xFFB05A00), Icons.schedule_rounded);
      default:
        return (const Color(0xFFF0EAFF), _brand, Icons.hourglass_top_rounded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon) = _style;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: fg),
          const SizedBox(width: 4),
          Text(
            text.replaceAll('_', ' '),
            style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  final _Service service;
  final bool highlightAsRecommended;
  final VoidCallback onTap;

  const _FeaturedCard({
    required this.service,
    required this.highlightAsRecommended,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 285,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2E244D).withValues(alpha: 0.09),
              blurRadius: 16,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 145,
              width: double.infinity,
              child: ClipRect(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (service.imageUrl.isNotEmpty)
                      Image.network(
                        service.imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            CustomPaint(painter: _PatternPainter()),
                      )
                    else
                      CustomPaint(painter: _PatternPainter()),
                    Container(
                      color: service.imageUrl.isNotEmpty
                          ? Colors.black.withValues(alpha: 0.12)
                          : Colors.white.withValues(alpha: 0.16),
                    ),
                    Positioned(
                      top: 18,
                      left: 18,
                      child: _TopLabel(
                        text: highlightAsRecommended
                            ? 'Recommended'
                            : 'Featured',
                        color: highlightAsRecommended
                            ? const Color(0xFF15915D)
                            : _brand,
                      ),
                    ),
                    Center(
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 185),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          service.heroLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _brand,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'monospace',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _CategoryBadge(service: service),
                    const SizedBox(height: 14),
                    Text(
                      service.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _ink,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      service.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        height: 1.35,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        _StatusPill(text: service.badge),
                        const Spacer(),
                        const Icon(
                          Icons.arrow_forward,
                          color: _brand,
                          size: 27,
                        ),
                      ],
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

class _ServiceTile extends StatelessWidget {
  final _Service service;
  final VoidCallback onTap;

  const _ServiceTile({required this.service, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        constraints: const BoxConstraints(minHeight: 112),
        padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2E244D).withValues(alpha: 0.05),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 58,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: service.tint,
                borderRadius: BorderRadius.circular(18),
              ),
              child: service.imageUrl.isNotEmpty
                  ? Image.network(
                      service.imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          Icon(service.icon, color: service.color, size: 30),
                    )
                  : Icon(service.icon, color: service.color, size: 30),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    service.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    service.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 9),
                  _StatusPill(text: service.badge),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right, color: Color(0xFFC7C3D2), size: 30),
          ],
        ),
      ),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  final _Service service;

  const _CategoryBadge({required this.service});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: service.tint,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(service.icon, color: service.color, size: 16),
          const SizedBox(width: 6),
          Text(
            service.category,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: service.color,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String text;

  const _StatusPill({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 205),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F1FA),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.auto_awesome_outlined,
            color: Color(0xFF6F6B7B),
            size: 15,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF625D70),
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopLabel extends StatelessWidget {
  final String text;
  final Color color;

  const _TopLabel({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 15,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _PatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFF0E7FF),
    );

    final paint = Paint()
      ..color = const Color(0xFFE5D8FA)
      ..strokeWidth = 16;

    for (double x = -size.height; x < size.width + size.height; x += 34) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Service {
  final String id;
  final String title;
  final String subtitle;
  final String category;
  final String badge;
  final String heroLabel;
  final IconData icon;
  final Color color;
  final Color tint;
  final String priceLabel;
  final String durationLabel;
  final String description;
  final List<String> highlights;
  final List<String> deliveryModes;
  final String preparationInstructions;
  final String imageUrl;
  final List<ServiceMediaItem> media;
  final bool featured;
  final bool recommended;

  const _Service({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.badge,
    required this.heroLabel,
    required this.icon,
    required this.color,
    required this.tint,
    required this.priceLabel,
    required this.durationLabel,
    required this.description,
    required this.highlights,
    required this.deliveryModes,
    required this.preparationInstructions,
    required this.imageUrl,
    required this.media,
    this.featured = false,
    this.recommended = false,
  });

  factory _Service.fromApi(HealthServiceItem item) {
    final visual = _visualForType(item.type);
    return _Service(
      id: item.id,
      title: item.title.isEmpty ? 'Health service' : item.title,
      subtitle: item.displayDescription.isEmpty
          ? 'Care manager coordinated service'
          : item.displayDescription,
      category: _labelForType(item.type),
      badge: item.displayPrice,
      heroLabel: item.tagline.isNotEmpty
          ? item.tagline
          : item.type.replaceAll('_', ' '),
      icon: visual.$1,
      color: visual.$2,
      tint: visual.$3,
      priceLabel: item.displayPrice,
      durationLabel: item.displayDuration,
      description: item.description.isNotEmpty
          ? item.description
          : item.shortDescription,
      highlights: item.highlights,
      deliveryModes: item.deliveryModes,
      preparationInstructions: item.preparationInstructions,
      imageUrl: item.imageUrl,
      media: item.media,
      featured: item.featured,
      recommended: item.featured,
    );
  }
}

class _ServiceCategory {
  final String label;
  final String? type;

  const _ServiceCategory(this.label, this.type);
}

(IconData, Color, Color) _visualForType(String type) {
  if (type == 'labs' || type == 'diagnostics') {
    return (
      Icons.science_outlined,
      const Color(0xFF3E5FB8),
      const Color(0xFFE7EDFF),
    );
  }
  if (type == 'preventive') {
    return (
      Icons.health_and_safety_outlined,
      const Color(0xFF168C78),
      const Color(0xFFE4F4F1),
    );
  }
  if (type == 'home_care') {
    return (Icons.home_outlined, _brand, const Color(0xFFF0EAFF));
  }
  if (type == 'wellness') {
    return (
      Icons.spa_outlined,
      const Color(0xFF7C3AED),
      const Color(0xFFF0EAFF),
    );
  }
  return (Icons.auto_awesome_outlined, _brand, const Color(0xFFF0EAFF));
}

String _labelForType(String type) {
  switch (type) {
    case 'labs':
      return 'Labs';
    case 'diagnostics':
      return 'Diagnostics';
    case 'preventive':
      return 'Preventive';
    case 'home_care':
      return 'Home Care';
    case 'wellness':
      return 'Wellness';
    default:
      return type.replaceAll('_', ' ').trim().isEmpty
          ? 'Service'
          : type.replaceAll('_', ' ');
  }
}
