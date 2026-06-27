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
    final res = await ApiClient.instance.get('/api/v1/services$suffix');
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
    final res = await ApiClient.instance.get('/api/v1/services/$serviceId');
    final data = res['data'];
    if (data is! Map) {
      throw const ApiException(0, 'Invalid service response');
    }
    return HealthServiceDetail.fromJson(Map<String, dynamic>.from(data));
  }

  Future<ServiceRequestItem> createMyRequest({
    required String serviceId,
    String? preferredStartDate,
    String? preferredTime,
    String? preferredDeliveryMode,
    String? patientNotes,
    String? address,
  }) async {
    final token = await AuthService.instance.ensureAccessToken();
    final res = await ApiClient.instance.post('/api/v1/me/service-requests', {
      'service_id': serviceId,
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
  final List<String> highlights;
  final List<String> tags;
  final List<String> deliveryModes;
  final String preparationInstructions;
  final Map<String, dynamic> metadata;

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
    required this.highlights,
    required this.tags,
    required this.deliveryModes,
    required this.preparationInstructions,
    required this.metadata,
  });

  factory HealthServiceItem.fromJson(Map<String, dynamic> json) {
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
      highlights: _stringList(json['highlights_json']),
      tags: _stringList(json['tags_json']),
      deliveryModes: _stringList(json['delivery_modes_json']),
      preparationInstructions: _string(json['preparation_instructions']),
      metadata: json['metadata_json'] is Map
          ? Map<String, dynamic>.from(json['metadata_json'] as Map)
          : <String, dynamic>{},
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

class ServiceRequestItem {
  final String id;
  final String serviceId;
  final String serviceTitle;
  final String serviceType;
  final String status;
  final String preferredStartDate;
  final String preferredTime;
  final String preferredDeliveryMode;
  final String patientNotes;
  final String createdAt;

  const ServiceRequestItem({
    required this.id,
    required this.serviceId,
    required this.serviceTitle,
    required this.serviceType,
    required this.status,
    required this.preferredStartDate,
    required this.preferredTime,
    required this.preferredDeliveryMode,
    required this.patientNotes,
    required this.createdAt,
  });

  factory ServiceRequestItem.fromJson(Map<String, dynamic> json) {
    return ServiceRequestItem(
      id: _string(json['id']),
      serviceId: _string(json['service_id']),
      serviceTitle: _string(json['service_title']),
      serviceType: _string(json['service_type']),
      status: _string(json['status']).isEmpty
          ? 'pending'
          : _string(json['status']),
      preferredStartDate: _string(json['preferred_start_date']),
      preferredTime: _string(json['preferred_time']),
      preferredDeliveryMode: _string(json['preferred_delivery_mode']),
      patientNotes: _string(json['patient_notes']),
      createdAt: _string(json['created_at']),
    );
  }

  factory ServiceRequestItem.empty() => const ServiceRequestItem(
    id: '',
    serviceId: '',
    serviceTitle: '',
    serviceType: '',
    status: 'pending',
    preferredStartDate: '',
    preferredTime: '',
    preferredDeliveryMode: '',
    patientNotes: '',
    createdAt: '',
  );
}

class ServiceRequestDetail {
  final ServiceRequestItem request;
  final HealthServiceItem? service;

  const ServiceRequestDetail({required this.request, required this.service});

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
    );
  }
}

String _string(Object? value) => value?.toString() ?? '';

int? _int(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(_string(value));
}

List<String> _stringList(Object? value) {
  if (value is List) {
    return value
        .map((item) => item.toString())
        .where((item) => item.isNotEmpty)
        .toList();
  }
  return const [];
}
