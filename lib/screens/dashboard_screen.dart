import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/services/auth_service.dart';
import '../core/services/health_services_api.dart';
import '../core/services/wearables_service.dart';
import 'app_bottom_nav.dart';
import 'apps_screen.dart';
import 'care_plan_screen.dart';
import 'doctors_screen.dart';
import 'wearables_screen.dart';
import 'notification_screen.dart';
import 'menu_screen.dart';
import 'profile_screen.dart';
import 'service_detail_screen.dart';

const _brand = Color(0xFF4B1FBF);
const _brandLight = Color(0xFFEDE9FF);
const _arcColor = Color(0xFF5A2FCC);
const _phoneChannel = MethodChannel('beyond100/phone');

Future<void> _openCareManagerDialer(BuildContext context, String phoneNumber) async {
  if (phoneNumber.trim().isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Care manager phone number is not available')),
    );
    return;
  }
  try {
    await _phoneChannel.invokeMethod<void>('openDialer', {
      'phoneNumber': phoneNumber,
    });
  } catch (error) {
    if (!context.mounted) return;
    final message = error is PlatformException
        ? error.message ?? 'Unable to open phone dialer'
        : 'Unable to open phone dialer';
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

void _openCareManagerChat(BuildContext context) {
  Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const ComingSoonChatScreen()),
  );
}

class DashboardScreen extends StatefulWidget {
  final String userName;
  const DashboardScreen({super.key, this.userName = 'Rajesh'});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<Map<String, dynamic>> _latestVitals = const [];
  List<HealthServiceItem> _services = const [];
  Map<String, dynamic> _profile = {};
  bool _wearablesConnected = false;
  bool _connectingWearables = false;
  bool _dashboardLoading = true;
  String? _dashboardError;

  bool get _wearablesSupported => WearablesService.instance.isSupportedPlatform;
  String get _displayName => _firstNonEmpty([
        _profile['name'],
        _profile['full_name'],
        '${_string(_profile['f_name'])} ${_string(_profile['l_name'])}'.trim(),
        widget.userName,
      ]);
  _CareManagerInfo get _careManager => _CareManagerInfo.fromProfile(_profile);
  List<HealthServiceItem> get _featuredServices {
    final featured = _services.where((service) => service.featured).toList();
    return (featured.isEmpty ? _services : featured).take(4).toList();
  }

