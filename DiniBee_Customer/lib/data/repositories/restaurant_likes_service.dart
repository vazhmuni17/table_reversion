import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models.dart';

class RestaurantLikesService extends ChangeNotifier {
  static final RestaurantLikesService instance = RestaurantLikesService._internal();

  RestaurantLikesService._internal() {
    _loadFromPrefs();
  }

  static const String _likedIdsKey = 'dinibee_liked_restaurant_ids';
  static const String _likesCountsKey = 'dinibee_restaurant_likes_counts';

  final Set<String> _likedIds = <String>{};
  final Map<String, int> _likesCounts = <String, int>{};
  bool _initialized = false;

  bool get isInitialized => _initialized;

  bool isLiked(String restaurantId) => _likedIds.contains(restaurantId);

  int getLikesCount(String restaurantId) {
    return _likesCounts[restaurantId] ?? 0;
  }

  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedIds = prefs.getStringList(_likedIdsKey) ?? [];
      _likedIds.clear();
      _likedIds.addAll(savedIds);

      final countsRaw = prefs.getStringList(_likesCountsKey) ?? [];
      for (final item in countsRaw) {
        final colon = item.indexOf(':');
        if (colon != -1) {
          final id = item.substring(0, colon);
          final count = int.tryParse(item.substring(colon + 1));
          if (count != null) {
            _likesCounts[id] = count;
          }
        }
      }
      _initialized = true;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _saveToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_likedIdsKey, _likedIds.toList());
      final serialized = _likesCounts.entries.map((e) => '${e.key}:${e.value}').toList();
      await prefs.setStringList(_likesCountsKey, serialized);
    } catch (_) {}
  }

  Future<bool> toggleLike(String restaurantId, {String restaurantName = ''}) async {
    final currentlyLiked = _likedIds.contains(restaurantId);
    final currentCount = getLikesCount(restaurantId);

    if (currentlyLiked) {
      _likedIds.remove(restaurantId);
      _likesCounts[restaurantId] = (currentCount - 1).clamp(0, 999999);
    } else {
      _likedIds.add(restaurantId);
      _likesCounts[restaurantId] = currentCount + 1;
    }

    notifyListeners();
    await _saveToPrefs();
    return !currentlyLiked;
  }

  /// Sorts a list of restaurants by their likes in descending order.
  /// The restaurant with the most likes will be at index 0 (first place).
  List<Restaurant> sortByLikes(List<Restaurant> restaurants) {
    final sorted = List<Restaurant>.from(restaurants);
    sorted.sort((a, b) {
      final countA = getLikesCount(a.id);
      final countB = getLikesCount(b.id);
      if (countB != countA) {
        return countB.compareTo(countA); // Descending: most likes first
      }
      final likedA = isLiked(a.id) ? 1 : 0;
      final likedB = isLiked(b.id) ? 1 : 0;
      if (likedB != likedA) {
        return likedB.compareTo(likedA);
      }
      // Live backend rating and reviewCount fallback when likes are equal
      if (b.rating != a.rating) {
        return b.rating.compareTo(a.rating);
      }
      return b.reviewCount.compareTo(a.reviewCount);
    });
    return sorted;
  }
}
