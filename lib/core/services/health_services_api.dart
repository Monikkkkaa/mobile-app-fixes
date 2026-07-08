import 'dart:convert';

import '../config/app_config.dart';
import '../network/api_client.dart';
import 'auth_service.dart';

class HealthServicesApi {
  HealthServicesApi._();
  static final instance = HealthServicesApi._();

  Future<List<HealthServiceItem>> listServices({
    String? type,
    String status = 'active',
  }) async {
    final query = <String, String>{};
    if (type != null && type.isNotEmpty) query['type'] = type;
    if (status.isNotEmpty) query['status'] = status;
    final suffix = query.isEmpty ? '' : '?${Uri(queryParameters: query).query}';
    final token = await AuthService.instance.ensureAccessToken();
    final res = await ApiClient.instance.get(
      '/api/v1/services$suffix',
      token: token,
    );
    final data = res['data'];
    final list = data is List ? data : const [];
    return list
        .whereType<Map>()
        .map(
          (item) => HealthServiceItem.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  Future<HealthServiceDetail> getService(String serviceId) async {
    final token = await AuthService.instance.ensureAccessToken();
    final res = await ApiClient.instance.get(
      '/api/v1/services/$serviceId',
      token: token,
    );
    final data = res['data'];
    if (data is! Map) {
      throw const ApiException(0, 'Invalid service response');
    }
    return HealthServiceDetail.fromJson(Map<String, dynamic>.from(data));
  }

  Future<ServiceRequestItem> createMyRequest({
    required String serviceId,
    String? patientId,
    String? requestedForUserId,
    String? preferredStartDate,
    String? preferredTime,
    String? preferredDeliveryMode,
    String? patientNotes,
    String? address,
  }) async {
    final token = await AuthService.instance.ensureAccessToken();
    final res = await ApiClient.instance.post('/api/v1/me/service-requests', {
      'service_id': serviceId,
      if ((patientId ?? '').isNotEmpty) 'patient_id': patientId,
      if ((requestedForUserId ?? '').isNotEmpty)
        'requested_for_user_id': requestedForUserId,
      if ((preferredStartDate ?? '').isNotEmpty)
        'preferred_start_date': preferredStartDate,
      if ((preferredTime ?? '').isNotEmpty) 'preferred_time': preferredTime,
      if ((preferredDeliveryMode ?? '').isNotEmpty)
        'preferred_delivery_mode': preferredDeliveryMode,
      if ((patientNotes ?? '').isNotEmpty) 'patient_notes': patientNotes,
      if ((address ?? '').isNotEmpty) 'address': address,
    }, token: token);
    final data = res['data'];
    if (data is Map) {
      final request = data['request'] is Map ? data['request'] : data;
      return ServiceRequestItem.fromJson(
        Map<String, dynamic>.from(request as Map),
      );
    }
    return ServiceRequestItem.empty();
  }

  Future<List<ServiceRequestItem>> listMyRequests({String? status}) async {
    final token = await AuthService.instance.ensureAccessToken();
    final suffix = status == null || status.isEmpty
        ? ''
        : '?${Uri(queryParameters: {'status': status}).query}';
    final res = await ApiClient.instance.get(
      '/api/v1/me/service-requests$suffix',
      token: token,
    );
    final data = res['data'];
    final list = data is List ? data : const [];
    return list
        .whereType<Map>()
        .map(
          (item) =>
              ServiceRequestItem.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  Future<ServiceRequestDetail> getMyRequest(String requestId) async {
    final token = await AuthService.instance.ensureAccessToken();
    final res = await ApiClient.instance.get(
      '/api/v1/me/service-requests/$requestId',
      token: token,
    );
    final data = res['data'];
    if (data is! Map) {
      throw const ApiException(0, 'Invalid service request response');
    }
    return ServiceRequestDetail.fromJson(Map<String, dynamic>.from(data));
  }

  Future<List<ServicePatientOption>> listRequestPatients() async {
    final token = await AuthService.instance.ensureAccessToken();
    final profileRes = await ApiClient.instance.get(
      '/api/v1/profile',
      token: token,
    );
    final profile = profileRes['data'] is Map
        ? Map<String, dynamic>.from(profileRes['data'] as Map)
        : <String, dynamic>{};

    final patients = <ServicePatientOption>[];
    final self = ServicePatientOption.fromJson(profile, relation: 'Self');
    if (self.id.isNotEmpty) {
      patients.add(self);
    }

    try {
      final childrenRes = await ApiClient.instance.get(
        '/api/v1/profile/children',
        token: token,
      );
      final children = childrenRes['data'] is List
          ? childrenRes['data'] as List
          : const [];
      for (final child in children.whereType<Map>()) {
        final option = ServicePatientOption.fromJson(
          Map<String, dynamic>.from(child),
          relation: 'Child',
        );
        if (option.id.isNotEmpty &&
            !patients.any((patient) => patient.id == option.id)) {
          patients.add(option);
        }
      }
    } catch (_) {
      // Self is enough to keep the request flow usable if children fail to load.
    }

    return patients;
  }
}

class HealthServiceItem {
  final String id;
  final String title;
  final String type;
  final String status;
  final String tagline;
  final String shortDescription;
  final String description;
  final String priceLabel;
  final num? price;
  final String currency;
  final int? durationMinutes;
  final int? durationDays;
  final int? turnaroundDays;
  final int? sessionCount;
  final int? totalDurationWeeks;
  final String sessionFrequency;
  final List<String> highlights;
  final List<String> tags;
  final List<String> deliveryModes;
  final String preparationInstructions;
  final Map<String, dynamic> metadata;
  final String imageUrl;
  final List<ServiceMediaItem> media;
  final String pricingType;
  final String scheduleType;
  final bool requiresFasting;
  final bool showPreferenceDate;

  const HealthServiceItem({
    required this.id,
    required this.title,
    required this.type,
    required this.status,
    required this.tagline,
    required this.shortDescription,
    required this.description,
    required this.priceLabel,
    required this.price,
    required this.currency,
    required this.durationMinutes,
    required this.durationDays,
    required this.turnaroundDays,
    required this.sessionCount,
    required this.totalDurationWeeks,
    required this.sessionFrequency,
    required this.highlights,
    required this.tags,
    required this.deliveryModes,
    required this.preparationInstructions,
    required this.metadata,
    required this.imageUrl,
    required this.media,
    required this.pricingType,
    required this.scheduleType,
    required this.requiresFasting,
    required this.showPreferenceDate,
  });

  factory HealthServiceItem.fromJson(Map<String, dynamic> json) {
    final imageUrls = _imageUrls([
      json['images'],
      json['images_json'],
      json['image'],
      json['image_url'],
      json['cover_image'],
      json['cover_image_url'],
    ]);
    final media = _mediaList(
      json['media_json'],
      fallbackImages: imageUrls,
    );
    final firstImage = media
        .where((item) => item.isImage && item.url.isNotEmpty)
        .map((item) => item.url)
        .cast<String?>()
        .firstWhere((url) => url != null, orElse: () => null);

    return HealthServiceItem(
      id: _string(json['id']),
      title: _string(json['title']),
      type: _string(json['type']),
      status: _string(json['status']),
      tagline: _string(json['tagline']),
      shortDescription: _string(json['short_description']),
      description: _string(json['description']),
      priceLabel: _string(json['price_label']),
      price: json['price'] is num
          ? json['price'] as num
          : num.tryParse(_string(json['price'])),
      currency: _string(json['currency']).isEmpty
          ? 'INR'
          : _string(json['currency']),
      durationMinutes: _int(json['duration_minutes']),
      durationDays: _int(json['duration_days']),
      turnaroundDays: _int(json['turnaround_days']),
      sessionCount: _int(json['session_count']),
      totalDurationWeeks: _int(json['total_duration_weeks']),
      sessionFrequency: _string(json['session_frequency']),
      highlights: _stringList(
        json['highlights_json'],
        fallback: json['highlights'],
      ),
      tags: _stringList(json['tags_json'], fallback: json['tags']),
      deliveryModes: _stringList(
        json['delivery_modes_json'],
        fallback: json['delivery_modes'],
      ),
      preparationInstructions: _string(json['preparation_instructions']),
      metadata: json['metadata_json'] is Map
          ? Map<String, dynamic>.from(json['metadata_json'] as Map)
          : <String, dynamic>{},
      imageUrl: firstImage ?? '',
      media: media,
      pricingType: _string(json['pricing_type']),
      scheduleType: _string(json['schedule_type']),
      requiresFasting: json['requires_fasting'] == true,
      showPreferenceDate: json['show_preference_date'] != false,
    );
  }

  bool get featured {
    final flags = metadata['ui_flags'];
    if (flags is! Map) return false;
    return flags['featured'] == true || flags['recommended'] == true;
  }

  String get displayDescription =>
      shortDescription.isNotEmpty ? shortDescription : description;

  String get displayPrice {
    if (priceLabel.isNotEmpty) return priceLabel;
    if (price == null) return 'Price on request';
    return '$currency ${price!.toStringAsFixed(price! % 1 == 0 ? 0 : 2)}';
  }

  String get displayDuration {
    if (durationMinutes != null && durationMinutes! > 0) {
      return '$durationMinutes min';
    }
    if (durationDays != null && durationDays! > 0) {
      return '$durationDays day${durationDays == 1 ? '' : 's'}';
    }
    if (turnaroundDays != null && turnaroundDays! > 0) {
      return '$turnaroundDays day report';
    }
    return 'Care manager scheduled';
  }
}

class HealthServiceDetail {
  final HealthServiceItem service;
  final List<HealthProviderItem> providers;

  const HealthServiceDetail({required this.service, required this.providers});

  factory HealthServiceDetail.fromJson(Map<String, dynamic> json) {
    final serviceJson = json['service'] is Map ? json['service'] : json;
    final providers = json['providers'] is List
        ? json['providers'] as List
        : const [];
    return HealthServiceDetail(
      service: HealthServiceItem.fromJson(
        Map<String, dynamic>.from(serviceJson as Map),
      ),
      providers: providers
          .whereType<Map>()
          .map(
            (item) =>
                HealthProviderItem.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList(),
    );
  }
}

class ServiceMediaItem {
  final String type;
  final String source;
  final String url;
  final String name;

  const ServiceMediaItem({
    required this.type,
    required this.source,
    required this.url,
    required this.name,
  });

  factory ServiceMediaItem.fromJson(Map<String, dynamic> json) {
    final url = _absoluteUrl(_string(json['url']).trim());
    final rawType = _string(json['type']).trim().toLowerCase();
    final inferredType = _inferMediaType(url);
    final type = rawType == 'video' || rawType == 'image'
        ? rawType
        : inferredType;

    return ServiceMediaItem(
      type: type,
      source: _string(json['source']).trim(),
      url: url,
      name: _string(json['name']).trim(),
    );
  }

  bool get isVideo => type == 'video';
  bool get isImage => type == 'image';

  String get displayName {
    if (name.isNotEmpty) return name;
    if (isVideo) return 'Service video';
    return 'Service image';
  }
}

class HealthProviderItem {
  final String id;
  final String name;
  final String providerType;
  final String city;
  final String status;
  final String contactPhone;
  final String tagline;

  const HealthProviderItem({
    required this.id,
    required this.name,
    required this.providerType,
    required this.city,
    required this.status,
    required this.contactPhone,
    required this.tagline,
  });

  factory HealthProviderItem.fromJson(Map<String, dynamic> json) {
    return HealthProviderItem(
      id: _string(json['id']),
      name: _string(json['name']),
      providerType: _string(json['provider_type']),
      city: _string(json['city']),
      status: _string(json['status']),
      contactPhone: _string(json['contact_phone']),
      tagline: _string(json['tagline']),
    );
  }
}

class ServicePatientOption {
  final String id;
  final String name;
  final String relation;
  final String email;
  final String mobile;
  final String profilePhoto;

  const ServicePatientOption({
    required this.id,
    required this.name,
    required this.relation,
    required this.email,
    required this.mobile,
    required this.profilePhoto,
  });

  factory ServicePatientOption.fromJson(
    Map<String, dynamic> json, {
    required String relation,
  }) {
    final firstName = _string(json['f_name']);
    final lastName = _string(json['l_name']);
    final fullName = _string(json['name']).isNotEmpty
        ? _string(json['name'])
        : _string(json['full_name']);
    final name = fullName.isNotEmpty ? fullName : '$firstName $lastName'.trim();
    return ServicePatientOption(
      id: _string(json['id']).isNotEmpty
          ? _string(json['id'])
          : _string(json['user_id']),
      name: name.isNotEmpty ? name : 'Family member',
      relation: relation,
      email: _string(json['email']),
      mobile: _string(json['mobile']),
      profilePhoto: _absoluteUrl(_string(json['profile_photo'])),
    );
  }
}

class ServiceRequestItem {
  final String id;
  final String serviceId;
  final String serviceTitle;
  final String serviceType;
  final String status;
  final String patientId;
  final String patientName;
  final String preferredStartDate;
  final String preferredTime;
  final String preferredDeliveryMode;
  final String scheduledAt;
  final String deliveryMode;
  final String serviceProviderId;
  final String serviceProviderName;
  final String serviceProviderPhone;
  final String address;
  final String onlineLink;
  final String resultExpectedAt;
  final String cancellationReason;
  final String patientNotes;
  final String createdAt;
  final String updatedAt;

  const ServiceRequestItem({
    required this.id,
    required this.serviceId,
    required this.serviceTitle,
    required this.serviceType,
    required this.status,
    required this.patientId,
    required this.patientName,
    required this.preferredStartDate,
    required this.preferredTime,
    required this.preferredDeliveryMode,
    required this.scheduledAt,
    required this.deliveryMode,
    required this.serviceProviderId,
    required this.serviceProviderName,
    required this.serviceProviderPhone,
    required this.address,
    required this.onlineLink,
    required this.resultExpectedAt,
    required this.cancellationReason,
    required this.patientNotes,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ServiceRequestItem.fromJson(Map<String, dynamic> json) {
    final service = json['service'] is Map
        ? Map<String, dynamic>.from(json['service'] as Map)
        : const <String, dynamic>{};
    final provider = json['service_provider'] is Map
        ? Map<String, dynamic>.from(json['service_provider'] as Map)
        : const <String, dynamic>{};
    final patient = json['patient'] is Map
        ? Map<String, dynamic>.from(json['patient'] as Map)
        : const <String, dynamic>{};
    final requestedFor = json['requested_for_user'] is Map
        ? Map<String, dynamic>.from(json['requested_for_user'] as Map)
        : const <String, dynamic>{};
    final patientName = _firstNonEmpty([
      json['patient_name'],
      json['requested_for_name'],
      requestedFor['name'],
      patient['name'],
      '${_string(patient['f_name'])} ${_string(patient['l_name'])}'.trim(),
    ]);

    return ServiceRequestItem(
      id: _string(json['id']),
      serviceId: _string(json['service_id']),
      serviceTitle: _firstNonEmpty([
        json['service_title'],
        json['title'],
        service['title'],
      ]),
      serviceType: _firstNonEmpty([json['service_type'], service['type']]),
      status: _string(json['status']).isEmpty
          ? 'pending'
          : _string(json['status']),
      patientId: _firstNonEmpty([
        json['patient_id'],
        json['requested_for_user_id'],
        requestedFor['id'],
        patient['id'],
      ]),
      patientName: patientName,
      preferredStartDate: _string(json['preferred_start_date']),
      preferredTime: _string(json['preferred_time']),
      preferredDeliveryMode: _string(json['preferred_delivery_mode']),
      scheduledAt: _string(json['scheduled_at']),
      deliveryMode: _string(json['delivery_mode']),
      serviceProviderId: _firstNonEmpty([
        json['service_provider_id'],
        provider['id'],
      ]),
      serviceProviderName: _firstNonEmpty([
        json['service_provider_name'],
        provider['name'],
      ]),
      serviceProviderPhone: _firstNonEmpty([
        json['service_provider_phone'],
        provider['contact_phone'],
      ]),
      address: _firstNonEmpty([json['address'], provider['address']]),
      onlineLink: _string(json['online_link']),
      resultExpectedAt: _string(json['result_expected_at']),
      cancellationReason: _string(json['cancellation_reason']),
      patientNotes: _string(json['patient_notes']),
      createdAt: _string(json['created_at']),
      updatedAt: _string(json['updated_at']),
    );
  }

  factory ServiceRequestItem.empty() => const ServiceRequestItem(
    id: '',
    serviceId: '',
    serviceTitle: '',
    serviceType: '',
    status: 'pending',
    patientId: '',
    patientName: '',
    preferredStartDate: '',
    preferredTime: '',
    preferredDeliveryMode: '',
    scheduledAt: '',
    deliveryMode: '',
    serviceProviderId: '',
    serviceProviderName: '',
    serviceProviderPhone: '',
    address: '',
    onlineLink: '',
    resultExpectedAt: '',
    cancellationReason: '',
    patientNotes: '',
    createdAt: '',
    updatedAt: '',
  );

  String get displayDeliveryMode {
    final mode = deliveryMode.isNotEmpty ? deliveryMode : preferredDeliveryMode;
    return mode.replaceAll('_', ' ');
  }

  String get displaySchedule {
    if (scheduledAt.isNotEmpty) return scheduledAt;
    final parts = [
      if (preferredStartDate.isNotEmpty) preferredStartDate,
      if (preferredTime.isNotEmpty) preferredTime,
    ];
    return parts.join(' · ');
  }
}

class ServiceRequestDetail {
  final ServiceRequestItem request;
  final HealthServiceItem? service;
  final HealthProviderItem? provider;

  const ServiceRequestDetail({
    required this.request,
    required this.service,
    required this.provider,
  });

  factory ServiceRequestDetail.fromJson(Map<String, dynamic> json) {
    final requestJson = json['request'] is Map ? json['request'] : json;
    return ServiceRequestDetail(
      request: ServiceRequestItem.fromJson(
        Map<String, dynamic>.from(requestJson as Map),
      ),
      service: json['service'] is Map
          ? HealthServiceItem.fromJson(
              Map<String, dynamic>.from(json['service'] as Map),
            )
          : null,
      provider: json['service_provider'] is Map
          ? HealthProviderItem.fromJson(
              Map<String, dynamic>.from(json['service_provider'] as Map),
            )
          : null,
    );
  }
}

String _string(Object? value) => value?.toString() ?? '';

String _firstNonEmpty(List<Object?> values) {
  for (final value in values) {
    final text = _string(value).trim();
    if (text.isNotEmpty) return text;
  }
  return '';
}

int? _int(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(_string(value));
}

List<String> _stringList(Object? value, {Object? fallback}) {
  final resolved = value ?? fallback;
  if (resolved is String && resolved.trim().isNotEmpty) {
    try {
      final parsed = jsonDecode(resolved);
      if (parsed is List) {
        return parsed
            .map((item) => item.toString())
            .where((item) => item.isNotEmpty)
            .toList();
      }
    } catch (_) {
      return resolved
          .split(',')
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toList();
    }
  }
  if (resolved is List) {
    return resolved
        .map((item) => item.toString())
        .where((item) => item.isNotEmpty)
        .toList();
  }
  return const [];
}

List<ServiceMediaItem> _mediaList(
  Object? value, {
  required List<String> fallbackImages,
}) {
  Object? resolved = value;
  if (resolved is String && resolved.trim().isNotEmpty) {
    try {
      resolved = jsonDecode(resolved);
    } catch (_) {
      resolved = null;
    }
  }

  final items = <ServiceMediaItem>[];
  if (resolved is List) {
    for (final item in resolved) {
      if (item is Map) {
        final media = ServiceMediaItem.fromJson(
          Map<String, dynamic>.from(item),
        );
        if (media.url.isNotEmpty) items.add(media);
      } else if (item is String && item.trim().isNotEmpty) {
        final url = _absoluteUrl(item.trim());
        items.add(
          ServiceMediaItem(
            type: _inferMediaType(url),
            source: 'url',
            url: url,
            name: '',
          ),
        );
      }
    }
  }

  for (final imageUrl in fallbackImages) {
    if (imageUrl.isEmpty || items.any((item) => item.url == imageUrl)) {
      continue;
    }
    items.add(
      ServiceMediaItem(
        type: 'image',
        source: 'service_image',
        url: imageUrl,
        name: 'Service image',
      ),
    );
  }

  return items;
}

List<String> _imageUrls(List<Object?> values) {
  final urls = <String>[];

  void addUrl(Object? value) {
    if (value is Map) {
      addUrl(value['url'] ?? value['image_url'] ?? value['src'] ?? value['path']);
      return;
    }
    final url = _absoluteUrl(_string(value).trim());
    if (url.isEmpty || _inferMediaType(url) != 'image' || urls.contains(url)) {
      return;
    }
    urls.add(url);
  }

  void addValue(Object? value) {
    Object? resolved = value;
    if (resolved is String && resolved.trim().isNotEmpty) {
      final text = resolved.trim();
      try {
        resolved = jsonDecode(text);
      } catch (_) {
        if (text.contains(',')) {
          resolved = text.split(',');
        }
      }
    }

    if (resolved is List) {
      for (final item in resolved) {
        addValue(item);
      }
    } else {
      addUrl(resolved);
    }
  }

  for (final value in values) {
    addValue(value);
  }
  return urls;
}

String _inferMediaType(String url) {
  final lower = url.toLowerCase();
  final videoExtensions = ['.mp4', '.webm', '.mov', '.m4v', '.ogg'];
  if (videoExtensions.any(lower.contains) ||
      lower.contains('youtube.com') ||
      lower.contains('youtu.be') ||
      lower.contains('vimeo.com')) {
    return 'video';
  }
  return 'image';
}

String _absoluteUrl(String url) {
  if (url.isEmpty || url.startsWith('http')) return url;
  return '${AppConfig.baseUrl}$url';
}
