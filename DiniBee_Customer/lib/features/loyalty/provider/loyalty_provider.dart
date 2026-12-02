import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/api_client.dart';
import '../../../../data/repositories/review_repository.dart';
import '../../../../data/repositories/takeaway_repository.dart';
import '../models/loyalty_account_model.dart';
import '../models/loyalty_transaction_model.dart';
import '../models/reward_model.dart';

class ReviewPhotoAttachment {
  final String id;
  final String name;
  final Uint8List? bytes;
  final String? path;
  final String? url;

  const ReviewPhotoAttachment({
    required this.id,
    required this.name,
    this.bytes,
    this.path,
    this.url,
  });

  bool get hasBytes => bytes != null && bytes!.isNotEmpty;
  bool get isRemote => url != null && url!.trim().isNotEmpty;
}

class LoyaltyProvider extends ChangeNotifier {
  static const _legacyPrefsKeys = <String>[
    'bookeat_loyalty_points_balance',
    'bookeat_loyalty_transactions_cache',
    'bookeat_restaurant_review_overrides',
  ];

  LoyaltyAccountModel _account = createAccountForPoints(0);
  double _walletBalance = 0.0;
  String _currency = 'INR';
  final List<LoyaltyTransactionModel> _transactions = <LoyaltyTransactionModel>[];
  final List<RewardModel> _rewards = <RewardModel>[];
  final List<RewardModel> _earnRules = <RewardModel>[];

  bool _loadingBackend = false;
  bool _hasLoadedBackend = false;
  String? _backendError;
  int _lastReviewEarnedPoints = 0;
  bool _lastReviewWasUpdate = false;
  String? _lastReviewError;
  String? _lastRedeemError;
  String? _lastReviewPointNote;

  LoyaltyProvider() {
    clearLegacyCache();
  }