  List<HealthServiceItem> get _newServices {
    final featuredIds = _featuredServices.map((service) => service.id).toSet();
    final notFeatured = _services.where((service) => !featuredIds.contains(service.id)).toList();
    return (notFeatured.isEmpty ? _services : notFeatured).take(4).toList();
  }

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
    _loadVitals();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _maybePromptWearables(),
    );
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _dashboardLoading = true;
      _dashboardError = null;
    });

    Map<String, dynamic> profile = {};
    List<HealthServiceItem> services = const [];
    String? error;

    try {
      profile = Map<String, dynamic>.from(await AuthService.instance.getProfile());
    } catch (profileError) {
      error = profileError.toString();
    }

    try {
      services = await HealthServicesApi.instance.listServices();
    } catch (servicesError) {
      error ??= servicesError.toString();
    }

    if (!mounted) return;
    setState(() {
      _profile = profile;
      _services = services;
      _dashboardError = error;
      _dashboardLoading = false;
    });
  }

  Future<void> _loadVitals() async {
    final connected = await WearablesService.instance.isConnected();
    if (connected) {
      await WearablesService.instance.syncDelta();
    }
    final latest = await WearablesService.instance.latestReadings();
    final latestSpo2 = await WearablesService.instance.latestReadingForMetric(
      'spo2',
    );
    if (!mounted) return;
    setState(() {
      _wearablesConnected = connected;
      _latestVitals = _replaceMetric(latest, latestSpo2);
    });
  }

  List<Map<String, dynamic>> _replaceMetric(
    List<Map<String, dynamic>> readings,
    Map<String, dynamic>? replacement,
  ) {
    if (replacement == null) return readings;
    final metric = replacement['metric']?.toString();
    if (metric == null || metric.isEmpty) return readings;
    final merged = readings
        .where((reading) => reading['metric']?.toString() != metric)
        .map((reading) => Map<String, dynamic>.from(reading))
        .toList();
    merged.add(replacement);
    return merged;
  }

  Future<void> _maybePromptWearables() async {
    final shouldPrompt = await WearablesService.instance
        .shouldShowFirstLoginPrompt();
    if (!mounted || !shouldPrompt) return;
    final connect = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Connect your wearable'),
        content: const Text(
          'Allow Health Connect or Apple Health access so your care team can monitor vitals and alerts.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Later'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Connect'),
          ),
        ],
      ),
    );
    if (connect == true) {
      await _connectWearables();
    }
  }

  Future<void> _connectWearables() async {
    if (!_wearablesSupported) return;
    if (_connectingWearables) return;
    setState(() => _connectingWearables = true);
    try {
      final granted =
          await WearablesService.instance.requestPermissionsAndInitialSync();
      await _loadVitals();
      if (!granted && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Health permission was not granted. You can try again from Health snapshot.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _connectingWearables = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F4FA),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Header(
                      userName: _displayName,
                      profile: _profile,
                    ),
                    const SizedBox(height: 12),
                    _CareManagerStrip(manager: _careManager),
                    const SizedBox(height: 18),
                    _CuratedHeader(onBrowseAll: () => _openServices(context)),
                    const SizedBox(height: 12),
                    _CuratedServices(
                      services: _featuredServices,
                      loading: _dashboardLoading,
                      onServiceTap: _openService,
                    ),
                    const SizedBox(height: 20),
                    _NewlyLaunchedSection(
                      services: _newServices,
                      loading: _dashboardLoading,
                      onServiceTap: _openService,
                    ),
                    if (_dashboardError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text(
                          'Unable to refresh dashboard services.',
                          style: TextStyle(color: Colors.red.shade400, fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                    const SizedBox(height: 18),
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: _wearablesConnected
                          ? () => _openWearables(context)
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Health snapshot',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF1A1A2E),
                                ),
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              color: _wearablesConnected
                                  ? _brand
                                  : const Color(0xFFB9B6C7),
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: () => _openWearables(context),
                      child: _HealthSnapshot(
                        readings: _latestVitals,
                        connected: _wearablesConnected,
                        connecting: _connectingWearables,
                        supported: _wearablesSupported,
                        onConnect: _connectWearables,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _BottomNav(),
          ],
        ),
      ),
    );
  }

  Future<void> _openWearables(BuildContext context) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const WearablesScreen()),
    );
    await _loadVitals();
  }

  void _openServices(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AppsScreen()),
    );
  }

  void _openService(HealthServiceItem service) {
    final visual = _visualForServiceType(service.type);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ServiceDetailScreen(
          serviceId: service.id,
          title: service.title.isEmpty ? 'Health service' : service.title,
          subtitle: service.displayDescription.isEmpty
              ? 'Care manager coordinated service'
              : service.displayDescription,
          category: _labelForServiceType(service.type),
          badge: service.displayPrice,
          heroLabel: service.tagline.isNotEmpty ? service.tagline : service.type.replaceAll('_', ' '),
          icon: visual.$1,
          color: visual.$2,
          tint: visual.$3,
          priceLabel: service.displayPrice,
          durationLabel: service.displayDuration,
          description: service.description.isNotEmpty ? service.description : service.shortDescription,
          highlights: service.highlights,
          deliveryModes: service.deliveryModes,
          preparationInstructions: service.preparationInstructions,
          imageUrl: service.imageUrl,
          media: service.media,
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String userName;
  final Map<String, dynamic> profile;
  const _Header({required this.userName, required this.profile});

  String get _initials {
    final parts = userName.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return userName.isNotEmpty ? userName[0].toUpperCase() : 'U';
  }

  @override
  Widget build(BuildContext context) {
    final photoUrl = AuthService.instance.profilePhotoUrl(profile);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Good morning,',
                style: TextStyle(fontSize: 12, color: Color(0xFF8A8798), fontWeight: FontWeight.w600),
              ),
              Text(
                userName,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF1A1A2E), height: 1.05),
              ),
            ],
          ),
        ),
        Stack(
          children: [
            IconButton(
              icon: const Icon(Icons.notifications_none_rounded, color: Color(0xFF1A1A2E), size: 24),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotificationScreen()),
              ),
              visualDensity: VisualDensity.compact,
            ),
            Positioned(
              top: 8,
              right: 9,
              child: Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(color: Color(0xFFEF4444), shape: BoxShape.circle),
              ),
            ),
          ],
        ),
        const SizedBox(width: 2),
        GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ProfileDetailScreen()),
          ),
          child: CircleAvatar(
            radius: 19,
            backgroundColor: _brandLight,
            backgroundImage: photoUrl == null ? null : NetworkImage(photoUrl),
            child: photoUrl != null
                ? null
                : Text(
                    _initials,
                    style: const TextStyle(color: _brand, fontWeight: FontWeight.w700, fontSize: 14),
                  ),
          ),
        ),
      ],
    );
  }
}

