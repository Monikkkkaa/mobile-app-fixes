import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/routes/route_names.dart';
import '../../../../core/services/health_services_api.dart';
import '../provider/services_provider.dart';
import 'service_requests_screen.dart';
import '../../../../core/utils/error_handler.dart';

const _brand = Color(0xFF4B1FBF);
const _bg = Color(0xFFFAF9FE);
const _ink = Color(0xFF11111A);
const _muted = Color(0xFF828092);
const _line = Color(0xFFE9E6F1);

class ServiceDetailScreen extends ConsumerWidget {
  final String serviceId;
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

  const ServiceDetailScreen({
    super.key,
    required this.serviceId,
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
    this.media = const [],
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return FutureBuilder<HealthServiceDetail>(
      future: ref.read(servicesRepositoryProvider).getService(serviceId),
      builder: (context, snapshot) {
        final apiService = snapshot.data?.service;
        final displayTitle = apiService?.title.isNotEmpty == true
            ? apiService!.title
            : title;
        final displaySubtitle =
            apiService?.displayDescription.isNotEmpty == true
            ? apiService!.displayDescription
            : subtitle;
        final displayCategory = apiService == null
            ? category
            : _serviceTypeLabel(apiService.type);
        final displayBadge = apiService?.displayPrice ?? badge;
        final displayHero = apiService?.tagline.isNotEmpty == true
            ? apiService!.tagline
            : heroLabel;
        final displayPrice = apiService?.displayPrice ?? priceLabel;
        final displayDuration = apiService?.displayDuration ?? durationLabel;
        final displayDescription = apiService?.description.isNotEmpty == true
            ? apiService!.description
            : description;
        final displayHighlights = apiService?.highlights.isNotEmpty == true
            ? apiService!.highlights
            : highlights;
        final displayDeliveryModes =
            apiService?.deliveryModes.isNotEmpty == true
            ? apiService!.deliveryModes
            : deliveryModes;
        final displayPrep =
            apiService?.preparationInstructions.isNotEmpty == true
            ? apiService!.preparationInstructions
            : preparationInstructions;
        final displayImageUrl = apiService?.imageUrl.isNotEmpty == true
            ? apiService!.imageUrl
            : imageUrl;
        final displayMedia = apiService?.media.isNotEmpty == true
            ? apiService!.media
            : media;
        final providers =
            snapshot.data?.providers ?? const <HealthProviderItem>[];
        final isLoadingService =
            snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData;

        return Scaffold(
          backgroundColor: _bg,
          body: Stack(
            children: [
              CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: _HeroHeader(
                      heroLabel: displayHero,
                      imageUrl: displayImageUrl,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Transform.translate(
                      offset: const Offset(0, -26),
                      child: _DetailPanel(
                        title: displayTitle,
                        subtitle: displaySubtitle,
                        category: displayCategory,
                        badge: displayBadge,
                        icon: icon,
                        color: color,
                        tint: tint,
                        priceLabel: displayPrice,
                        durationLabel: displayDuration,
                        description: displayDescription,
                        highlights: displayHighlights,
                        deliveryModes: displayDeliveryModes,
                        preparationInstructions: displayPrep,
                        providers: providers,
                        locationName: apiService?.locationName ?? '',
                        media: displayMedia,
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 92)),
                ],
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                  child: Row(
                    children: [
                      _CircleButton(
                        icon: Icons.chevron_left,
                        onTap: () => Navigator.maybePop(context),
                      ),
                      const Spacer(),
                      _CircleButton(icon: Icons.favorite_border, onTap: () {}),
                    ],
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: _BottomBar(
                  title: displayTitle,
                  serviceId: serviceId,
                  subtitle: displaySubtitle,
                  category: displayCategory,
                  badge: displayBadge,
                  icon: icon,
                  color: color,
                  tint: tint,
                  priceLabel: displayPrice,
                  deliveryModes: displayDeliveryModes,
                  scheduleType: apiService?.scheduleType ?? 'single_day',
                  durationDays: apiService?.durationDays,
                  durationMinutes: apiService?.durationMinutes,
                  sessionCount: apiService?.sessionCount,
                  sessionFrequency: apiService?.sessionFrequency ?? '',
                  totalDurationWeeks: apiService?.totalDurationWeeks,
                  loading: isLoadingService,
                ),
              ),
              if (isLoadingService)
                const Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  child: LinearProgressIndicator(
                    minHeight: 2,
                    color: _brand,
                    backgroundColor: Colors.transparent,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _HeroHeader extends StatelessWidget {
  final String heroLabel;
  final String imageUrl;

  const _HeroHeader({required this.heroLabel, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 210,
      width: double.infinity,
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (imageUrl.isNotEmpty)
              Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    CustomPaint(painter: _PatternPainter()),
              )
            else
              CustomPaint(painter: _PatternPainter()),
            Container(color: Colors.white.withValues(alpha: 0.14)),
            SafeArea(
              child: Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 220),
                  margin: const EdgeInsets.only(top: 18),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    heroLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _brand,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailPanel extends StatelessWidget {
  final String title;
  final String subtitle;
  final String category;
  final String badge;
  final IconData icon;
  final Color color;
  final Color tint;
  final String priceLabel;
  final String durationLabel;
  final String description;
  final List<String> highlights;
  final List<String> deliveryModes;
  final String preparationInstructions;
  final List<HealthProviderItem> providers;
  final String locationName;
  final List<ServiceMediaItem> media;

  const _DetailPanel({
    required this.title,
    required this.subtitle,
    required this.category,
    required this.badge,
    required this.icon,
    required this.color,
    required this.tint,
    required this.priceLabel,
    required this.durationLabel,
    required this.description,
    required this.highlights,
    required this.deliveryModes,
    required this.preparationInstructions,
    required this.providers,
    required this.locationName,
    required this.media,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 0),
      decoration: const BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Transform.translate(
            offset: const Offset(0, -10),
            child: _TopLabel(text: badge),
          ),
          _CategoryBadge(text: category, icon: icon, color: color, tint: tint),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              color: _ink,
              fontSize: 27,
              fontWeight: FontWeight.w900,
              height: 1.08,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: const TextStyle(
              color: _muted,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              height: 1.35,
            ),
          ),
          if (media.isNotEmpty) ...[
            const SizedBox(height: 18),
            _ServiceMediaGallery(media: media),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _InfoCard(
                  icon: Icons.payments_outlined,
                  title: 'Pricing',
                  value: priceLabel,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _InfoCard(
                  icon: Icons.schedule_outlined,
                  title: 'Schedule',
                  value: durationLabel,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _InfoCard(
                  icon: Icons.location_on_outlined,
                  title: 'Location',
                  value: locationName.isNotEmpty ? locationName : 'Online/At Home',
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            description.isNotEmpty ? description : subtitle,
            style: const TextStyle(
              color: _muted,
              fontSize: 14,
              fontWeight: FontWeight.w500,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('What\'s included'),
          const SizedBox(height: 12),
          ...(highlights.isEmpty
                  ? const [
                      'Care manager coordination',
                      'Provider matching',
                      'Schedule confirmation',
                    ]
                  : highlights)
              .map((item) => _CheckRow(text: item)),
          const SizedBox(height: 22),
          const _SectionTitle('How it\'s delivered'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children:
                (deliveryModes.isEmpty ? const ['home_visit'] : deliveryModes)
                    .map(
                      (mode) => _SmallChip(
                        icon: _deliveryIcon(mode),
                        text: _deliveryLabel(mode),
                      ),
                    )
                    .toList(),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('Where it happens'),
          const SizedBox(height: 12),
          _ProviderCard(color: color, tint: tint, providers: providers),
          const SizedBox(height: 10),
          const Center(
            child: Text(
              'Your Care Manager selects the best-fit provider for you.',
              style: TextStyle(
                color: Color(0xFFA29DAC),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (preparationInstructions.isNotEmpty) ...[
            const _SectionTitle('Preparation'),
            const SizedBox(height: 10),
            Text(
              preparationInstructions,
              style: const TextStyle(
                color: _muted,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
          ],
          const _CareManagerNote(),
        ],
      ),
    );
  }
}

class _ServiceMediaGallery extends StatefulWidget {
  final List<ServiceMediaItem> media;

  const _ServiceMediaGallery({required this.media});

  @override
  State<_ServiceMediaGallery> createState() => _ServiceMediaGalleryState();
}

class _ServiceMediaGalleryState extends State<_ServiceMediaGallery> {
  int _selectedIndex = 0;

  ServiceMediaItem get _selected => widget.media[_selectedIndex];

  void _previewVideo(ServiceMediaItem media) {
    if (!media.isVideo || media.url.isEmpty) return;
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.78),
      builder: (_) => _VideoPreviewDialog(media: media),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.media.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionTitle('Service media'),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: () => _previewVideo(_selected),
          child: Container(
            height: 178,
            width: double.infinity,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _line),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF2E244D).withValues(alpha: 0.05),
                  blurRadius: 16,
                  offset: const Offset(0, 7),
                ),
              ],
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (_selected.isImage)
                  Image.network(
                    _selected.url,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        CustomPaint(painter: _PatternPainter()),
                  )
                else
                  CustomPaint(painter: _PatternPainter()),
                if (_selected.isVideo)
                  Container(
                    color: Colors.black.withValues(alpha: 0.18),
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: _brand,
                          size: 36,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (widget.media.length > 1) ...[
          const SizedBox(height: 10),
          SizedBox(
            height: 66,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: widget.media.length,
              separatorBuilder: (_, _) => const SizedBox(width: 9),
              itemBuilder: (context, index) {
                final item = widget.media[index];
                final selected = index == _selectedIndex;
                return GestureDetector(
                  onTap: () => setState(() => _selectedIndex = index),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 78,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected ? _brand : _line,
                        width: selected ? 2 : 1,
                      ),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (item.isImage)
                          Image.network(
                            item.url,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(color: const Color(0xFFF4EFFB)),
                          )
                        else
                          Container(color: const Color(0xFFF4EFFB)),
                        if (item.isVideo)
                          const Center(
                            child: Icon(
                              Icons.play_circle_fill,
                              color: _brand,
                              size: 24,
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _VideoPreviewDialog extends StatefulWidget {
  final ServiceMediaItem media;

  const _VideoPreviewDialog({required this.media});

  @override
  State<_VideoPreviewDialog> createState() => _VideoPreviewDialogState();
}

class _VideoPreviewDialogState extends State<_VideoPreviewDialog> {
  late final VideoPlayerController _controller;
  late final Future<void> _initialize;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.media.url));
    _initialize = _controller.initialize().then((_) {
      _controller
        ..setLooping(true)
        ..play();
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 34),
      backgroundColor: Colors.transparent,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: ColoredBox(
          color: Colors.black,
          child: Stack(
            children: [
              FutureBuilder<void>(
                future: _initialize,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const SizedBox(
                      height: 260,
                      child: Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                    );
                  }
                  if (snapshot.hasError || !_controller.value.isInitialized) {
                    return const SizedBox(
                      height: 260,
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'Unable to preview this video.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    );
                  }
                  return AspectRatio(
                    aspectRatio: _controller.value.aspectRatio,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        VideoPlayer(_controller),
                        _VideoControls(controller: _controller),
                      ],
                    ),
                  );
                },
              ),
              Positioned(
                top: 8,
                right: 8,
                child: IconButton.filled(
                  onPressed: () => Navigator.maybePop(context),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black.withValues(alpha: 0.48),
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.close),
                  tooltip: 'Close',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VideoControls extends StatefulWidget {
  final VideoPlayerController controller;

  const _VideoControls({required this.controller});

  @override
  State<_VideoControls> createState() => _VideoControlsState();
}

class _VideoControlsState extends State<_VideoControls> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onVideoChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onVideoChanged);
    super.dispose();
  }

  void _onVideoChanged() {
    if (mounted) setState(() {});
  }

  void _togglePlayback() {
    widget.controller.value.isPlaying
        ? widget.controller.pause()
        : widget.controller.play();
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.controller.value;
    return Positioned.fill(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _togglePlayback,
        child: AnimatedOpacity(
          opacity: value.isPlaying ? 0 : 1,
          duration: const Duration(milliseconds: 180),
          child: ColoredBox(
            color: Colors.black.withValues(alpha: 0.24),
            child: Center(
              child: Icon(
                value.isPlaying
                    ? Icons.pause_circle_filled
                    : Icons.play_circle_filled,
                color: Colors.white,
                size: 62,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _InfoCard({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 96,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _brand, size: 17),
          const Spacer(),
          Text(
            title,
            style: const TextStyle(
              color: _muted,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _ink,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProviderCard extends StatelessWidget {
  final Color color;
  final Color tint;
  final List<HealthProviderItem> providers;

  const _ProviderCard({
    required this.color,
    required this.tint,
    required this.providers,
  });

  @override
  Widget build(BuildContext context) {
    final provider = providers.isNotEmpty ? providers.first : null;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2E244D).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.business_outlined, color: color, size: 23),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  provider?.name.isNotEmpty == true
                      ? provider!.name
                      : 'Provider matching',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  provider?.city.isNotEmpty == true
                      ? provider!.city
                      : 'Your Care Manager will assign the best-fit provider.',
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFF0EAFF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.star, color: _brand, size: 12),
                SizedBox(width: 3),
                Text(
                  '4.7',
                  style: TextStyle(
                    color: _brand,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CareManagerNote extends StatelessWidget {
  const _CareManagerNote();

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
          Icon(Icons.health_and_safety_outlined, color: _brand, size: 18),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Your Care Manager arranges everything end-to-end. You will get a confirmation with timing and any charges before anything is booked.',
              style: TextStyle(
                color: Color(0xFF6E6680),
                fontSize: 13,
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

class _BottomBar extends StatelessWidget {
  final String serviceId;
  final String title;
  final String subtitle;
  final String category;
  final String badge;
  final IconData icon;
  final Color color;
  final Color tint;
  final String priceLabel;
  final List<String> deliveryModes;
  final String scheduleType;
  final int? durationDays;
  final int? durationMinutes;
  final int? sessionCount;
  final String sessionFrequency;
  final int? totalDurationWeeks;
  final bool loading;

  const _BottomBar({
    required this.serviceId,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.badge,
    required this.icon,
    required this.color,
    required this.tint,
    required this.priceLabel,
    required this.deliveryModes,
    required this.scheduleType,
    required this.durationDays,
    required this.durationMinutes,
    required this.sessionCount,
    required this.sessionFrequency,
    required this.totalDurationWeeks,
    required this.loading,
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
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pricing',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  priceLabel.isNotEmpty ? priceLabel : badge,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _brand,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                    height: 1.05,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 160,
            height: 58,
            child: ElevatedButton(
              onPressed: loading
                  ? null
                  : () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ServiceRequestScreen(
                            serviceId: serviceId,
                            title: title,
                            subtitle: subtitle,
                            category: category,
                            icon: icon,
                            color: color,
                            tint: tint,
                            deliveryModes: deliveryModes,
                            scheduleType: scheduleType,
                            durationDays: durationDays,
                            durationMinutes: durationMinutes,
                            sessionCount: sessionCount,
                            sessionFrequency: sessionFrequency,
                            totalDurationWeeks: totalDurationWeeks,
                          ),
                        ),
                      );
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: _brand,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      'Request this service',
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        height: 1.05,
                      ),
                    ),
                  ),
                  SizedBox(width: 10),
                  Icon(Icons.arrow_forward, size: 18),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color color;
  final Color tint;

  const _CategoryBadge({
    required this.text,
    required this.icon,
    required this.color,
    required this.tint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 13),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _TopLabel extends StatelessWidget {
  final String text;

  const _TopLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFF15915D),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text == 'Arranged for you' ? 'Recommended for you' : text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  final String text;

  const _CheckRow({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 22,
            height: 22,
            decoration: const BoxDecoration(
              color: Color(0xFFDFF7E9),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check, color: Color(0xFF1FAA62), size: 15),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Color(0xFF716D7E),
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SmallChip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _SmallChip({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF2EFF7),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: _muted, size: 13),
          const SizedBox(width: 5),
          Text(
            text,
            style: const TextStyle(
              color: Color(0xFF716D7E),
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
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
      return mode.replaceAll('_', ' ');
  }
}

String _deliverySubtitle(String mode) {
  switch (mode) {
    case 'at_lab':
      return 'Visit a matched lab or centre.';
    case 'at_venue':
      return 'Attend at the provider venue.';
    case 'online':
      return 'Connect through a virtual session.';
    case 'in_clinic':
      return 'Visit the clinic for this service.';
    case 'home_visit':
      return 'A provider comes to your home.';
    default:
      return 'Care Manager will coordinate this option.';
  }
}

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

bool _sameDate(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

bool _isDateInRange(DateTime date, DateTime start, DateTime end) {
  final value = _dateOnly(date);
  final rangeStart = _dateOnly(start);
  final rangeEnd = _dateOnly(end);
  return !value.isBefore(rangeStart) && !value.isAfter(rangeEnd);
}

String _isoDate(DateTime date) {
  final normalized = _dateOnly(date);
  return '${normalized.year.toString().padLeft(4, '0')}-'
      '${normalized.month.toString().padLeft(2, '0')}-'
      '${normalized.day.toString().padLeft(2, '0')}';
}

String _friendlyDate(DateTime date) =>
    '${_weekdayShort(date)} ${date.day} ${_monthName(date.month)}';

String _weekdayShort(DateTime date) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  return days[date.weekday - 1];
}

String _monthName(int month) {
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
  return months[month - 1];
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'HP';
  if (parts.length == 1) {
    final word = parts.first;
    return word.substring(0, word.length < 2 ? word.length : 2).toUpperCase();
  }
  return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
}

Color _memberBg(int index) {
  const colors = [
    Color(0xFFEAF1FF),
    Color(0xFFFFF0F0),
    Color(0xFFF1E9FF),
    Color(0xFFE7F7EF),
  ];
  return colors[index % colors.length];
}

Color _memberFg(int index) {
  const colors = [
    Color(0xFF2858C8),
    Color(0xFFC22D2D),
    _brand,
    Color(0xFF168C5E),
  ];
  return colors[index % colors.length];
}

String _serviceTypeLabel(String type) {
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

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: _ink,
        fontSize: 15,
        fontWeight: FontWeight.w900,
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 36,
        height: 36,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: const Color(0xFF5F5B6E), size: 20),
      ),
    );
  }
}

class ServiceRequestScreen extends ConsumerStatefulWidget {
  final String serviceId;
  final String title;
  final String subtitle;
  final String category;
  final IconData icon;
  final Color color;
  final Color tint;
  final List<String> deliveryModes;
  final String scheduleType;
  final int? durationDays;
  final int? durationMinutes;
  final int? sessionCount;
  final String sessionFrequency;
  final int? totalDurationWeeks;

  const ServiceRequestScreen({
    super.key,
    required this.serviceId,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.icon,
    required this.color,
    required this.tint,
    required this.deliveryModes,
    required this.scheduleType,
    required this.durationDays,
    required this.durationMinutes,
    required this.sessionCount,
    required this.sessionFrequency,
    required this.totalDurationWeeks,
  });

  @override
  ConsumerState<ServiceRequestScreen> createState() => _ServiceRequestScreenState();
}

class _ServiceRequestScreenState extends ConsumerState<ServiceRequestScreen> {
  int _step = 0;
  int _memberIndex = 0;
  int _deliveryIndex = 0;
  int _timeIndex = 0;
  late DateTime _focusedMonth;
  late DateTime _selectedDate;
  bool _submitting = false;
  bool _loadingMembers = true;
  String _memberError = '';
  String _patientNotes = '';
  List<ServicePatientOption> _members = const [];

  static const _times = ['Morning', 'Afternoon', 'Evening'];
  static const _supportedDeliveryModes = {
    'home_visit',
    'at_lab',
    'at_venue',
    'online',
    'in_clinic',
  };

  String get _normalizedScheduleType {
    final value = widget.scheduleType.trim().toLowerCase();
    return value.isEmpty ? 'single_day' : value;
  }

  bool get _isMultiDaySchedule => _normalizedScheduleType == 'multi_day';

  bool get _isRecurringSchedule => _normalizedScheduleType == 'recurring';

  int get _effectiveDurationDays {
    final days = widget.durationDays ?? 0;
    if (_isMultiDaySchedule && days > 1) return days;
    return 1;
  }

  DateTime get _firstSelectableDate {
    final today = _dateOnly(DateTime.now());
    return today.add(const Duration(days: 1));
  }

  DateTime get _selectedRangeEnd =>
      _selectedDate.add(Duration(days: _effectiveDurationDays - 1));

  bool get _canGoToPreviousMonth {
    final firstMonth = DateTime(
      _firstSelectableDate.year,
      _firstSelectableDate.month,
    );
    return _focusedMonth.isAfter(firstMonth);
  }

  List<String> get _availableDeliveryModes {
    final seen = <String>{};
    final modes = widget.deliveryModes
        .map((mode) => mode.trim().toLowerCase())
        .where(
          (mode) =>
              mode.isNotEmpty &&
              _supportedDeliveryModes.contains(mode) &&
              seen.add(mode),
        )
        .toList();
    return modes.isEmpty ? const ['home_visit'] : modes;
  }

  bool get _showsDeliveryStep => _availableDeliveryModes.length > 1;

  int get _totalSteps => _showsDeliveryStep ? 4 : 3;

  int get _lastStep => _totalSteps - 1;

  bool get _isReviewStep => _step == _lastStep;

  bool get _isDeliveryStep => _showsDeliveryStep && _step == 1;

  bool get _isScheduleStep => _showsDeliveryStep ? _step == 2 : _step == 1;

  String get _scheduleTitle {
    if (_isRecurringSchedule) return 'Choose the first session';
    if (_isMultiDaySchedule) return 'Choose the start date';
    return 'Choose a preferred date';
  }

  String get _scheduleSubtitle {
    if (_isRecurringSchedule) {
      return 'Your Care Manager confirms the full recurring plan after this request.';
    }
    if (_isMultiDaySchedule) {
      return 'Pick the first day. The calendar highlights the full service window.';
    }
    return 'Pick a preferred day and time. Your Care Manager confirms the exact slot.';
  }

  String get _scheduleSummary {
    if (_isMultiDaySchedule && _effectiveDurationDays > 1) {
      return '${_friendlyDate(_selectedDate)} - ${_friendlyDate(_selectedRangeEnd)}';
    }
    return _friendlyDate(_selectedDate);
  }

  String get _scheduleDetail {
    if (_isRecurringSchedule) {
      final sessions = widget.sessionCount != null && widget.sessionCount! > 0
          ? '${widget.sessionCount} sessions'
          : 'Recurring sessions';
      final frequency = widget.sessionFrequency.trim().replaceAll('_', ' ');
      final weeks =
          widget.totalDurationWeeks != null && widget.totalDurationWeeks! > 0
          ? 'over ${widget.totalDurationWeeks} weeks'
          : '';
      final parts = [
        sessions,
        if (frequency.isNotEmpty) frequency,
        if (weeks.isNotEmpty) weeks,
      ];
      return parts.join(' - ');
    }
    if (_isMultiDaySchedule && _effectiveDurationDays > 1) {
      return '$_effectiveDurationDays consecutive days';
    }
    if (widget.durationMinutes != null && widget.durationMinutes! > 0) {
      return '${widget.durationMinutes} minute appointment';
    }
    return 'Preferred slot';
  }

  @override
  void initState() {
    super.initState();
    _selectedDate = _firstSelectableDate;
    _focusedMonth = DateTime(_selectedDate.year, _selectedDate.month);
    _loadMembers();
  }

  Future<void> _loadMembers() async {
    setState(() {
      _loadingMembers = true;
      _memberError = '';
    });
    try {
      final members = await ref.read(servicesRepositoryProvider).listRequestPatients();
      if (!mounted) return;
      setState(() {
        _members = members;
        if (_memberIndex >= _members.length) _memberIndex = 0;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _memberError = ErrorHandler.getMessage(e);
      });
    } finally {
      if (mounted) setState(() => _loadingMembers = false);
    }
  }

  Future<void> _continue() async {
    if (_step == 0 && _members.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please wait while family members load.')),
      );
      return;
    }
    if (_step < _lastStep) {
      setState(() => _step++);
      return;
    }
    setState(() => _submitting = true);
    try {
      final selectedMember = _members[_memberIndex];
      final deliveryMode = _availableDeliveryModes[_deliveryIndex];
      final createdRequest = await ref.read(servicesRepositoryProvider).createMyRequest(
        serviceId: widget.serviceId,
        patientId: selectedMember.id,
        requestedForUserId: selectedMember.id,
        preferredStartDate: _isoDate(_selectedDate),
        preferredTime: _times[_timeIndex].toLowerCase(),
        preferredDeliveryMode: deliveryMode,
        patientNotes: _patientNotes.trim(),
      );
      if (!mounted) return;
      if (createdRequest.id.isNotEmpty) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ServiceRequestConfirmationScreen(
              request: createdRequest,
              serviceTitle: widget.title,
              patientName: selectedMember.name,
              deliveryLabel: _deliveryLabel(deliveryMode),
              preferredLabel: '${_scheduleSummary} - ${_times[_timeIndex]}',
            ),
          ),
        );
      } else {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Service request submitted successfully')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ErrorHandler.getMessage(e))),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            _RequestHeader(
              step: _step,
              totalSteps: _totalSteps,
              onBack: () {
                if (_step == 0) {
                  Navigator.maybePop(context);
                } else {
                  setState(() => _step--);
                }
              },
              onClose: () => Navigator.maybePop(context),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
                children: [
                  _RequestServiceCard(
                    title: widget.title,
                    category: widget.category,
                    icon: widget.icon,
                    color: widget.color,
                    tint: widget.tint,
                  ),
                  const SizedBox(height: 20),
                  if (_step == 0) _buildMemberStep(),
                  if (_isDeliveryStep) _buildDeliveryStep(),
                  if (_isScheduleStep) _buildScheduleStep(),
                  if (_isReviewStep) _buildReviewStep(),
                ],
              ),
            ),
            _RequestBottomButton(
              label: _isReviewStep ? 'Submit request' : 'Continue',
              icon: _isReviewStep ? Icons.send_outlined : Icons.arrow_forward,
              onPressed: _submitting ? null : _continue,
              loading: _submitting,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMemberStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _RequestTitle(
          title: 'Who is this for?',
          subtitle: 'Select a family member.',
        ),
        const SizedBox(height: 16),
        if (_loadingMembers)
          const _LoadingRequestBox(message: 'Loading family members...')
        else if (_memberError.isNotEmpty)
          _RequestErrorBox(message: _memberError, onRetry: _loadMembers)
        else if (_members.isEmpty)
          const _LoadingRequestBox(message: 'No family members found.')
        else
          ...List.generate(_members.length, (index) {
            final member = _members[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _MemberOption(
                selected: _memberIndex == index,
                name: member.name,
                relation: member.relation,
                initials: _initials(member.name),
                bg: _memberBg(index),
                fg: _memberFg(index),
                onTap: () => setState(() => _memberIndex = index),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildDeliveryStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _RequestTitle(
          title: 'How would you like it?',
          subtitle: 'Choose a delivery option for this service.',
        ),
        const SizedBox(height: 16),
        ...List.generate(_availableDeliveryModes.length, (index) {
          final mode = _availableDeliveryModes[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _DeliveryOption(
              selected: _deliveryIndex == index,
              icon: _deliveryIcon(mode),
              title: _deliveryLabel(mode),
              subtitle: _deliverySubtitle(mode),
              onTap: () => setState(() => _deliveryIndex = index),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildScheduleStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _RequestTitle(
          title: _scheduleTitle,
          subtitle: _scheduleSubtitle,
        ),
        const SizedBox(height: 16),
        _CalendarPicker(
          focusedMonth: _focusedMonth,
          selectedDate: _selectedDate,
          rangeEnd: _selectedRangeEnd,
          firstSelectableDate: _firstSelectableDate,
          showRange: _isMultiDaySchedule && _effectiveDurationDays > 1,
          onPreviousMonth: _canGoToPreviousMonth
              ? () => setState(() {
                    _focusedMonth = DateTime(
                      _focusedMonth.year,
                      _focusedMonth.month - 1,
                    );
                  })
              : null,
          onNextMonth: () => setState(() {
            _focusedMonth = DateTime(
              _focusedMonth.year,
              _focusedMonth.month + 1,
            );
          }),
          onDateSelected: (date) => setState(() => _selectedDate = date),
        ),
        const SizedBox(height: 14),
        _ScheduleSelectionCard(
          icon: _isRecurringSchedule
              ? Icons.repeat_outlined
              : _isMultiDaySchedule
              ? Icons.date_range_outlined
              : Icons.event_available_outlined,
          title: _scheduleSummary,
          subtitle: _scheduleDetail,
        ),
        const SizedBox(height: 18),
        const Text(
          'Time of day',
          style: TextStyle(
            color: _muted,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: List.generate(_times.length, (index) {
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: index == _times.length - 1 ? 0 : 8,
                ),
                child: _TimeOption(
                  selected: _timeIndex == index,
                  label: _times[index],
                  onTap: () => setState(() => _timeIndex = index),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 18),
        const _WarningBox(),
      ],
    );
  }

  Widget _buildReviewStep() {
    final member = _members[_memberIndex];
    final delivery = _deliveryLabel(_availableDeliveryModes[_deliveryIndex]);
    final preferred = '$_scheduleSummary - ${_times[_timeIndex]}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _RequestTitle(
          title: 'Review request',
          subtitle: 'Confirm the details below.',
        ),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _line),
          ),
          child: Column(
            children: [
              _ReviewRow(
                icon: Icons.adjust_outlined,
                label: 'Service',
                value: widget.title,
              ),
              const Divider(height: 1, color: _line),
              _ReviewRow(
                icon: Icons.person_outline,
                label: 'For',
                value: member.name,
              ),
              const Divider(height: 1, color: _line),
              _ReviewRow(
                icon: Icons.science_outlined,
                label: 'Delivery',
                value: delivery,
              ),
              const Divider(height: 1, color: _line),
              _ReviewRow(
                icon: Icons.calendar_today_outlined,
                label: 'Preferred',
                value: preferred,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Notes for your Care Manager (optional)',
          style: TextStyle(
            color: Color(0xFF716D7E),
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          maxLines: 4,
          onChanged: (value) => _patientNotes = value,
          decoration: InputDecoration(
            hintText: 'Anything we should know?',
            hintStyle: const TextStyle(color: Color(0xFFA7A2B0), fontSize: 14),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _line),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _line),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: _brand),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const _CareManagerNote(),
      ],
    );
  }
}

class ServiceRequestConfirmationScreen extends StatelessWidget {
  final ServiceRequestItem request;
  final String serviceTitle;
  final String patientName;
  final String deliveryLabel;
  final String preferredLabel;

  const ServiceRequestConfirmationScreen({
    super.key,
    required this.request,
    required this.serviceTitle,
    required this.patientName,
    required this.deliveryLabel,
    required this.preferredLabel,
  });

  @override
  Widget build(BuildContext context) {
    final service = request.serviceTitle.isNotEmpty
        ? request.serviceTitle
        : serviceTitle;
    final patient = request.patientName.isNotEmpty
        ? request.patientName
        : patientName;
    final deliveryMode = request.deliveryMode.isNotEmpty
        ? request.deliveryMode
        : request.preferredDeliveryMode;
    final delivery = deliveryMode.isNotEmpty
        ? _deliveryLabel(deliveryMode)
        : deliveryLabel;
    final preferred = _confirmationPreferred(request);
    final summaryPreferred = preferred.isNotEmpty ? preferred : preferredLabel;

    return Scaffold(
      backgroundColor: _brand,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: _brand,
          systemNavigationBarColor: _brand,
        ),
        child: SafeArea(
          child: Stack(
            children: [
              const Positioned.fill(child: CustomPaint(painter: _SuccessArcPainter())),
              LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxHeight < 720;
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(28, 18, 28, 22),
                    child: Column(
                      children: [
                        Spacer(flex: compact ? 2 : 3),
                        const _SuccessMark(),
                        SizedBox(height: compact ? 30 : 44),
                        const Text(
                          'Request sent',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 43,
                            height: 1.05,
                            fontWeight: FontWeight.w500,
                            fontFamily: 'Georgia',
                          ),
                        ),
                        const SizedBox(height: 22),
                        const Text(
                          'Amit, your Care Manager, will arrange the provider and timing and confirm with you - usually within a few hours.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFFE0D5FF),
                            fontSize: 22,
                            height: 1.42,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: compact ? 34 : 58),
                        _ConfirmationSummaryCard(
                          service: service,
                          patient: patient,
                          delivery: delivery,
                          preferred: summaryPreferred,
                        ),
                        const Spacer(flex: 4),
                        SizedBox(
                          width: double.infinity,
                          height: 62,
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const ServiceRequestsScreen(),
                                ),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: _brand,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: const Text(
                              'View my requests',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SuccessMark extends StatelessWidget {
  const _SuccessMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.check_rounded, color: Colors.white, size: 58),
    );
  }
}

class _ConfirmationSummaryCard extends StatelessWidget {
  final String service;
  final String patient;
  final String delivery;
  final String preferred;

  const _ConfirmationSummaryCard({
    required this.service,
    required this.patient,
    required this.delivery,
    required this.preferred,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          _ConfirmationRow(label: 'Service', value: service),
          _ConfirmationDivider(),
          _ConfirmationRow(label: 'For', value: patient),
          _ConfirmationDivider(),
          _ConfirmationRow(label: 'Delivery', value: delivery),
          _ConfirmationDivider(),
          _ConfirmationRow(label: 'Preferred', value: preferred),
        ],
      ),
    );
  }
}

class _ConfirmationRow extends StatelessWidget {
  final String label;
  final String value;

  const _ConfirmationRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 104,
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFFC9B9F4),
                fontSize: 18,
                height: 1.15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              value.isEmpty ? 'Pending' : value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                height: 1.15,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfirmationDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: const EdgeInsets.only(left: 124),
      color: Colors.white.withValues(alpha: 0.17),
    );
  }
}

class _SuccessArcPainter extends CustomPainter {
  const _SuccessArcPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(size.width * 0.34, size.height * 0.54),
        radius: size.width * 0.24,
      ),
      2.85,
      5.2,
      false,
      paint,
    );
    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(size.width * 0.79, size.height * 0.52),
        radius: size.width * 0.30,
      ),
      2.85,
      3.72,
      false,
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

String _confirmationPreferred(ServiceRequestItem request) {
  final date = _confirmationDate(request.preferredStartDate);
  final time = _confirmationTitle(request.preferredTime);
  final parts = [
    if (date.isNotEmpty) date,
    if (time.isNotEmpty) time,
  ];
  return parts.join(' - ');
}

String _confirmationDate(String value) {
  if (value.isEmpty) return '';
  try {
    final date = DateTime.parse(value).toLocal();
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return '${weekdays[date.weekday - 1]} ${date.day}';
  } catch (_) {
    return value;
  }
}

String _confirmationTitle(String value) {
  final normalized = value.replaceAll('_', ' ').trim();
  if (normalized.isEmpty) return '';
  return normalized
      .split(' ')
      .where((part) => part.isNotEmpty)
      .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');
}

class _LoadingRequestBox extends StatelessWidget {
  final String message;

  const _LoadingRequestBox({required this.message});

  @override
  Widget build(BuildContext context) {
    final isLoading = message.toLowerCase().contains('loading');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _line),
      ),
      child: Row(
        children: [
          if (isLoading)
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: _brand),
            )
          else
            const Icon(Icons.person_search_outlined, color: _muted, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: _muted,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestErrorBox extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _RequestErrorBox({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF1F1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFFD4D4)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Color(0xFFD33333), size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Color(0xFF8F2222),
                fontSize: 13,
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

class _RequestHeader extends StatelessWidget {
  final int step;
  final int totalSteps;
  final VoidCallback onBack;
  final VoidCallback onClose;

  const _RequestHeader({
    required this.step,
    required this.totalSteps,
    required this.onBack,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: onBack,
                icon: const Icon(Icons.chevron_left, color: Color(0xFF5F5B6E)),
              ),
              Expanded(
                child: Text(
                  'Step ${step + 1} of $totalSteps',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              IconButton(
                onPressed: onClose,
                icon: const Icon(Icons.close, color: Color(0xFFA4A0B2)),
              ),
            ],
          ),
          Row(
            children: List.generate(totalSteps, (index) {
              return Expanded(
                child: Container(
                  height: 4,
                  margin: EdgeInsets.only(
                    right: index == totalSteps - 1 ? 0 : 3,
                  ),
                  decoration: BoxDecoration(
                    color: index <= step ? _brand : _line,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

class _RequestServiceCard extends StatelessWidget {
  final String title;
  final String category;
  final IconData icon;
  final Color color;
  final Color tint;

  const _RequestServiceCard({
    required this.title,
    required this.category,
    required this.icon,
    required this.color,
    required this.tint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _line),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  category,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const _RequestTitle({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _ink,
            fontSize: 23,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            color: _muted,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _MemberOption extends StatelessWidget {
  final bool selected;
  final String name;
  final String relation;
  final String initials;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  const _MemberOption({
    required this.selected,
    required this.name,
    required this.relation,
    required this.initials,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _SelectableShell(
      selected: selected,
      onTap: onTap,
      child: Row(
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: bg,
            child: Text(
              initials,
              style: TextStyle(
                color: fg,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  relation,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          _RadioDot(selected: selected),
        ],
      ),
    );
  }
}

class _DeliveryOption extends StatelessWidget {
  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _DeliveryOption({
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _SelectableShell(
      selected: selected,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: selected ? _brand : const Color(0xFFF2EFF7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: selected ? Colors.white : _muted,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          _RadioDot(selected: selected),
        ],
      ),
    );
  }
}

class _SelectableShell extends StatelessWidget {
  final bool selected;
  final Widget child;
  final VoidCallback onTap;

  const _SelectableShell({
    required this.selected,
    required this.child,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFF5EDFF) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? _brand : _line,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: child,
      ),
    );
  }
}

class _RadioDot extends StatelessWidget {
  final bool selected;

  const _RadioDot({required this.selected});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? _brand : const Color(0xFFD9D5E3),
          width: 2,
        ),
      ),
      child: selected
          ? Center(
              child: Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: _brand,
                  shape: BoxShape.circle,
                ),
              ),
            )
          : null,
    );
  }
}

class _CalendarPicker extends StatelessWidget {
  final DateTime focusedMonth;
  final DateTime selectedDate;
  final DateTime rangeEnd;
  final DateTime firstSelectableDate;
  final bool showRange;
  final VoidCallback? onPreviousMonth;
  final VoidCallback onNextMonth;
  final ValueChanged<DateTime> onDateSelected;

  const _CalendarPicker({
    required this.focusedMonth,
    required this.selectedDate,
    required this.rangeEnd,
    required this.firstSelectableDate,
    required this.showRange,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onDateSelected,
  });

  @override
  Widget build(BuildContext context) {
    final firstDay = DateTime(focusedMonth.year, focusedMonth.month);
    final dayCount = DateTime(focusedMonth.year, focusedMonth.month + 1, 0).day;
    final leadingBlanks = firstDay.weekday - 1;
    final totalCells = ((leadingBlanks + dayCount + 6) ~/ 7) * 7;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              _CalendarArrowButton(
                icon: Icons.chevron_left,
                onTap: onPreviousMonth,
              ),
              Expanded(
                child: Text(
                  '${_monthName(focusedMonth.month)} ${focusedMonth.year}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              _CalendarArrowButton(
                icon: Icons.chevron_right,
                onTap: onNextMonth,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: List.generate(7, (index) {
              const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
              return Expanded(
                child: Center(
                  child: Text(
                    days[index],
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            itemCount: totalCells,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 1,
            ),
            itemBuilder: (context, index) {
              final dayNumber = index - leadingBlanks + 1;
              if (dayNumber < 1 || dayNumber > dayCount) {
                return const SizedBox.shrink();
              }
              final date = DateTime(
                focusedMonth.year,
                focusedMonth.month,
                dayNumber,
              );
              final disabled = date.isBefore(firstSelectableDate);
              final selected = _sameDate(date, selectedDate);
              final inRange =
                  showRange &&
                  !selected &&
                  _isDateInRange(date, selectedDate, rangeEnd);
              return _CalendarDayCell(
                date: date,
                selected: selected,
                inRange: inRange,
                disabled: disabled,
                onTap: disabled ? null : () => onDateSelected(date),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CalendarArrowButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _CalendarArrowButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: onTap == null
              ? const Color(0xFFF7F5FB)
              : const Color(0xFFF2ECFF),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 20,
          color: onTap == null ? const Color(0xFFC6C1D0) : _brand,
        ),
      ),
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  final DateTime date;
  final bool selected;
  final bool inRange;
  final bool disabled;
  final VoidCallback? onTap;

  const _CalendarDayCell({
    required this.date,
    required this.selected,
    required this.inRange,
    required this.disabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isToday = _sameDate(date, _dateOnly(DateTime.now()));
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? _brand
              : inRange
                  ? const Color(0xFFF0E8FF)
                  : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? _brand
                : isToday && !disabled
                    ? const Color(0xFFD9C5FF)
                    : Colors.transparent,
          ),
        ),
        child: Text(
          date.day.toString(),
          style: TextStyle(
            color: selected
                ? Colors.white
                : disabled
                    ? const Color(0xFFC6C1D0)
                    : inRange
                        ? _brand
                        : _ink,
            fontSize: 13,
            fontWeight: selected || inRange ? FontWeight.w900 : FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _ScheduleSelectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _ScheduleSelectionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF5EDFF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE0D1FF)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: _brand, size: 20),
          ),
          const SizedBox(width: 12),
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
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimeOption extends StatelessWidget {
  final bool selected;
  final String label;
  final VoidCallback onTap;

  const _TimeOption({
    required this.selected,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFF5EDFF) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? const Color(0xFFD9C5FF) : _line),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? _brand : _muted,
            fontSize: 12,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _WarningBox extends StatelessWidget {
  const _WarningBox();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF2D8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF6D99E)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.warning_amber_outlined,
            color: Color(0xFFD48A15),
            size: 20,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'This test requires 10-12 hours of fasting. A morning slot is recommended.',
              style: TextStyle(
                color: Color(0xFF8A6419),
                fontSize: 12,
                fontWeight: FontWeight.w700,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ReviewRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Icon(icon, color: _brand, size: 16),
          const SizedBox(width: 12),
          SizedBox(
            width: 78,
            child: Text(
              label,
              style: const TextStyle(
                color: _muted,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: const TextStyle(
                color: _ink,
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RequestBottomButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool loading;

  const _RequestBottomButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        18,
        10,
        18,
        10 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: const BoxDecoration(
        color: _bg,
        border: Border(top: BorderSide(color: _line)),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 54,
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: _brand,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.white,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(icon, size: 17),
                  ],
                ),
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
