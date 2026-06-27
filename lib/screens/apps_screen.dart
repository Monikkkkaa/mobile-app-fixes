import 'package:flutter/material.dart';

import '../core/services/health_services_api.dart';
import 'care_plan_screen.dart';
import 'dashboard_screen.dart';
import 'doctors_screen.dart';
import 'profile_screen.dart';
import 'service_detail_screen.dart';
import 'wearable_screen.dart';

const _brand = Color(0xFF4B1FBF);
const _bg = Color(0xFFFAF9FE);
const _ink = Color(0xFF11111A);
const _muted = Color(0xFF828092);
const _line = Color(0xFFE9E6F1);

class AppsScreen extends StatefulWidget {
  const AppsScreen({super.key});

  @override
  State<AppsScreen> createState() => _AppsScreenState();
}

class _AppsScreenState extends State<AppsScreen> {
  int _categoryIndex = 0;
  bool _loading = true;
  String _error = '';
  List<HealthServiceItem> _apiServices = [];
  List<ServiceRequestItem> _requests = [];

  static const _categories = [
    _ServiceCategory('All', null),
    _ServiceCategory('Labs', 'labs'),
    _ServiceCategory('Preventive', 'preventive'),
    _ServiceCategory('Wellness', 'wellness'),
    _ServiceCategory('Home Care', 'home_care'),
  ];

  @override
  void initState() {
    super.initState();
    _loadServices();
  }

  Future<void> _loadServices() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final selected = _categories[_categoryIndex];
      final services = await HealthServicesApi.instance.listServices(
        type: selected.type,
        status: 'active',
      );
      var requests = <ServiceRequestItem>[];
      try {
        requests = await HealthServicesApi.instance.listMyRequests();
      } catch (_) {
        requests = const [];
      }
      if (!mounted) return;
      setState(() {
        _apiServices = services;
        _requests = requests;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<_Service> get _visibleServices {
    return _apiServices.map(_Service.fromApi).toList();
  }

  void _openService(_Service service) {
    if (service.title == 'Wearables') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const WearableScreen()),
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
        ),
      ),
    );
  }

  Future<void> _openRequest(ServiceRequestItem request) async {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          const Center(child: CircularProgressIndicator(color: _brand)),
    );
    try {
      final detail = await HealthServicesApi.instance.getMyRequest(request.id);
      if (!mounted) return;
      Navigator.pop(context);
      showModalBottomSheet<void>(
        context: context,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (_) => _RequestDetailSheet(detail: detail),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  void _onNavTap(int index) {
    if (index == 0) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
      );
      return;
    }
    if (index == 1) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const CarePlanScreen()),
      );
      return;
    }
    if (index == 2) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const DoctorsScreen(initialTab: 2)),
      );
      return;
    }
    if (index == 4) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const Scaffold(
            backgroundColor: Color(0xFFF8F8FB),
            appBar: _ProfileAppBar(),
            body: SafeArea(child: ProfileScreen()),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final featured = _visibleServices
        .where((service) => service.featured || service.recommended)
        .toList();

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 22, 0, 24),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate.fixed([
                        const _Header(),
                        const SizedBox(height: 26),
                        _CategoryBar(
                          categories: _categories,
                          selectedIndex: _categoryIndex,
                          onSelected: (index) {
                            setState(() => _categoryIndex = index);
                            _loadServices();
                          },
                        ),
                        const SizedBox(height: 28),
                        const _SectionTitle('Featured & recommended'),
                        const SizedBox(height: 14),
                        if (_loading)
                          const _LoadingPanel()
                        else if (_error.isNotEmpty)
                          _ErrorPanel(message: _error, onRetry: _loadServices)
                        else
                          SizedBox(
                            height: 275,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.only(right: 20),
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
                                  onTap: () => _openService(service),
                                );
                              },
                            ),
                          ),
                        const SizedBox(height: 28),
                        if (!_loading &&
                            _error.isEmpty &&
                            _requests.isNotEmpty) ...[
                          const Padding(
                            padding: EdgeInsets.only(right: 20),
                            child: _SectionTitle('My service requests'),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            height: 122,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.only(right: 20),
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
                          const SizedBox(height: 28),
                        ],
                        const Padding(
                          padding: EdgeInsets.only(right: 20),
                          child: _SectionTitle('All services'),
                        ),
                        const SizedBox(height: 14),
                      ]),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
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
            _BottomNav(onTap: _onNavTap),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Services',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 38,
                    fontWeight: FontWeight.w900,
                    height: 1,
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  'Curated, concierge-arranged care',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.search, color: Color(0xFF5F5B6E), size: 30),
            tooltip: 'Search',
          ),
        ],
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
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(right: 20),
        itemCount: categories.length,
        separatorBuilder: (context, index) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final selected = selectedIndex == index;
          return GestureDetector(
            onTap: () => onSelected(index),
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              constraints: const BoxConstraints(minWidth: 68),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: selected ? _ink : Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: selected ? _ink : _line, width: 1.2),
              ),
              child: Text(
                categories[index].label,
                maxLines: 2,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: selected ? Colors.white : _muted,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  height: 1,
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
        fontSize: 20,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}