class _CareManagerStrip extends StatelessWidget {
  final _CareManagerInfo manager;
  const _CareManagerStrip({required this.manager});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 72,
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
      decoration: BoxDecoration(
        color: _brand,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: const Color(0xFFE8D5F5),
            child: Text(
              manager.initials,
              style: const TextStyle(color: _brand, fontWeight: FontWeight.w900, fontSize: 14),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'YOUR CARE MANAGER',
                  style: TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 3),
                Text(
                  manager.name,
                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
          _RoundActionButton(
            icon: Icons.phone_outlined,
            onTap: () => _openCareManagerDialer(context, manager.phone),
          ),
          const SizedBox(width: 8),
          _RoundActionButton(
            icon: Icons.chat_bubble_outline,
            onTap: () => _openCareManagerChat(context),
          ),
        ],
      ),
    );
  }
}

class _RoundActionButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _RoundActionButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.16),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 19),
      ),
    );
  }
}

class _CuratedHeader extends StatelessWidget {
  final VoidCallback onBrowseAll;
  const _CuratedHeader({required this.onBrowseAll});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CURATED FOR YOU',
                style: TextStyle(color: _brand, fontSize: 9, fontWeight: FontWeight.w900, letterSpacing: 1.2),
              ),
              SizedBox(height: 3),
              Text(
                'Health Services',
                style: TextStyle(color: Color(0xFF1A1A2E), fontSize: 16, fontWeight: FontWeight.w900),
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: onBrowseAll,
          child: const Text(
            'Browse all >',
            style: TextStyle(color: _brand, fontSize: 10, fontWeight: FontWeight.w900),
          ),
        ),
      ],
    );
  }
}

class _CuratedServices extends StatelessWidget {
  final List<HealthServiceItem> services;
  final bool loading;
  final ValueChanged<HealthServiceItem> onServiceTap;

  const _CuratedServices({
    required this.services,
    required this.loading,
    required this.onServiceTap,
  });

