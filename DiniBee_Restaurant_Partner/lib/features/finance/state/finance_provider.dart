import 'package:flutter/foundation.dart';
import '../data/finance_api.dart';

class FinanceProvider extends ChangeNotifier {
  FinanceProvider(this._api);

  final FinanceApi _api;

  String? _token;
  String? _restaurantId;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  List<Map<String, dynamic>> _payments = [];
  List<Map<String, dynamic>> _settlements = [];

  List<Map<String, dynamic>> get payments => _payments;
  List<Map<String, dynamic>> get settlements => _settlements;

  void updateContext(String token, String restaurantId) {
    _token = token;
    _restaurantId = restaurantId;
  }

  Future<void> loadFinanceData() async {
    if (_token == null || _restaurantId == null) return;
    
    _isLoading = true;
    notifyListeners();

    try {
      final paymentsData = await _api.getPayments(
        token: _token!,
        restaurantId: _restaurantId!,
      );
      
      final settlementsData = await _api.getSettlements(
        token: _token!,
        restaurantId: _restaurantId!,
      );

      _payments = List<Map<String, dynamic>>.from(paymentsData['content'] ?? []);
      _settlements = List<Map<String, dynamic>>.from(settlementsData['content'] ?? []);
    } catch (e) {
      debugPrint('Failed to load finance data: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