class _RequestPreviewCard extends StatelessWidget {
  final ServiceRequestItem request;
  final VoidCallback onTap;

  const _RequestPreviewCard({required this.request, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 250,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2E244D).withOpacity(0.05),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    request.serviceTitle.isEmpty
                        ? 'Service request'
                        : request.serviceTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                _MiniStatus(text: request.status),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              [
                if (request.preferredStartDate.isNotEmpty)
                  request.preferredStartDate,
                if (request.preferredTime.isNotEmpty) request.preferredTime,
              ].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _muted,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            Text(
              request.patientNotes.isEmpty
                  ? 'Tap to view details'
                  : request.patientNotes,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF6F6B7B),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RequestDetailSheet extends StatelessWidget {
  final ServiceRequestDetail detail;

  const _RequestDetailSheet({required this.detail});

  @override
  Widget build(BuildContext context) {
    final request = detail.request;
    final title = detail.service?.title.isNotEmpty == true
        ? detail.service!.title
        : request.serviceTitle;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Service request',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: _muted),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _DetailLine(
              label: 'Service',
              value: title.isEmpty ? 'Service' : title,
            ),
            _DetailLine(label: 'Status', value: request.status),
            _DetailLine(
              label: 'Preferred date',
              value: request.preferredStartDate,
            ),
            _DetailLine(label: 'Preferred time', value: request.preferredTime),
            _DetailLine(
              label: 'Delivery',
              value: request.preferredDeliveryMode.replaceAll('_', ' '),
            ),
            _DetailLine(label: 'Notes', value: request.patientNotes),
          ],
        ),
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  final String label;
  final String value;

  const _DetailLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(
              label,
              style: const TextStyle(
                color: _muted,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: const TextStyle(
                color: _ink,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStatus extends StatelessWidget {
  final String text;

  const _MiniStatus({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF0EAFF),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text.replaceAll('_', ' '),
        style: const TextStyle(
          color: _brand,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  final _Service service;
  final VoidCallback onTap;

  const _FeaturedCard({required this.service, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 260,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2E244D).withOpacity(0.08),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 122,
              width: double.infinity,
              child: CustomPaint(
                painter: _PatternPainter(),
                child: Stack(
                  children: [
                    Positioned(
                      top: 16,
                      left: 14,
                      child: _TopLabel(
                        text: service.featured ? 'Featured' : 'Recommended',
                        color: service.featured
                            ? _brand
                            : const Color(0xFF15915D),
                      ),
                    ),
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          service.heroLabel,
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
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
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
                        fontSize: 21,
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
                          size: 28,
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
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: _line),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2E244D).withOpacity(0.05),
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
              decoration: BoxDecoration(
                color: service.tint,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(service.icon, color: service.color, size: 30),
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
                    ),
                  ),
                  const SizedBox(height: 10),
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
      constraints: const BoxConstraints(maxWidth: 180),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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

class _BottomNav extends StatelessWidget {
  final ValueChanged<int> onTap;

  const _BottomNav({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.home_outlined, 'Home'),
      (Icons.adjust_outlined, 'Care\nPlan'),
      (Icons.calendar_today_outlined, 'Appts'),
      (Icons.medication_outlined, 'Meds'),
      (Icons.person_outline, 'You'),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: _line)),
      ),
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: List.generate(items.length, (index) {
          final selected = index == 2;
          return GestureDetector(
            onTap: () => onTap(index),
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
              width: 62,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    items[index].$1,
                    color: selected ? _brand : const Color(0xFFA4A0B2),
                    size: 29,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    items[index].$2,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: selected ? _brand : const Color(0xFFA4A0B2),
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                      height: 1.05,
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

class _ProfileAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _ProfileAppBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      foregroundColor: _ink,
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