  @override
  Widget build(BuildContext context) {
    if (loading && services.isEmpty) {
      return const SizedBox(
        height: 218,
        child: Center(child: CircularProgressIndicator(color: _brand)),
      );
    }
    if (services.isEmpty) {
      return const _EmptyDashboardSection(
        height: 120,
        title: 'No featured services yet',
        subtitle: 'Curated health services will appear here.',
      );
    }
    return SizedBox(
      height: 218,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (var i = 0; i < services.length; i++) ...[
            _ServiceCard(
              service: services[i],
              recommended: i > 0,
              onTap: () => onServiceTap(services[i]),
            ),
            if (i < services.length - 1) const SizedBox(width: 12),
          ],
        ],
      ),
    );

    return SizedBox(
      height: 218,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: const [
          _ServiceCard(
            badge: 'Featured',
            badgeColor: _brand,
            tag: 'lab · blood sample',
            category: 'Labs',
            categoryIcon: Icons.science_outlined,
            title: 'HbA1c Blood Test',
            description: 'The gold standard for blood-sugar tracking',
            footer: 'Arranged for you',
          ),
          SizedBox(width: 12),
          _ServiceCard(
            badge: 'Recommended',
            badgeColor: Color(0xFF10B981),
            tag: 'preventive',
            category: 'Preventive',
            categoryIcon: Icons.verified_outlined,
            title: 'Executive Full-Body Screening',
            description: '70+ parameters · doctor review',
            footer: 'Included in your plan',
          ),
        ],
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  final HealthServiceItem? service;
  final bool recommended;
  final VoidCallback? onTap;
  final String? badge;
  final Color? badgeColor;
  final String? tag;
  final String? category;
  final IconData? categoryIcon;
  final String? title;
  final String? description;
  final String? footer;

  const _ServiceCard({
    this.service,
    this.recommended = false,
    this.onTap,
    this.badge,
    this.badgeColor,
    this.tag,
    this.category,
    this.categoryIcon,
    this.title,
    this.description,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final apiService = service;
    final visual = _visualForServiceType(apiService?.type ?? '');
    final displayBadge = apiService == null ? badge ?? 'Featured' : recommended ? 'Recommended' : 'Featured';
    final displayBadgeColor = apiService == null ? badgeColor ?? _brand : recommended ? const Color(0xFF10B981) : _brand;
    final displayTag = apiService == null
        ? tag ?? ''
        : apiService.tagline.isNotEmpty
            ? apiService.tagline
            : apiService.type.replaceAll('_', ' ');
    final displayCategory = apiService == null ? category ?? 'Service' : _labelForServiceType(apiService.type);
    final displayCategoryIcon = apiService == null ? categoryIcon ?? Icons.auto_awesome_outlined : visual.$1;
    final displayCategoryColor = apiService == null ? const Color(0xFF3B82F6) : visual.$2;
    final displayCategoryBg = apiService == null ? const Color(0xFFEFF6FF) : visual.$3;
    final displayTitle = apiService == null ? title ?? 'Health service' : apiService.title.isEmpty ? 'Health service' : apiService.title;
    final displayDescription = apiService == null
        ? description ?? ''
        : apiService.displayDescription.isEmpty
            ? apiService.displayDuration
            : apiService.displayDescription;
    final displayFooter = apiService == null ? footer ?? '' : apiService.displayPrice;
    final imageUrl = apiService?.imageUrl ?? '';

    final card = Container(
        width: 216,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFEDEDF2)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 76,
            child: Stack(
              children: [
                const Positioned.fill(child: _DiagonalPattern()),
                if (imageUrl.isNotEmpty)
                  Positioned.fill(
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const _DiagonalPattern(),
                    ),
                  ),
                Positioned(
                  left: 10,
                  top: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(color: displayBadgeColor, borderRadius: BorderRadius.circular(99)),
                    child: Text(
                      displayBadge,
                      style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: Text(
                    displayTag,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _brand, fontSize: 9, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                  decoration: BoxDecoration(color: displayCategoryBg, borderRadius: BorderRadius.circular(8)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(displayCategoryIcon, color: displayCategoryColor, size: 12),
                      const SizedBox(width: 4),
                      Text(
                        displayCategory,
                        style: TextStyle(color: displayCategoryColor, fontSize: 9, fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  displayTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xFF1A1A2E), fontSize: 14, fontWeight: FontWeight.w900, height: 1.15),
                ),
                const SizedBox(height: 5),
                Text(
                  displayDescription,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xFF6B7280), fontSize: 10, fontWeight: FontWeight.w600, height: 1.25),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(color: const Color(0xFFF5F3FF), borderRadius: BorderRadius.circular(99)),
                      child: Text(
                        displayFooter,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Color(0xFF6D58C8), fontSize: 9, fontWeight: FontWeight.w900),
                      ),
                    ),
                    const Spacer(),
                    const Icon(Icons.arrow_forward_rounded, color: _brand, size: 16),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return GestureDetector(onTap: onTap, child: card);
  }
}

class _DiagonalPattern extends StatelessWidget {
  const _DiagonalPattern();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _DiagonalPainter());
  }
}

class _DiagonalPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFF2EAFE));
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.5)
      ..strokeWidth = 8;
    for (double x = -size.height; x < size.width + size.height; x += 22) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _NewlyLaunchedSection extends StatelessWidget {
  final List<HealthServiceItem> services;
  final bool loading;
  final ValueChanged<HealthServiceItem> onServiceTap;

  const _NewlyLaunchedSection({
    required this.services,
    required this.loading,
    required this.onServiceTap,
  });

  @override
  Widget build(BuildContext context) {
    if (loading && services.isEmpty) {
      return const _EmptyDashboardSection(
        height: 96,
        title: 'Loading new services...',
        subtitle: 'Fetching latest health services.',
      );
    }
    if (services.isEmpty) {
      return const _EmptyDashboardSection(
        height: 96,
        title: 'No newly launched services',
        subtitle: 'New health services will appear here.',
      );
    }

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEDEDF2)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          _NewlyLaunchedHeader(count: services.length),
          for (var i = 0; i < services.length; i++) ...[
            _LaunchRow(
              service: services[i],
              onTap: () => onServiceTap(services[i]),
            ),
            if (i < services.length - 1)
              const Divider(height: 1, color: Color(0xFFF0EFF5), indent: 64),
          ],
        ],
      ),
    );
  }
}