  static Future<void> clearLegacyCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in _legacyPrefsKeys) {
        await prefs.remove(key);
      }
    } catch (_) {}
  }

  void reset() {
    _account = createAccountForPoints(0);
    _walletBalance = 0.0;
    _currency = 'INR';
    _transactions.clear();
    _rewards.clear();
    _earnRules.clear();
    _loadingBackend = false;
    _hasLoadedBackend = false;
    _backendError = null;
    _lastReviewEarnedPoints = 0;
    _lastReviewWasUpdate = false;
    _lastReviewError = null;
    _lastRedeemError = null;
    _lastReviewPointNote = null;
    resetReviewDraft(notify: false);
    notifyListeners();
  }

  static LoyaltyAccountModel createAccountForPoints(
    int points, {
    String userId = '',
    String userName = '',
    double conversionRate = 0.0,
  }) {
    final safePoints = points.clamp(0, 1000000);
    String tier = 'Silver';
    String next = 'Gold';
    int toNext = 500 - safePoints;
    if (safePoints >= 1500) {
      tier = 'Platinum';
      next = 'Elite';
      toNext = 0;
    } else if (safePoints >= 500) {
      tier = 'Gold';
      next = 'Platinum';
      toNext = 1500 - safePoints;
    }
    return LoyaltyAccountModel(
      userId: userId,
      userName: userName,
      memberTier: tier,
      pointsBalance: safePoints,
      pointsToNextTier: toNext.clamp(0, 2000),
      nextTier: next,
      conversionRate: conversionRate,
      expiryMonths: 12,
    );
  }

  int get lastReviewEarnedPoints => _lastReviewEarnedPoints;
  bool get lastReviewWasUpdate => _lastReviewWasUpdate;
  bool get loadingBackend => _loadingBackend;
  bool get hasLoadedBackend => _hasLoadedBackend;
  String? get backendError => _backendError;
  String? get lastReviewError => _lastReviewError;
  String? get lastRedeemError => _lastRedeemError;
  String? get lastReviewPointNote => _lastReviewPointNote;
  double get walletBalance => _walletBalance;
  String get currency => _currency;

  LoyaltyAccountModel get account => _account;
  List<LoyaltyTransactionModel> get transactions => List.unmodifiable(_transactions);
  List<RewardModel> get rewards => List.unmodifiable(_rewards);
  List<RewardModel> get earnRules => List.unmodifiable(_earnRules);

  Future<void> loadBackendRewards() async {
    if (_loadingBackend) return;
    _loadingBackend = true;
    _backendError = null;
    notifyListeners();

    try {
      final dio = ApiClient().dio;
      final requestOptions = Options(
        sendTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 8),
      );

      final errors = <String>[];

      // 1. Rules (fetched first or concurrently so conversionRate is known)
      double redemptionConversionRate = _account.conversionRate;
      final parsedRules = <RewardModel>[];
      try {
        final rulesResponse = await dio.get('/customer/rewards/how-to-earn', options: requestOptions);
        final rulesEnvelope = rulesResponse.data;
        final rawRules = rulesEnvelope is Map && rulesEnvelope.containsKey('data')
            ? rulesEnvelope['data']
            : rulesEnvelope;
        if (rawRules is List) {
          for (final raw in rawRules) {
            if (raw is! Map || raw['active'] != true) continue;
            final type = (raw['ruleType'] ?? '').toString().toUpperCase();
            final pts = raw['points'] is num
                ? (raw['points'] as num).toInt()
                : int.tryParse('${raw['points']}') ?? 0;
            final minSpend = raw['minimumSpend'] is num
                ? (raw['minimumSpend'] as num).toDouble()
                : double.tryParse('${raw['minimumSpend']}') ?? 0.0;
            final conversion = raw['conversionValue'] is num
                ? (raw['conversionValue'] as num).toDouble()
                : double.tryParse('${raw['conversionValue']}') ?? 0.0;

            if (type == 'REDEMPTION' && conversion > 0) {
              redemptionConversionRate = conversion;
            }

            final title = switch (type) {
              'FIRST_BOOKING' => 'First Booking Reward',
              'REVIEW' => 'Submit a Verified Review',
              'REFERRAL' => 'Refer a Friend',
              'BIRTHDAY' => 'Birthday Reward',
              'SPEND' => 'Dine & Order Spend Reward',
              'REDEMPTION' => 'Redeem Points to Wallet',
              _ => 'DiniBee Reward',
            };
            final subtitle = switch (type) {
              'SPEND' => minSpend > 0
                  ? 'Earn $pts pts on completed orders above ₹${minSpend.toStringAsFixed(0)}'
                  : 'Earn points on verified completed spend',
              'REVIEW' => 'Rate a completed dining booking or takeaway order',
              'FIRST_BOOKING' => 'Bonus points on your first completed booking',
              'REDEMPTION' => conversion > 0
                  ? 'Convert points to wallet balance (1 Pt = ₹${conversion.toStringAsFixed(conversion % 1 == 0 ? 0 : 2)})'
                  : 'Convert loyalty points into wallet balance',
              _ => 'Active DiniBee loyalty rule',
            };
            parsedRules.add(RewardModel(
              id: (raw['id'] ?? '').toString(),
              title: title,
              subTitle: subtitle,
              pointsRequired: pts,
              discountType: type.toLowerCase(),
              discountValue: conversion,
              minOrderValue: minSpend,
            ));
          }
          _rewards
            ..clear()
            ..addAll(parsedRules);
          _earnRules
            ..clear()
            ..addAll(parsedRules.where((r) => r.discountType != 'redemption'));
        }
      } on DioException catch (e) {
        errors.add(_extractDioError(e, 'Unable to load reward rules.'));
      } catch (_) {}

      // 2. Live Wallet & Reward Points Balance
      try {
        final balanceResponse = await dio.get('/customer/rewards', options: requestOptions);
        final envelope = balanceResponse.data;
        final dynamic rawData = envelope is Map && envelope.containsKey('data')
            ? envelope['data']
            : envelope;
        if (rawData is Map) {
          final rawPoints = rawData['rewardPoints'] ??
              rawData['pointsBalance'] ??
              rawData['availablePoints'] ??
              rawData['points'];
          final parsed = rawPoints is num
              ? rawPoints.toInt()
              : int.tryParse(rawPoints?.toString() ?? '') ?? 0;

          final rawWallet = rawData['balance'];
          final parsedWallet = rawWallet is num
              ? rawWallet.toDouble()
              : double.tryParse(rawWallet?.toString() ?? '') ?? 0.0;
          final rawCurrency = rawData['currency']?.toString().trim();
          if (rawCurrency != null && rawCurrency.isNotEmpty) {
            _currency = rawCurrency;
          }
          _walletBalance = parsedWallet;
          _account = createAccountForPoints(
            parsed,
            userId: rawData['id']?.toString() ?? '',
            userName: _account.userName,
            conversionRate: redemptionConversionRate,
          );
          _hasLoadedBackend = true;
        }
      } on DioException catch (e) {
        errors.add(_extractDioError(e, 'Unable to load live loyalty balance.'));
      }

      // 3. Live Points History
      try {
        final historyResponse = await dio.get(
          '/customer/rewards/history',
          queryParameters: {'page': 0, 'size': 100},
          options: requestOptions,
        );
        final historyEnvelope = historyResponse.data;
        final dynamic historyData = historyEnvelope is Map && historyEnvelope.containsKey('data')
            ? historyEnvelope['data']
            : historyEnvelope;
        final dynamic historyContent = historyData is Map ? historyData['content'] : historyData;
        if (historyContent is List) {
          final serverList = <LoyaltyTransactionModel>[];
          for (final raw in historyContent) {
            if (raw is! Map) continue;
            final tx = Map<String, dynamic>.from(raw);
            final type = (tx['transactionType'] ?? '').toString().toUpperCase();
            final pointsRaw = tx['points'];
            final signedPoints = pointsRaw is num
                ? pointsRaw.toInt()
                : int.tryParse('$pointsRaw') ?? 0;
            if (signedPoints == 0 && !type.startsWith('REWARD_')) continue;
            final isRedeemed = type == 'REWARD_REDEEMED' || signedPoints < 0;
            final referenceType = (tx['referenceType'] ?? '').toString();
            final reason = (tx['reason'] ?? '').toString().trim();
            final title = switch (referenceType.toUpperCase()) {
              'REVIEW' => 'Review Reward Earned',
              'FIRST_BOOKING' => 'First Booking Reward Earned',
              'SPEND' => 'Spend & Earn Reward',
              'REDEMPTION' => 'Points Redeemed to Wallet',
              'REFUND_REWARD' => 'Reward Reversal',
              'ADMIN_ADJUSTMENT' => reason.isNotEmpty ? reason : 'Wallet Points Adjustment',
              _ => reason.isNotEmpty
                  ? reason
                  : (isRedeemed ? 'Points Redeemed' : 'DiniBee Points Earned'),
            };
            final createdAt = DateTime.tryParse((tx['createdAt'] ?? '').toString()) ?? DateTime.now();
            serverList.add(
              LoyaltyTransactionModel(
                id: (tx['id'] ?? '').toString(),
                pointsAmount: signedPoints.abs(),
                title: title,
                restaurantName: reason.isNotEmpty ? reason : referenceType,
                timestamp: createdAt,
                type: isRedeemed ? TransactionType.redeemed : TransactionType.earned,
                referenceId: tx['referenceId']?.toString(),
              ),
            );
          }
          _transactions
            ..clear()
            ..addAll(serverList);
        }
      } on DioException catch (e) {
        errors.add(_extractDioError(e, 'Unable to load points history.'));
      }

      if (errors.isNotEmpty) {
        _backendError = errors.first;
      }
    } catch (e) {
      _backendError = 'Unable to connect to loyalty service.';
    } finally {
      _loadingBackend = false;
      notifyListeners();
    }
  }

  Future<int?> _fetchCurrentPointsBalance() async {
    try {
      final res = await ApiClient().dio.get(
        '/customer/rewards',
        options: Options(
          sendTimeout: const Duration(seconds: 6),
          receiveTimeout: const Duration(seconds: 6),
        ),
      );
      final envelope = res.data;
      final dynamic rawData = envelope is Map && envelope.containsKey('data')
          ? envelope['data']
          : envelope;
      if (rawData is Map) {
        final rawPoints = rawData['rewardPoints'] ??
            rawData['pointsBalance'] ??
            rawData['availablePoints'] ??
            rawData['points'];
        return rawPoints is num
            ? rawPoints.toInt()
            : int.tryParse(rawPoints?.toString() ?? '');
      }
    } catch (_) {}
    return null;
  }

  // Review Draft State
  double _overallRating = 0.0;
  double _foodRating = 0.0;
  double _serviceRating = 0.0;
  double _ambienceRating = 0.0;
  double _valueForMoneyRating = 0.0;
  bool? _wouldRecommend;
  String _reviewText = '';
  final List<ReviewPhotoAttachment> _reviewPhotos = <ReviewPhotoAttachment>[];

  double get overallRating => _overallRating;
  double get foodRating => _foodRating;
  double get serviceRating => _serviceRating;
  double get ambienceRating => _ambienceRating;
  double get valueForMoneyRating => _valueForMoneyRating;
  bool? get wouldRecommend => _wouldRecommend;
  String get reviewText => _reviewText;
  List<ReviewPhotoAttachment> get reviewPhotos => List.unmodifiable(_reviewPhotos);

  void resetReviewDraft({bool notify = true}) {
    _overallRating = 0.0;
    _foodRating = 0.0;
    _serviceRating = 0.0;
    _ambienceRating = 0.0;
    _valueForMoneyRating = 0.0;
    _wouldRecommend = null;
    _reviewText = '';
    _reviewPhotos.clear();
    if (notify) notifyListeners();
  }

  void loadExistingReview(CustomerReview review) {
    _overallRating = review.rating.toDouble();
    _foodRating = (review.foodRating ?? 0).toDouble();
    _serviceRating = (review.serviceRating ?? 0).toDouble();
    _ambienceRating = (review.ambienceRating ?? 0).toDouble();
    _valueForMoneyRating = 0.0;
    _wouldRecommend = null;
    _reviewText = review.comment;
    _reviewPhotos.clear();
    notifyListeners();
  }

  void setOverallRating(double val) {
    _overallRating = val;
    notifyListeners();
  }

  void setFoodRating(double val) {
    _foodRating = val;
    notifyListeners();
  }

  void setServiceRating(double val) {
    _serviceRating = val;
    notifyListeners();
  }

  void setAmbienceRating(double val) {
    _ambienceRating = val;
    notifyListeners();
  }

  void setValueForMoneyRating(double val) {
    _valueForMoneyRating = val;
    notifyListeners();
  }

  void setWouldRecommend(bool? val) {
    _wouldRecommend = val;
    notifyListeners();
  }

  void setReviewText(String text) {
    _reviewText = text;
  }

  void addPhotoAttachment(ReviewPhotoAttachment photo) {
    if (_reviewPhotos.length < 3) {
      _reviewPhotos.add(photo);
      notifyListeners();
    }
  }

  void addPhotoBytes(String name, Uint8List bytes, {String? path}) {
    if (_reviewPhotos.length < 3) {
      _reviewPhotos.add(
        ReviewPhotoAttachment(
          id: 'photo-${DateTime.now().microsecondsSinceEpoch}-${_reviewPhotos.length}',
          name: name,
          bytes: bytes,
          path: path,
        ),
      );
      notifyListeners();
    }
  }

  void addPhoto(String photoPath) {
    if (_reviewPhotos.length < 3) {
      final name = photoPath.split(RegExp(r'[\\/]')).last;
      _reviewPhotos.add(
        ReviewPhotoAttachment(
          id: 'photo-${DateTime.now().microsecondsSinceEpoch}-${_reviewPhotos.length}',
          name: name,
          url: photoPath.startsWith('http') ? photoPath : null,
          path: !photoPath.startsWith('http') ? photoPath : null,
        ),
      );
      notifyListeners();
    }
  }

  void removePhoto(int index) {
    if (index >= 0 && index < _reviewPhotos.length) {
      _reviewPhotos.removeAt(index);
      notifyListeners();
    }
  }

  void clearPhotos() {
    _reviewPhotos.clear();
    notifyListeners();
  }

  /// Submits or updates the customer's review on the backend and refreshes live points/history.
  Future<bool> submitReview({
    required String bookingId,
    String foodOrderId = '',
    bool isTakeaway = false,
    required String restaurantName,
    String? restaurantId,
    bool isEditingExisting = false,
    String? existingReviewId,
    int existingReviewVersion = 0,
  }) async {
    _lastReviewError = null;
    if (_overallRating <= 0) {
      _lastReviewError = 'Please select an overall star rating.';
      notifyListeners();
      return false;
    }

    var resolvedBookingId = isTakeaway ? '' : bookingId.trim();
    var resolvedFoodOrderId = foodOrderId.trim();

    if (isTakeaway && resolvedFoodOrderId.isEmpty && bookingId.trim().isNotEmpty) {
      try {
        final summary = await TakeawayRepository().getTakeaway(bookingId.trim());
        resolvedFoodOrderId = summary.foodOrderId.trim();
      } catch (_) {}
    }

    if (resolvedBookingId.isEmpty && resolvedFoodOrderId.isEmpty) {
      _lastReviewError =
          'Review requires a valid completed booking or takeaway order.';
      notifyListeners();
      return false;
    }

    final beforePoints =
        await _fetchCurrentPointsBalance() ?? _account.pointsBalance;

    try {
      final saved = await ReviewRepository().submitReview(
        reservationId: resolvedBookingId.isNotEmpty ? resolvedBookingId : null,
        foodOrderId: resolvedFoodOrderId.isNotEmpty ? resolvedFoodOrderId : null,
        existingReviewId: existingReviewId,
        existingReviewVersion: existingReviewVersion,
        rating: _overallRating.round().clamp(1, 5),
        foodRating: _foodRating > 0 ? _foodRating.round().clamp(1, 5) : null,
        serviceRating: _serviceRating > 0 ? _serviceRating.round().clamp(1, 5) : null,
        ambienceRating:
            _ambienceRating > 0 ? _ambienceRating.round().clamp(1, 5) : null,
        comment: _reviewText.trim(),
      );

      // Check backend points delta; attempt fallback claim only if server has an active REVIEW rule.
      _lastReviewPointNote = null;
      var afterPoints = await _fetchCurrentPointsBalance() ?? beforePoints;
      if (afterPoints == beforePoints && saved.id.isNotEmpty) {
        if (!_hasLoadedBackend) {
          await loadBackendRewards();
        }
        final hasActiveReviewRule = _earnRules.any(
          (r) => r.discountType == 'review' && r.pointsRequired > 0,
        );
        if (hasActiveReviewRule) {
          try {
            await ApiClient().dio.post(
              '/customer/rewards/claim',
              data: {'ruleType': 'REVIEW', 'referenceId': saved.id},
              options: Options(headers: {'Idempotency-Key': 'review-reward-${saved.id}'}),
            );
          } catch (_) {
            // Safe to ignore when points for this review were already credited earlier.
          }
        } else {
          _lastReviewPointNote =
              'No active REVIEW reward rule is configured on the server yet.';
        }
      }

      await loadBackendRewards();
      afterPoints = _account.pointsBalance;
      _lastReviewEarnedPoints =
          (afterPoints - beforePoints).clamp(0, 1000000);
      _lastReviewWasUpdate = isEditingExisting;
      if (_lastReviewEarnedPoints == 0 && _lastReviewPointNote == null) {
        _lastReviewPointNote = isEditingExisting
            ? 'Your updated rating is now live.'
            : 'Review points were already credited for this visit.';
      }
      resetReviewDraft(notify: false);
      notifyListeners();
      return true;
    } on StateError catch (e) {
      _lastReviewError = e.message;
      notifyListeners();
      return false;
    } catch (_) {
      _lastReviewError = 'Unable to submit review right now. Please try again.';
      notifyListeners();
      return false;
    }
  }

  /// Converts live backend loyalty points into wallet balance when a REDEMPTION rule is active.
  Future<String?> redeemReward(RewardModel reward) async {
    _lastRedeemError = null;
    if (reward.discountType != 'redemption') {
      _lastRedeemError = 'This rule grants points automatically when completed.';
      notifyListeners();
      return null;
    }

    final pts = reward.pointsRequired > 0
        ? reward.pointsRequired
        : _account.pointsBalance;
    if (pts <= 0 || _account.pointsBalance < pts) {
      _lastRedeemError = 'Insufficient loyalty points to redeem.';
      notifyListeners();
      return null;
    }

    try {
      final dio = ApiClient().dio;
      final key = 'redeem-${DateTime.now().microsecondsSinceEpoch}';
      await dio.post(
        '/customer/rewards/redeem',
        data: {'points': pts},
        options: Options(headers: {'Idempotency-Key': key}),
      );
      await loadBackendRewards();
      return 'WALLET-CREDITED';
    } on DioException catch (e) {
      _lastRedeemError = _extractDioError(e, 'Unable to redeem points right now.');
      notifyListeners();
      return null;
    } catch (_) {
      _lastRedeemError = 'Unable to redeem points right now.';
      notifyListeners();
      return null;
    }
  }

  List<LoyaltyTransactionModel> getFilteredTransactions(String filter) {
    if (filter == 'Earned') {
      return _transactions.where((t) => t.isEarned).toList();
    } else if (filter == 'Redeemed') {
      return _transactions.where((t) => t.isRedeemed).toList();
    }
    return _transactions;
  }

  String _extractDioError(DioException e, String fallback) {
    final data = e.response?.data;
    if (data is Map) {
      final msg = data['message']?.toString().trim();
      if (msg != null && msg.isNotEmpty) return msg;
    }
    return fallback;
  }

  static LoyaltyProvider of(BuildContext context, {bool listen = true}) {
    final scope = listen
        ? context.dependOnInheritedWidgetOfExactType<LoyaltyScope>()
        : context.findAncestorWidgetOfExactType<LoyaltyScope>();
    return scope?.notifier ?? LoyaltyProvider();
  }
}

class LoyaltyScope extends InheritedNotifier<LoyaltyProvider> {
  const LoyaltyScope({
    required LoyaltyProvider super.notifier,
    required super.child,
    super.key,
  });
}
