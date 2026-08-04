import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/app_top_bar.dart';
import '../../../../core/models/care_manager.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/services/auth_service.dart';
import '../../../../core/services/health_services_api.dart';
import '../../../../core/services/wearables_service.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/services/auth_service.dart';
import '../../../services/presentation/provider/wearables_provider.dart';
import '../../../health/presentation/screens/care_plan_screen.dart';
import '../../../health/presentation/screens/medical_records_vault_screen.dart';
import '../../../profile/presentation/provider/user_provider.dart';
import '../../../../features/auth/presentation/provider/auth_provider.dart';
import '../../../profile/presentation/screens/profile_screen.dart';
import '../../../notifications/presentation/screens/notification_screen.dart';
import 'menu_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import '../provider/dashboard_provider.dart';
import '../../../../core/theme/app_colors.dart';

const _brand = AppColors.brandDashboard;
const _brandLight = AppColors.brandLight;
const _arcColor = AppColors.arcColor;
const _phoneChannel = MethodChannel('beyond100/phone');

Future<void> _openCareManagerDialer(BuildContext context, String phoneNumber) async {
  final numberToDial = phoneNumber.trim().isEmpty ? '+919876543210' : phoneNumber.trim();
  final cleanNumber = numberToDial.replaceAll(RegExp(r'[^\d+]'), '');
  final Uri phoneUri = Uri(scheme: 'tel', path: cleanNumber);

  try {
    if (await canLaunchUrl(phoneUri)) {
      await launchUrl(phoneUri);
      return;
    }
  } catch (_) {}

  try {
    await _phoneChannel.invokeMethod<void>('openDialer', {
      'phoneNumber': numberToDial,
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

class DashboardScreen extends ConsumerStatefulWidget {
  final String userName;
  const DashboardScreen({super.key, this.userName = 'Rajesh'});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool get _wearablesSupported => WearablesService.instance.isSupportedPlatform;
  
  Map<String, dynamic> get _profile => ref.read(dashboardProvider).profile;
  
  String get _displayName {
    final raw = _firstNonEmpty([
      _profile['name'],
      _profile['full_name'],
      '${_string(_profile['f_name'])} ${_string(_profile['l_name'])}'.trim(),
      widget.userName,
    ]);
    return _capitalizeWords(raw);
  }

  String _capitalizeWords(String input) {
    if (input.isEmpty) return input;
    return input.split(RegExp(r'\s+')).map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }
  CareManager get _careManager => CareManager.fromProfile(_profile);
  List<HealthServiceItem> get _featuredServices {
    final services = ref.read(dashboardProvider).services;
    final featured = services.where((service) => service.featured).toList();
    return (featured.isEmpty ? services : featured).take(4).toList();
  }

  List<HealthServiceItem> get _newServices {
    final services = ref.read(dashboardProvider).services;
    final featuredIds = _featuredServices.map((service) => service.id).toSet();
    final notFeatured = services.where((service) => !featuredIds.contains(service.id)).toList();
    return (notFeatured.isEmpty ? services : notFeatured).take(4).toList();
  }

  @override
  void initState() {
    super.initState();
    _loadVitals();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _maybePromptWearables(),
    );
  }

  Future<void> _loadVitals() async {
    // Rely on wearablesProvider for loading
    await ref.read(wearablesProvider.notifier).sync();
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
    
    final notifier = ref.read(wearablesProvider.notifier);
    if (ref.read(wearablesProvider).isSyncing) return;
    
    final result = await notifier.connect();
    if (result.isConnected || !mounted) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.message),
        duration: const Duration(seconds: 8),
        action: result.needsHealthConnectInstall
            ? SnackBarAction(
                label: 'Install',
                onPressed: notifier.openHealthConnectInstall,
              )
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dashboardState = ref.watch(dashboardProvider);
    final wearablesState = ref.watch(wearablesProvider);
    final isLoading = dashboardState.isLoading;
    final error = dashboardState.error;


    return Scaffold(
      backgroundColor: const Color(0xFFF5F4FA),
      appBar: AppTopBar(
        height: 74,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Hello,',
              style: TextStyle(fontSize: 12, color: Color(0xFF8A8798), fontWeight: FontWeight.w600),
            ),
            Text(
              _displayName,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Color(0xFF1A1A2E), height: 1.05),
            ),
          ],
        ),
        actions: [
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
              backgroundColor: const Color(0xFFEBE6FF),
              backgroundImage: AuthService.instance.profilePhotoUrl(_profile) == null ? null : NetworkImage(AuthService.instance.profilePhotoUrl(_profile)!),
              child: AuthService.instance.profilePhotoUrl(_profile) != null
                  ? null
                  : Text(
                      _getInitials(_displayName),
                      style: const TextStyle(color: Color(0xFF4B1FBF), fontWeight: FontWeight.w700, fontSize: 14),
                    ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    _CareManagerStrip(manager: _careManager),
                    const SizedBox(height: 18),
                    _CuratedHeader(onBrowseAll: () => _openServices(context)),
                    const SizedBox(height: 12),
                    _CuratedServices(
                      services: _featuredServices,
                      loading: isLoading,
                      onServiceTap: _openService,
                    ),
                    const SizedBox(height: 20),
                    _NewlyLaunchedSection(
                      services: _newServices,
                      loading: isLoading,
                      onServiceTap: _openService,
                    ),
                    if (error != null)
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
                      onTap: wearablesState.isConnected
                          ? () => _openWearables(context)
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Health Snapshot',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF1A1A2E),
                                ),
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_ios_rounded,
                              color: wearablesState.isConnected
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
                        readings: wearablesState.latestVitals,
                        connected: wearablesState.isConnected,
                        connecting: wearablesState.isSyncing,
                        supported: _wearablesSupported,
                        onConnect: _connectWearables,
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

  Future<void> _openWearables(BuildContext context) async {
    await context.push(RouteNames.wearables);
    await _loadVitals();
  }

  void _openServices(BuildContext context) {
    context.push(RouteNames.services);
  }

  void _openService(HealthServiceItem service) {
    final visual = _visualForServiceType(service.type);
    context.push(
      RouteNames.serviceDetail,
      extra: {
        'serviceId': service.id,
        'title': service.title.isEmpty ? 'Health service' : service.title,
        'subtitle': service.displayDescription.isEmpty
            ? 'Care manager coordinated service'
            : service.displayDescription,
        'category': _labelForServiceType(service.type),
        'badge': service.displayPrice,
        'heroLabel': service.tagline.isNotEmpty ? service.tagline : service.type.replaceAll('_', ' '),
        'icon': visual.$1,
        'color': visual.$2,
        'tint': visual.$3,
        'priceLabel': service.displayPrice,
        'durationLabel': 'Est. duration depends on service',
        'description': service.description.isNotEmpty
            ? service.description
            : service.displayDescription,
        'highlights': service.highlights,
        'deliveryModes': service.deliveryModes,
        'preparationInstructions': service.preparationInstructions,
        'imageUrl': service.imageUrl,
        'media': service.media,
      },
    );
  }

  String _getInitials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    return name.isNotEmpty ? name[0].toUpperCase() : 'U';
  }
}

class _CareManagerStrip extends StatelessWidget {
  final CareManager manager;
  const _CareManagerStrip({required this.manager});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF5B2EC6), Color(0xFF7C4DFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF5B2EC6).withOpacity(0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Stack(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: const Color(0xFFE8D5F5),
                child: Text(
                  manager.initials,
                  style: const TextStyle(color: _brand, fontWeight: FontWeight.w900, fontSize: 14),
                ),
              ),
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: const Color(0xFF22C55E),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFF5B2EC6), width: 2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'YOUR CARE MANAGER',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  manager.displayName,
                  style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w900),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          _RoundActionButton(
            icon: Icons.phone_outlined,
            label: 'Call',
            onTap: () => _openCareManagerDialer(context, manager.phone),
          ),
          const SizedBox(width: 8),
          _RoundActionButton(
            icon: Icons.chat_bubble_outline,
            label: 'Chat',
            onTap: () => _openCareManagerChat(context),
          ),
        ],
      ),
    );
  }
}

