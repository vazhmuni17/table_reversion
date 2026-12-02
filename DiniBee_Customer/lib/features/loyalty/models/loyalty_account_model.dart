class LoyaltyAccountModel {
  final String userId;
  final String userName;
  final String memberTier;
  final int pointsBalance;
  final int pointsToNextTier;
  final String nextTier;
  final double conversionRate;
  final int expiryMonths;

  const LoyaltyAccountModel({
    required this.userId,
    required this.userName,
    required this.memberTier,
    required this.pointsBalance,
    required this.pointsToNextTier,
    required this.nextTier,
    this.conversionRate = 1.0,
    this.expiryMonths = 12,
  });

  factory LoyaltyAccountModel.fromJson(Map<String, dynamic> json) {
    return LoyaltyAccountModel(
      userId: json['userId'] as String? ?? '',
      userName: json['userName'] as String? ?? '',
      memberTier: json['memberTier'] as String? ?? '',
      pointsBalance: json['pointsBalance'] as int? ?? 0,
      pointsToNextTier: json['pointsToNextTier'] as int? ?? 0,
      nextTier: json['nextTier'] as String? ?? '',
      conversionRate: (json['conversionRate'] as num?)?.toDouble() ?? 1.0,
      expiryMonths: json['expiryMonths'] as int? ?? 12,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'userId': userId,
      'userName': userName,
      'memberTier': memberTier,
      'pointsBalance': pointsBalance,
      'pointsToNextTier': pointsToNextTier,
      'nextTier': nextTier,
      'conversionRate': conversionRate,
      'expiryMonths': expiryMonths,
    };
  }

  LoyaltyAccountModel copyWith({
    String? userId,
    String? userName,
    String? memberTier,
    int? pointsBalance,
    int? pointsToNextTier,
    String? nextTier,
    double? conversionRate,
    int? expiryMonths,
  }) {
    return LoyaltyAccountModel(
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      memberTier: memberTier ?? this.memberTier,
      pointsBalance: pointsBalance ?? this.pointsBalance,
      pointsToNextTier: pointsToNextTier ?? this.pointsToNextTier,
      nextTier: nextTier ?? this.nextTier,
      conversionRate: conversionRate ?? this.conversionRate,
      expiryMonths: expiryMonths ?? this.expiryMonths,
    );
  }
}
