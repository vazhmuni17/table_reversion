import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/app_routes.dart';
import '../../../../core/app_theme.dart';
import '../../../../core/api_client.dart';
import '../../../../data/models.dart';
import '../../../../data/repositories/discovery_repository.dart';
import '../../../../data/repositories/reservation_repository.dart';
import '../../../../data/repositories/review_repository.dart';
import '../../../../data/repositories/takeaway_repository.dart';
import '../provider/loyalty_provider.dart';
import 'widgets/rating_stars.dart';

class RateReviewScreen extends StatefulWidget {
  const RateReviewScreen({super.key});

  @override
  State<RateReviewScreen> createState() => _RateReviewScreenState();
}

class _RateReviewScreenState extends State<RateReviewScreen> {
  final TextEditingController _reviewController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();
  bool _isPickingPhoto = false;
  bool _isSubmitting = false;
  Future<_ReviewContext?>? _reviewContextFuture;
  String _bookingId = '';
  String _foodOrderId = '';
  bool _isTakeaway = false;
  bool _isEditingExisting = false;
  CustomerReview? _existingReview;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reviewContextFuture != null) return;
    final args = ModalRoute.of(context)?.settings.arguments;
    final values = args is Map ? args : const <String, dynamic>{};
    _bookingId = (values['bookingId'] ?? '').toString().trim();
    _foodOrderId = (values['foodOrderId'] ?? '').toString().trim();
    _isTakeaway = values['isTakeaway'] == true || _foodOrderId.isNotEmpty;
    final provider = LoyaltyProvider.of(context, listen: false);
    provider.resetReviewDraft(notify: false);
    _reviewContextFuture = _loadReviewContext(
      bookingId: _bookingId,
      foodOrderId: _foodOrderId,
      isTakeaway: _isTakeaway,
      fallbackRestaurantId: (values['restaurantId'] ?? '').toString().trim(),
      fallbackRestaurantName: (values['restaurantName'] ?? '').toString().trim(),
    );
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final provider = LoyaltyProvider.of(context);

    return Scaffold(
      backgroundColor: dark ? Colors.black : const Color(0xFFFCFCFD),
      appBar: AppBar(
        title: Text(_isEditingExisting ? 'Update Review' : 'Rate & Review'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (_isEditingExisting) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.gold.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.gold.withValues(alpha: 0.45)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.edit_note_rounded, color: AppColors.goldDeep, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Loaded your existing review. Saving changes updates your live rating on this restaurant.',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.goldDeep),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              // 1. Restaurant Summary Header Card
              _buildRestaurantSummaryCard(dark),
              const SizedBox(height: 20),

              // 2. Overall Rating
              _buildSectionTitle('Overall Rating', dark),
              const SizedBox(height: 10),
              Center(
                child: RatingStarsWidget(
                  rating: provider.overallRating,
                  starSize: 38,
                  onRatingChanged: (val) {
                    provider.setOverallRating(val);
                  },
                ),
              ),
              const SizedBox(height: 20),

              // 3. Rate Specific Areas Card
              _buildSectionTitle('Rate Specific Areas', dark),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF1E2127) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: dark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFF0F0F5),
                  ),
                ),
                child: Column(
                  children: <Widget>[
                    CategoryRatingRow(
                      categoryName: 'Food Quality',
                      icon: Icons.flatware_rounded,
                      rating: provider.foodRating,
                      onRatingChanged: (val) => provider.setFoodRating(val),
                    ),
                    const Divider(height: 12),
                    CategoryRatingRow(
                      categoryName: 'Service',
                      icon: Icons.room_service_rounded,
                      rating: provider.serviceRating,
                      onRatingChanged: (val) => provider.setServiceRating(val),
                    ),
                    const Divider(height: 12),
                    CategoryRatingRow(
                      categoryName: 'Ambience',
                      icon: Icons.chair_rounded,
                      rating: provider.ambienceRating,
                      onRatingChanged: (val) => provider.setAmbienceRating(val),
                    ),
                    const Divider(height: 12),
                    CategoryRatingRow(
                      categoryName: 'Value for Money',
                      icon: Icons.monetization_on_rounded,
                      rating: provider.valueForMoneyRating,
                      onRatingChanged: (val) => provider.setValueForMoneyRating(val),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 4. Write Your Review
              _buildSectionTitle('Write Your Review', dark),
              const SizedBox(height: 10),
              Stack(
                children: [
                  TextField(
                    controller: _reviewController,
                    maxLines: 4,
                    maxLength: 500,
                    onChanged: (val) {
                      provider.setReviewText(val);
                    },
                    style: TextStyle(
                      fontFamily: 'BookEatSans',
                      fontSize: 13.5,
                      color: dark ? Colors.white : const Color(0xFF10131A),
                    ),
                    decoration: InputDecoration(
                      hintText: 'Share details of your experience, food quality, service, ambience, etc...',
                      hintStyle: TextStyle(
                        fontFamily: 'BookEatSans',
                        fontSize: 13,
                        color: dark ? Colors.white38 : const Color(0xFF9E9E9E),
                      ),
                      counterText: '',
                      filled: true,
                      fillColor: dark ? const Color(0xFF1E2127) : Colors.white,
                      contentPadding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: dark ? Colors.white.withValues(alpha: 0.1) : const Color(0xFFE0E0E8),
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: const BorderSide(
                          color: AppColors.gold,
                          width: 1.8,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 14,
                    bottom: 10,
                    child: ValueListenableBuilder<TextEditingValue>(
                      valueListenable: _reviewController,
                      builder: (context, val, _) {
                        return Text(
                          '${val.text.length}/500',
                          style: TextStyle(
                            fontSize: 11,
                            color: dark ? Colors.white38 : Colors.grey,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 5. Add Photos (Optional)
              _buildSectionTitle('Add Photos (Optional)', dark),
              const SizedBox(height: 10),
              SizedBox(
                height: 80,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: <Widget>[
                    // Add Photo Box
                    GestureDetector(
                      onTap: () => _onAddPhotoPressed(provider),
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: dark ? const Color(0xFF1E2127) : const Color(0xFFFAFAFD),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: provider.reviewPhotos.length >= 3
                                ? (dark ? Colors.white24 : Colors.grey.shade300)
                                : AppColors.gold.withValues(alpha: 0.6),
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            if (_isPickingPhoto)
                              const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.goldDeep,
                                ),
                              )
                            else
                              Icon(
                                Icons.camera_alt_outlined,
                                color: provider.reviewPhotos.length >= 3
                                    ? (dark ? Colors.white38 : Colors.grey)
                                    : AppColors.goldDeep,
                                size: 24,
                              ),
                            const SizedBox(height: 4),
                            Text(
                              provider.reviewPhotos.length >= 3 ? 'Max Added' : 'Add Photo',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: provider.reviewPhotos.length >= 3
                                    ? (dark ? Colors.white38 : Colors.grey)
                                    : AppColors.goldDeep,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),

                    // Attached Photo Thumbnails with Delete (X) button
                    ...List.generate(provider.reviewPhotos.length, (index) {
                      final photo = provider.reviewPhotos[index];
                      return Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: _buildPhotoWidget(photo),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: GestureDetector(
                                onTap: () => provider.removePhoto(index),
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.7),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.close_rounded,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'You can add up to 3 photos (${provider.reviewPhotos.length}/3)',
                style: TextStyle(
                  fontSize: 11,
                  color: dark ? Colors.white38 : Colors.black45,
                ),
              ),
              const SizedBox(height: 20),

              // 6. Would you recommend this restaurant?
              _buildSectionTitle('Would you recommend this restaurant?', dark),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => provider.setWouldRecommend(true),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: provider.wouldRecommend == true
                            ? const Color(0xFFE8F5E9)
                            : (dark ? const Color(0xFF1E2127) : Colors.white),
                        side: BorderSide(
                          color: provider.wouldRecommend == true
                              ? const Color(0xFF2E7D32)
                              : (dark ? Colors.white24 : const Color(0xFFE0E0E8)),
                          width: provider.wouldRecommend == true ? 1.8 : 1,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.thumb_up_rounded, size: 16, color: Color(0xFF2E7D32)),
                      label: const Text(
                        'Yes, I would recommend',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF2E7D32)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => provider.setWouldRecommend(false),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: provider.wouldRecommend == false
                            ? const Color(0xFFFFEBEE)
                            : (dark ? const Color(0xFF1E2127) : Colors.white),
                        side: BorderSide(
                          color: provider.wouldRecommend == false
                              ? const Color(0xFFC62828)
                              : (dark ? Colors.white24 : const Color(0xFFE0E0E8)),
                          width: provider.wouldRecommend == false ? 1.8 : 1,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.thumb_down_rounded, size: 16, color: Color(0xFFC62828)),
                      label: const Text(
                        'No, I would not',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFFC62828)),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // 7. Primary Submit Button & Subtext
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : () => _submit(provider),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.gold,
                    foregroundColor: const Color(0xFF1E1500),
                    elevation: 3,
                    shadowColor: AppColors.gold.withValues(alpha: 0.35),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: const TextStyle(
                      fontFamily: 'BookEatSans',
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      letterSpacing: 0.8,
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Color(0xFF1E1500),
                          ),
                        )
                      : Text(_isEditingExisting ? 'UPDATE REVIEW' : 'SUBMIT REVIEW'),
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Thank you for your valuable feedback!',
                  style: TextStyle(
                    fontFamily: 'BookEatSans',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: dark ? Colors.white60 : const Color(0xFF6B6E74),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, bool dark) {
    return Text(
      title,
      style: TextStyle(
        fontFamily: 'BookEatSans',
        fontSize: 14.5,
        fontWeight: FontWeight.w800,
        color: dark ? Colors.white : const Color(0xFF10131A),
      ),
    );
  }

  Widget _buildRestaurantSummaryCard(bool dark) {
    return FutureBuilder<_ReviewContext?>(
      future: _reviewContextFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF1E2127) : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: dark ? Colors.white10 : const Color(0xFFF0F0F5)),
            ),
            child: const Row(children: [
              SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2)),
              SizedBox(width: 12),
              Text('Loading completed booking...'),
            ]),
          );
        }
        final vm = snapshot.data;
        if (vm == null) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: dark ? const Color(0xFF1E2127) : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: dark ? Colors.white10 : const Color(0xFFF0F0F5)),
            ),
            child: const Text('Completed booking details are unavailable.'),
          );
        }
        final image = _absoluteImageUrl(vm.restaurant.logoImage.isNotEmpty
            ? vm.restaurant.logoImage
            : vm.restaurant.image);
        final subtitleParts = <String>[
          if (vm.restaurant.cuisine.trim().isNotEmpty) vm.restaurant.cuisine.trim(),
          if (vm.restaurant.diningStyle.trim().isNotEmpty) vm.restaurant.diningStyle.trim(),
          if (vm.restaurant.city.trim().isNotEmpty) vm.restaurant.city.trim(),
        ];
        final bookingParts = <String>[
          if (vm.date.isNotEmpty) vm.date,
          if (vm.time.isNotEmpty) vm.time,
          if (vm.table.isNotEmpty) 'Table ${vm.table}',
        ];
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF1E2127) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: dark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFF0F0F5),
            ),
          ),
          child: Row(
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: image.isNotEmpty
                    ? Image.network(image, width: 58, height: 58, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _restaurantPlaceholder())
                    : _restaurantPlaceholder(),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      vm.restaurant.name.isEmpty ? 'Restaurant' : vm.restaurant.name,
                      style: TextStyle(
                        fontFamily: 'BookEatSans',
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: dark ? Colors.white : const Color(0xFF10131A),
                      ),
                    ),
                    if (subtitleParts.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitleParts.join(' • '),
                        style: TextStyle(
                          fontFamily: 'BookEatSans',
                          fontSize: 11.5,
                          color: dark ? Colors.white60 : const Color(0xFF6B6E74),
                        ),
                      ),
                    ],
                    if (vm.restaurant.address.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        vm.restaurant.address.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: dark ? Colors.white54 : const Color(0xFF777A82)),
                      ),
                    ],
                    if (bookingParts.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        bookingParts.join(' • '),
                        style: TextStyle(
                          fontFamily: 'BookEatSans',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: dark ? Colors.white70 : const Color(0xFF4A4D54),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _restaurantPlaceholder() => Container(
        width: 58,
        height: 58,
        color: AppColors.gold.withValues(alpha: 0.2),
        child: const Icon(Icons.restaurant, color: AppColors.goldDeep),
      );

  Future<_ReviewContext?> _loadReviewContext({
    required String bookingId,
    required String foodOrderId,
    required bool isTakeaway,
    String fallbackRestaurantId = '',
    String fallbackRestaurantName = '',
  }) async {
    if (bookingId.isEmpty && foodOrderId.isEmpty) return null;
    try {
      String restaurantId = fallbackRestaurantId;
      String liveDate = '';
      String liveTime = '';
      String table = '';
      String resolvedFoodOrderId = foodOrderId;

      if (!isTakeaway && bookingId.isNotEmpty) {
        final reservation = await ReservationRepository().getReservation(bookingId);
        if (reservation != null) {
          restaurantId = (reservation['restaurantId'] ?? restaurantId).toString();
          final date = (reservation['reservationDate'] ?? '').toString().trim();
          final time = (reservation['startTime'] ?? '').toString().trim();
          final startsAt = DateTime.tryParse((reservation['startsAt'] ?? '').toString())?.toLocal();
          liveDate = date.isNotEmpty ? date : (startsAt == null ? '' : _formatDate(startsAt));
          liveTime = time.isNotEmpty ? time : (startsAt == null ? '' : _formatTime(startsAt));
          table = (reservation['tableName'] ?? reservation['tableNumber'] ?? reservation['tableId'] ?? '').toString().trim();
        } else if (resolvedFoodOrderId.isEmpty) {
          // Deep-link fallback if referenceId belongs to a takeaway order
          try {
            final takeaway = await TakeawayRepository().getTakeaway(bookingId);
            if (takeaway.foodOrderId.isNotEmpty) {
              _isTakeaway = true;
              resolvedFoodOrderId = takeaway.foodOrderId;
              _foodOrderId = resolvedFoodOrderId;
              restaurantId = takeaway.restaurantId.isNotEmpty ? takeaway.restaurantId : restaurantId;
              final dt = DateTime.tryParse(takeaway.pickupTime)?.toLocal();
              liveDate = dt != null ? _formatDate(dt) : '';
              liveTime = dt != null ? _formatTime(dt) : '';
              table = 'Takeaway #${takeaway.orderNumber}';
            }
          } catch (_) {}
        }
      } else if (isTakeaway && bookingId.isNotEmpty) {
        try {
          final takeaway = await TakeawayRepository().getTakeaway(bookingId);
          if (takeaway.foodOrderId.isNotEmpty) {
            resolvedFoodOrderId = takeaway.foodOrderId;
            _foodOrderId = resolvedFoodOrderId;
          }
          if (restaurantId.isEmpty) restaurantId = takeaway.restaurantId;
          final dt = DateTime.tryParse(takeaway.pickupTime)?.toLocal();
          liveDate = dt != null ? _formatDate(dt) : '';
          liveTime = dt != null ? _formatTime(dt) : '';
          table = takeaway.orderNumber.isNotEmpty
              ? 'Takeaway #${takeaway.orderNumber}'
              : 'Takeaway Pickup';
        } catch (_) {}
      }

      Restaurant? restaurant;
      if (restaurantId.isNotEmpty) {
        restaurant = await DiscoveryRepository().getRestaurant(restaurantId);
      }
      restaurant ??= fallbackRestaurantName.isNotEmpty
          ? Restaurant(
              id: restaurantId,
              name: fallbackRestaurantName,
              cuisine: isTakeaway ? 'Takeaway Order' : 'Dining Reservation',
              diningStyle: '',
              rating: 0,
              reviewCount: 0,
              waitTime: '',
              distance: '',
              priceLevel: '',
              image: '',
            )
          : null;
      if (restaurant == null) return null;

      // Preload existing customer review when editing/re-submitting for this booking or order
      final existing = await ReviewRepository().findOwnReviewForTarget(
        reservationId: (_isTakeaway || isTakeaway) ? null : bookingId,
        foodOrderId: resolvedFoodOrderId.isNotEmpty ? resolvedFoodOrderId : null,
      );
      if (existing != null && mounted) {
        final provider = LoyaltyProvider.of(context, listen: false);
        provider.loadExistingReview(existing);
        _reviewController.text = existing.comment;
        setState(() {
          _existingReview = existing;
          _isEditingExisting = true;
        });
      }

      return _ReviewContext(
        restaurant: restaurant,
        date: liveDate,
        time: liveTime,
        table: table,
        foodOrderId: resolvedFoodOrderId,
      );
    } catch (_) {
      return null;
    }
  }

  String _absoluteImageUrl(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return '';
    if (value.startsWith('http://') || value.startsWith('https://')) return value;
    try {
      final base = Uri.parse(ApiClient().dio.options.baseUrl);
      final origin = '${base.scheme}://${base.host}${base.hasPort ? ':${base.port}' : ''}';
      return value.startsWith('/') ? '$origin$value' : '$origin/$value';
    } catch (_) {
      return value;
    }
  }

  String _formatDate(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}-${value.month.toString().padLeft(2, '0')}-${value.year}';

  String _formatTime(DateTime value) {
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    return '$hour:${value.minute.toString().padLeft(2, '0')} ${value.hour >= 12 ? 'PM' : 'AM'}';
  }

  Future<void> _onAddPhotoPressed(LoyaltyProvider provider) async {
    if (provider.reviewPhotos.length >= 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Maximum 3 photos allowed.'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    if (kIsWeb) {
      await _pickFromGallery(provider);
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final dark = Theme.of(ctx).brightness == Brightness.dark;
        return Container(
          decoration: BoxDecoration(
            color: dark ? const Color(0xFF1E2127) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: dark ? Colors.white24 : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Add Review Photo',
                style: TextStyle(
                  fontFamily: 'BookEatSans',
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: dark ? Colors.white : const Color(0xFF10131A),
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.gold,
                  child: Icon(Icons.photo_library_rounded, color: Color(0xFF201700)),
                ),
                title: const Text('Choose from Gallery'),
                subtitle: const Text('Select photos from your device'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _pickFromGallery(provider);
                },
              ),
              ListTile(
                leading: const CircleAvatar(
                  backgroundColor: AppColors.gold,
                  child: Icon(Icons.camera_alt_rounded, color: Color(0xFF201700)),
                ),
                title: const Text('Take a Photo'),
                subtitle: const Text('Capture with device camera'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _pickFromCamera(provider);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickFromGallery(LoyaltyProvider provider) async {
    if (_isPickingPhoto) return;
    setState(() => _isPickingPhoto = true);
    try {
      final remainingSlots = 3 - provider.reviewPhotos.length;
      if (remainingSlots <= 0) return;

      List<XFile> pickedList = <XFile>[];
      try {
        pickedList = await _imagePicker.pickMultiImage(
          imageQuality: 85,
          maxWidth: 1600,
          maxHeight: 1600,
        );
      } catch (_) {
        final single = await _imagePicker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 85,
          maxWidth: 1600,
          maxHeight: 1600,
        );
        if (single != null) {
          pickedList = <XFile>[single];
        }
      }

      if (pickedList.isEmpty || !mounted) return;

      final toAdd = pickedList.take(remainingSlots).toList();
      for (final file in toAdd) {
        final bytes = await file.readAsBytes();
        provider.addPhotoBytes(file.name, bytes, path: file.path);
      }

      if (mounted) {
        final count = toAdd.length;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              count == 1 ? 'Photo attached!' : '$count photos attached!',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to select photo from device.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isPickingPhoto = false);
      }
    }
  }

  Future<void> _pickFromCamera(LoyaltyProvider provider) async {
    if (_isPickingPhoto) return;
    setState(() => _isPickingPhoto = true);
    try {
      final XFile? file = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      provider.addPhotoBytes(file.name, bytes, path: file.path);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Photo captured and attached!'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to access device camera.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isPickingPhoto = false);
      }
    }
  }

  Widget _buildPhotoWidget(ReviewPhotoAttachment photo) {
    if (photo.hasBytes) {
      return Image.memory(
        photo.bytes!,
        width: 80,
        height: 80,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _photoFallbackIcon(),
      );
    }
    if (photo.isRemote) {
      return Image.network(
        photo.url!,
        width: 80,
        height: 80,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _photoFallbackIcon(),
      );
    }
    if (photo.path != null && photo.path!.isNotEmpty) {
      return Image.network(
        photo.path!,
        width: 80,
        height: 80,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _photoFallbackIcon(),
      );
    }
    return _photoFallbackIcon();
  }

  Widget _photoFallbackIcon() {
    return Container(
      width: 80,
      height: 80,
      color: AppColors.gold.withValues(alpha: 0.2),
      child: const Icon(Icons.image_outlined, color: AppColors.goldDeep),
    );
  }

  Future<void> _submit(LoyaltyProvider provider) async {
    setState(() => _isSubmitting = true);

    final args = ModalRoute.of(context)?.settings.arguments;
    final values = args is Map ? args : const <String, dynamic>{};
    final bookingId = _bookingId.isNotEmpty ? _bookingId : (values['bookingId'] ?? '').toString().trim();
    var foodOrderId = _foodOrderId.isNotEmpty ? _foodOrderId : (values['foodOrderId'] ?? '').toString().trim();
    var restaurantName = (values['restaurantName'] ?? '').toString().trim();
    var restaurantId = (values['restaurantId'] ?? '').toString().trim();

    if (_reviewContextFuture != null) {
      try {
        final ctx = await _reviewContextFuture;
        if (ctx != null) {
          if (restaurantName.isEmpty) restaurantName = ctx.restaurant.name;
          if (restaurantId.isEmpty) restaurantId = ctx.restaurant.id;
          if (foodOrderId.isEmpty && ctx.foodOrderId.isNotEmpty) {
            foodOrderId = ctx.foodOrderId;
          }
        }
      } catch (_) {}
    }

    provider.setReviewText(_reviewController.text);
    final ok = await provider.submitReview(
      bookingId: bookingId,
      foodOrderId: foodOrderId,
      isTakeaway: _isTakeaway || foodOrderId.isNotEmpty,
      restaurantName: restaurantName,
      restaurantId: restaurantId,
      isEditingExisting: _isEditingExisting,
      existingReviewId: _existingReview?.id,
      existingReviewVersion: _existingReview?.version ?? 0,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);
    if (!ok) {
      final err = provider.lastReviewError;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(err != null && err.trim().isNotEmpty
            ? err.trim()
            : 'Unable to submit review. Please open a completed booking and try again.'),
      ));
      return;
    }
    Navigator.pushReplacementNamed(context, AppRoutes.reviewSuccess);
  }
}


class _ReviewContext {
  const _ReviewContext({
    required this.restaurant,
    required this.date,
    required this.time,
    required this.table,
    this.foodOrderId = '',
  });
  final Restaurant restaurant;
  final String date;
  final String time;
  final String table;
  final String foodOrderId;
}
