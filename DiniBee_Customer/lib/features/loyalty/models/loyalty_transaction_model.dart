enum TransactionType { earned, redeemed }

class LoyaltyTransactionModel {
  final String id;
  final int pointsAmount;
  final String title;
  final String restaurantName;
  final DateTime timestamp;
  final TransactionType type;
  final String? referenceId;
  final String? couponCode;
  final DateTime? validUntil;

  const LoyaltyTransactionModel({
    required this.id,
    required this.pointsAmount,
    required this.title,
    required this.restaurantName,
    required this.timestamp,
    required this.type,
    this.referenceId,
    this.couponCode,
    this.validUntil,
  });

  bool get isEarned => type == TransactionType.earned;
  bool get isRedeemed => type == TransactionType.redeemed;

  String get pointsFormatted => isEarned ? '+$pointsAmount' : '-$pointsAmount';

  bool get isCouponActive {
    if (validUntil == null) return true;
    return DateTime.now().isBefore(validUntil!);
  }

  factory LoyaltyTransactionModel.fromJson(Map<String, dynamic> json) {
    return LoyaltyTransactionModel(
      id: json['id'] as String,
      pointsAmount: json['pointsAmount'] as int,
      title: json['title'] as String,
      restaurantName: json['restaurantName'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      type: (json['type'] as String) == 'redeemed'
          ? TransactionType.redeemed
          : TransactionType.earned,
      referenceId: json['referenceId'] as String?,
      couponCode: json['couponCode'] as String?,
      validUntil: json['validUntil'] != null
          ? DateTime.parse(json['validUntil'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'pointsAmount': pointsAmount,
      'title': title,
      'restaurantName': restaurantName,
      'timestamp': timestamp.toIso8601String(),
      'type': type == TransactionType.redeemed ? 'redeemed' : 'earned',
      'referenceId': referenceId,
      'couponCode': couponCode,
      'validUntil': validUntil?.toIso8601String(),
    };
  }
}
