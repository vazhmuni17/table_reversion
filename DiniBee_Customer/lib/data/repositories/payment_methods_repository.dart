import '../../core/api_client.dart';

class PaymentMethodOption {
  const PaymentMethodOption({
    required this.code,
    required this.title,
    required this.description,
    required this.gateway,
    required this.enabled,
  });

  final String code;
  final String title;
  final String description;
  final String gateway;
  final bool enabled;

  factory PaymentMethodOption.fromJson(Map<String, dynamic> json) {
    return PaymentMethodOption(
      code: (json['code'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      gateway: (json['gateway'] ?? '').toString(),
      enabled: json['enabled'] == true,
    );
  }
}

class PaymentMethodsRepository {
  final _dio = ApiClient().dio;

  Future<List<PaymentMethodOption>> getOptions() async {
    final response = await _dio.get('/customer/payment-methods/options');
    final data = response.data is Map ? response.data['data'] : null;
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((e) => PaymentMethodOption.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
}