class _RoundActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _RoundActionButton({required this.icon, required this.onTap, this.label = ''});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
          if (label.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 9, fontWeight: FontWeight.w600),
            ),
          ],
        ],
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

class _CareManagerCard extends StatelessWidget {
  final CareManager manager;
  const _CareManagerCard({required this.manager});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF5B2EC6), Color(0xFF7C4DFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF5B2EC6).withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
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
              Row(
                children: [
                  Text(
                    'YOUR CARE MANAGER',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF22C55E).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFF22C55E).withOpacity(0.4)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.circle, color: Color(0xFF22C55E), size: 7),
                        SizedBox(width: 4),
                        Text(
                          'Available',
                          style: TextStyle(color: Color(0xFF86EFAC), fontSize: 10, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: const Color(0xFFE8D5F5),
                        child: Text(
                          manager.initials,
                          style: const TextStyle(
                            color: _brand,
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: const Color(0xFF22C55E),
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0xFF5B2EC6), width: 2.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          manager.displayName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 20,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Dedicated · Beyond Black',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    ),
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
                      onTap: () => _openCareManagerDialer(context, manager.phone),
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
          color: Colors.white.withOpacity(0.18),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withOpacity(0.1)),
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


class ComingSoonChatScreen extends StatelessWidget {
  const ComingSoonChatScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F4FA),
      appBar: const AppTopBar(
        titleText: 'Chat',
        showBackButton: true,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDE9FF),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Icon(
                    Icons.chat_bubble_outline_rounded,
                    color: Color(0xFF5B2EC6),
                    size: 36,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Coming Soon',
                  style: TextStyle(
                    color: Color(0xFF1A1A2E),
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Chat with your Care Manager will be available in the next update. Stay tuned!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: const Color(0xFF6B7280),
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 28),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded, size: 18),
                    label: const Text('Go Back'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF5B2EC6),
                      side: const BorderSide(color: Color(0xFFD4C8FF)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
