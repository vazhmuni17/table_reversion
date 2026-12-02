class RewardModel {
  final String id;
  final String title;
  final String subTitle;
  final int pointsRequired;
  final String discountType;
  final double discountValue;
  final double minOrderValue;
  final bool isRedeemed;
  final String? couponCode;
  final int validityDays;
  final DateTime? validUntil;

  const RewardModel({
    required this.id,
    required this.title,
    required this.subTitle,
    required this.pointsRequired,
    required this.discountType,
    required this.discountValue,
    required this.minOrderValue,
    this.isRedeemed = false,
    this.couponCode,
    this.validityDays = 2,
    this.validUntil,
  });

  RewardModel copyWith({
    String? id,
    String? title,
    String? subTitle,
    int? pointsRequired,
    String? discountType,
    double? discountValue,
    double? minOrderValue,
    bool? isRedeemed,
    String? couponCode,
    int? validityDays,
    DateTime? validUntil,
  }) {
    return RewardModel(
      id: id ?? this.id,
      title: title ?? this.title,
      subTitle: subTitle ?? this.subTitle,
      pointsRequired: pointsRequired ?? this.pointsRequired,
      discountType: discountType ?? this.discountType,
      discountValue: discountValue ?? this.discountValue,
      minOrderValue: minOrderValue ?? this.minOrderValue,
      isRedeemed: isRedeemed ?? this.isRedeemed,
      couponCode: couponCode ?? this.couponCode,
      validityDays: validityDays ?? this.validityDays,
      validUntil: validUntil ?? this.validUntil,
    );
  }

  factory RewardModel.fromJson(Map<String, dynamic> json) {
    return RewardModel(
      id: json['id'] as String,
      title: json['title'] as String,
      subTitle: json['subTitle'] as String,
      pointsRequired: json['pointsRequired'] as int,
      discountType: json['discountType'] as String? ?? 'flat',
      discountValue: (json['discountValue'] as num).toDouble(),
      minOrderValue: (json['minOrderValue'] as num).toDouble(),
      isRedeemed: json['isRedeemed'] as bool? ?? false,
      couponCode: json['couponCode'] as String?,
      validityDays: json['validityDays'] as int? ?? 2,
      validUntil: json['validUntil'] != null
          ? DateTime.parse(json['validUntil'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'subTitle': subTitle,
      'pointsRequired': pointsRequired,
      'discountType': discountType,
      'discountValue': discountValue,
      'minOrderValue': minOrderValue,
      'isRedeemed': isRedeemed,
      'couponCode': couponCode,
      'validityDays': validityDays,
      'validUntil': validUntil?.toIso8601String(),
    };
  }
}
