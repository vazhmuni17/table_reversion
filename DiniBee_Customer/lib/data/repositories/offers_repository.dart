import '../../core/api_client.dart';

class CustomerOffer {
  const CustomerOffer({required this.id, required this.code, required this.title, required this.discountPercent, required this.minimumAmount, required this.maximumDiscount, required this.maximumUses, required this.uses, required this.effectiveFrom, required this.effectiveUntil, required this.serviceType});
  final String id, code, title;
  final double discountPercent, minimumAmount, maximumDiscount;
  final int maximumUses, uses;
  final DateTime? effectiveFrom, effectiveUntil;
  final String? serviceType;

  factory CustomerOffer.fromJson(Map<String,dynamic> j) => CustomerOffer(
    id: '${j['id'] ?? ''}', code: '${j['code'] ?? ''}', title: '${j['title'] ?? ''}',
    discountPercent: (j['discountPercent'] as num?)?.toDouble() ?? 0,
    minimumAmount: (j['minimumAmount'] as num?)?.toDouble() ?? 0,
    maximumDiscount: (j['maximumDiscount'] as num?)?.toDouble() ?? 0,
    maximumUses: (j['maximumUses'] as num?)?.toInt() ?? 0,
    uses: (j['uses'] as num?)?.toInt() ?? 0,
    effectiveFrom: DateTime.tryParse('${j['effectiveFrom'] ?? ''}'),
    effectiveUntil: DateTime.tryParse('${j['effectiveUntil'] ?? ''}'),
    serviceType: j['serviceType']?.toString(),
  );
}

class OffersRepository {
  Future<List<CustomerOffer>> getActiveOffers() async {
    final r = await ApiClient().dio.get('/customer/offers');
    final raw = r.data?['data'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e)=>CustomerOffer.fromJson(Map<String,dynamic>.from(e))).toList();
  }
}