class _NewlyLaunchedHeader extends StatelessWidget {
  final int count;
  const _NewlyLaunchedHeader({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      color: const Color(0xFF17131F),
      child: Row(
        children: [
          const Icon(Icons.auto_awesome, color: Colors.white, size: 14),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Newly launched',
              style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w900),
            ),
          ),
          Text(
            '$count service${count == 1 ? '' : 's'}',
            style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

class _LaunchRow extends StatelessWidget {
  final HealthServiceItem service;
  final VoidCallback onTap;

  const _LaunchRow({
    required this.service,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final visual = _visualForServiceType(service.type);
    return InkWell(
      onTap: onTap,
      child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: visual.$3, borderRadius: BorderRadius.circular(12)),
            child: Icon(visual.$1, color: visual.$2, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  service.title.isEmpty ? 'Health service' : service.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xFF1A1A2E), fontSize: 13, fontWeight: FontWeight.w900, height: 1.15),
                ),
                const SizedBox(height: 3),
                Text(
                  service.displayDescription.isEmpty ? service.displayDuration : service.displayDescription,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xFF8A8798), fontSize: 10, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: Color(0xFFD1D5DB), size: 20),
        ],
      ),
      ),
    );
  }
}

class _CompactHealthSnapshot extends StatelessWidget {
  const _CompactHealthSnapshot();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: const [
        Expanded(child: _CompactMetric(icon: Icons.favorite_border, value: '72', unit: 'bpm', label: 'Heart rate', dotColor: Color(0xFF10B981))),
        SizedBox(width: 10),
        Expanded(child: _CompactMetric(icon: Icons.water_drop_outlined, value: '132', unit: 'mg/dL', label: 'Glucose', dotColor: Color(0xFFD18B00))),
        SizedBox(width: 10),
        Expanded(child: _CompactMetric(icon: Icons.monitor_heart_outlined, value: '98', unit: '%', label: 'SpO2', dotColor: Color(0xFF10B981))),
      ],
    );
  }
}

class _CompactMetric extends StatelessWidget {
  final IconData icon;
  final String value;
  final String unit;
  final String label;
  final Color dotColor;

