import 'package:flutter/foundation.dart';
import '../data/report_api.dart';

class ReportProvider extends ChangeNotifier {
  ReportProvider(this._api);

  final ReportApi _api;

  String? _token;
  String? _restaurantId;

  bool _isLoading = false;
  bool _hasLoaded = false;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;

  List<Map<String, dynamic>> _dailySales = [];
  List<Map<String, dynamic>> _menuPerformance = [];
  List<Map<String, dynamic>> _tableOccupancy = [];
  
  List<Map<String, dynamic>> get dailySales => _dailySales;
  List<Map<String, dynamic>> get menuPerformance => _menuPerformance;
  List<Map<String, dynamic>> get tableOccupancy => _tableOccupancy;

  void updateContext(String token, String restaurantId) {
    if (_restaurantId != restaurantId || _token != token) {
      _hasLoaded = false;
    }
    _token = token;
    _restaurantId = restaurantId;
  }

  Future<void> loadReports() async {
    if (_token == null || _restaurantId == null || _isLoading || _hasLoaded) return;

    // Mark the request cycle as attempted before notifying listeners. This
    // prevents dashboard rebuilds from starting the same three report calls
    // repeatedly when a valid report is empty or the server returns 429.
    _hasLoaded = true;
    _isLoading = true;
    notifyListeners();

    final now = DateTime.now();
    final oneWeekAgo = now.subtract(const Duration(days: 7));

    try {
      final salesData = await _api.getReport(
        token: _token!,
        restaurantId: _restaurantId!,
        reportType: 'DAILY_SALES',
        fromDate: oneWeekAgo,
        toDate: now,
      );
      
      final menuData = await _api.getReport(
        token: _token!,
        restaurantId: _restaurantId!,
        reportType: 'MENU_PERFORMANCE',
        fromDate: oneWeekAgo,
        toDate: now,
      );

      final tableData = await _api.getReport(
        token: _token!,
        restaurantId: _restaurantId!,
        reportType: 'TABLE_OCCUPANCY',
        fromDate: now,
        toDate: now,
      );

      _dailySales = List<Map<String, dynamic>>.from(salesData['content'] ?? []);
      _menuPerformance = List<Map<String, dynamic>>.from(menuData['content'] ?? []);
      _tableOccupancy = List<Map<String, dynamic>>.from(tableData['content'] ?? []);
    } catch (e) {
      debugPrint('Failed to load reports: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