  const _CompactMetric({
    required this.icon,
    required this.value,
    required this.unit,
    required this.label,
    required this.dotColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 86,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEDEDF2)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 3))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: _brand, size: 15),
              const Spacer(),
              Container(width: 6, height: 6, decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle)),
            ],
          ),
          const Spacer(),
          RichText(
            text: TextSpan(
              text: value,
              style: const TextStyle(color: Color(0xFF1A1A2E), fontSize: 20, fontWeight: FontWeight.w900, height: 1),
              children: [
                TextSpan(
                  text: ' $unit',
                  style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 8, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Color(0xFF8A8798), fontSize: 9, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _EmptyDashboardSection extends StatelessWidget {
  final double height;
  final String title;
  final String subtitle;

  const _EmptyDashboardSection({
    required this.height,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDEDF2)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(color: Color(0xFF1A1A2E), fontSize: 14, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(color: Color(0xFF8A8798), fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _CareManagerInfo {
  final String name;
  final String phone;

  const _CareManagerInfo({
    required this.name,
    required this.phone,
  });

  factory _CareManagerInfo.fromProfile(Map<String, dynamic> profile) {
    final manager = _firstMap([
      profile['care_manager'],
      profile['careManager'],
      profile['assigned_care_manager'],
      profile['assignedCareManager'],
      profile['care_team'],
    ]);
    final firstName = _string(manager['f_name']);
    final lastName = _string(manager['l_name']);
    final name = _firstNonEmpty([
      manager['name'],
      manager['full_name'],
      '$firstName $lastName'.trim(),
      profile['care_manager_name'],
      profile['careManagerName'],
      'Care Manager',
    ]);
    final phone = _firstNonEmpty([
      manager['mobile'],
      manager['phone'],
      manager['contact_phone'],
      profile['care_manager_mobile'],
      profile['care_manager_phone'],
      profile['careManagerPhone'],
    ]);
    return _CareManagerInfo(name: name, phone: phone);
  }

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return name.isNotEmpty ? name[0].toUpperCase() : 'C';
  }
}

(IconData, Color, Color) _visualForServiceType(String type) {
  switch (type) {
    case 'labs':
    case 'diagnostics':
      return (Icons.science_outlined, const Color(0xFF3B82F6), const Color(0xFFEFF6FF));
    case 'preventive':
      return (Icons.verified_outlined, const Color(0xFF168C78), const Color(0xFFE4F4F1));
    case 'home_care':
      return (Icons.home_outlined, const Color(0xFF4B1FBF), const Color(0xFFF0EAFF));
    case 'wellness':
      return (Icons.spa_outlined, const Color(0xFF7C3AED), const Color(0xFFF0EAFF));
    default:
      return (Icons.auto_awesome_outlined, const Color(0xFF4B1FBF), const Color(0xFFF0EAFF));
  }
}

String _labelForServiceType(String type) {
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
      final label = type.replaceAll('_', ' ').trim();
      return label.isEmpty ? 'Service' : label;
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

class _CareManagerCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _brand,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        children: [
          // Decorative arc
          Positioned(
            top: -30,
            right: -30,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _arcColor, width: 1.5),
              ),
            ),
          ),
          Positioned(
            top: 20,
            right: -60,
            child: Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _arcColor, width: 1.5),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'YOUR CARE MANAGER',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.7),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: const Color(0xFFE8D5F5),
                    child: const Text(
                      'AP',
                      style: TextStyle(
                        color: _brand,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Amit Patel',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 20,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Dedicated · Beyond Black',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _CareButton(
                      icon: Icons.phone_outlined,
                      label: 'Call',
                      onTap: () => _openCareManagerDialer(context, ''),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _CareButton(
                      icon: Icons.chat_bubble_outline,
                      label: 'Message',
                      onTap: () => _openCareManagerChat(context),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CareButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _CareButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final actions = [
      (Icons.calendar_today_outlined, 'Request\nappointment'),
      (Icons.explore_outlined, 'Book a\nservice'),
      (Icons.description_outlined, 'Upload\nrecord'),
      (Icons.assignment_outlined, 'Care\nplan'),
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: actions.asMap().entries.map((entry) {
        final action = entry.value;
        return _QuickActionItem(
          icon: action.$1,
          label: action.$2,
          onTap: entry.key == 3
              ? () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const CarePlanScreen()),
                )
              : null,
        );
      }).toList(),
    );
  }
}

class _QuickActionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const _QuickActionItem({required this.icon, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 78,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: _brandLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: _brand, size: 20),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: Color(0xFF1A1A2E),
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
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
                // Date badge
                Container(
                  width: 56,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: _brandLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Column(
                    children: [
                      Text(
                        'JUN',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _brand,
                        ),
                      ),
                      Text(
                        '10',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: _brand,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Expanded(
                            child: Text(
                              'Dr. Prashant Mehta',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1A1A2E),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCFCE7),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(
                                  Icons.circle,
                                  size: 7,
                                  color: Color(0xFF16A34A),
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Confirmed',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF16A34A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Cardiology · Breach Candy Hospital',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF6B7280),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: const [
                          Icon(
                            Icons.access_time_outlined,
                            size: 14,
                            color: Color(0xFF9CA3AF),
                          ),
                          SizedBox(width: 4),
                          Text(
                            '10:30 AM',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                          SizedBox(width: 12),
                          Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: Color(0xFF9CA3AF),
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Mumbai',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Container(height: 1, color: const Color(0xFFF3F4F6)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  '2 documents shared with doctor',
                  style: TextStyle(fontSize: 13, color: Color(0xFF9CA3AF)),
                ),
                Row(
                  children: const [
                    Text(
                      'Details',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _brand,
                      ),
                    ),
                    SizedBox(width: 2),
                    Icon(Icons.chevron_right, size: 16, color: _brand),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HealthSnapshot extends StatelessWidget {
  const _HealthSnapshot({
    required this.readings,
    required this.connected,
    required this.connecting,
    required this.supported,
    required this.onConnect,
  });

  final List<Map<String, dynamic>> readings;
  final bool connected;
  final bool connecting;
  final bool supported;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    if (!connected) {
      return _ConnectHealthSnapshot(
        connecting: connecting,
        supported: supported,
        onConnect: onConnect,
      );
    }

    final byMetric = {for (final r in readings) r['metric']?.toString(): r};
    final heartRate = _value(byMetric['heart_rate']);
    final spo2Reading = byMetric['spo2'];
    final spo2 = _value(spo2Reading);
    final spo2Stale = _isStale(spo2Reading);
    final glucose = _value(byMetric['glucose']);
    return Row(
      children: [
        Expanded(
          child: _SnapshotCard(
            icon: Icons.favorite_outline,
            iconColor: const Color(0xFF4B1FBF),
            value: heartRate,
            unit: 'bpm',
            label: 'Heart rate',
            dotColor: const Color(0xFF4ADE80),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SnapshotCard(
            icon: Icons.water_drop_outlined,
            iconColor: const Color(0xFF4B1FBF),
            value: spo2,
            unit: '%',
            label: 'SpO2',
            caption: spo2Stale ? 'Not updated' : null,
            dotColor: spo2 == '--'
                ? const Color(0xFF9CA3AF)
                : spo2Stale
                ? const Color(0xFFF59E0B)
                : const Color(0xFF4ADE80),
            unitSubscript: true,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _SnapshotCard(
            icon: Icons.opacity_outlined,
            iconColor: const Color(0xFF4B1FBF),
            value: glucose,
            unit: 'mg/dL',
            label: 'Glucose',
            dotColor: const Color(0xFFF59E0B),
          ),
        ),
      ],
    );
  }

  String _value(Map<String, dynamic>? reading) {
    final raw = reading?['value'];
    if (raw is num) return raw.toStringAsFixed(0);
    return '--';
  }

  bool _isStale(Map<String, dynamic>? reading) {
    final recordedAt = DateTime.tryParse(
      reading?['recorded_at']?.toString() ?? '',
    );
    if (recordedAt == null) return false;
    return DateTime.now().toUtc().difference(recordedAt.toUtc()) >
        const Duration(hours: 24);
  }
}

class _ConnectHealthSnapshot extends StatelessWidget {
  const _ConnectHealthSnapshot({
    required this.connecting,
    required this.supported,
    required this.onConnect,
  });

  final bool connecting;
  final bool supported;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 15, 14, 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _brandLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.health_and_safety_outlined,
              color: _brand,
              size: 22,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  supported ? 'Connect Health' : 'Open on mobile',
                  style: TextStyle(
                    color: Color(0xFF1A1A2E),
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  supported
                      ? 'Allow access to sync vitals.'
                      : 'Health sync is available in the iPhone or Android app.',
                  style: TextStyle(
                    color: Color(0xFF6B7280),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          FilledButton(
            onPressed: !supported || connecting ? null : onConnect,
            style: FilledButton.styleFrom(
              backgroundColor: _brand,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 13),
              minimumSize: const Size(76, 38),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: connecting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Connect',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SnapshotCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String value;
  final String unit;
  final String label;
  final String? caption;
  final Color dotColor;
  final bool unitSubscript;

  const _SnapshotCard({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.unit,
    required this.label,
    this.caption,
    required this.dotColor,
    this.unitSubscript = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: iconColor, size: 20),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          RichText(
            text: TextSpan(
              text: value,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A1A2E),
              ),
              children: [
                TextSpan(
                  text: value == '--' ? '' : ' $unit',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF9CA3AF),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
          ),
          if (caption != null) ...[
            const SizedBox(height: 2),
            Text(
              caption!,
              style: const TextStyle(fontSize: 11, color: Color(0xFFF59E0B)),
            ),
          ],
        ],
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AppBottomNav(
      selectedIndex: appNavHome,
      activeColor: _brand,
      onTap: (index) {
        if (index == appNavAppointments) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => const DoctorsScreen(initialTab: 2),
            ),
          );
        } else if (index == appNavServices) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AppsScreen()),
          );
        } else if (index == appNavMore) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const MenuScreen()),
          );
        }
      },
    );
  }
}

class ComingSoonChatScreen extends StatelessWidget {
  const ComingSoonChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F4FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F4FA),
        elevation: 0,
        foregroundColor: const Color(0xFF1A1A2E),
        title: const Text(
          'Chat',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: const Center(
        child: Text(
          'Coming Soon...',
          style: TextStyle(
            color: Color(0xFF1A1A2E),
            fontSize: 24,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}
