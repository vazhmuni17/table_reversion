import 'package:flutter/foundation.dart';
import '../data/corporate_negotiation_service.dart';
import '../models/corporate_booking_models.dart';

class CorporateNegotiationProvider extends ChangeNotifier {
  CorporateNegotiationProvider(this._service);

  final CorporateNegotiationPartnerService _service;
  String? _token;
  String? _restaurantId;

  bool _loading = false;
  bool get loading => _loading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  List<CorporateBookingModel> _bookings = [];
  List<CorporateBookingModel> get bookings => _bookings;

  int get pendingRequestsCount =>
      _bookings.where((b) => b.status.toUpperCase() == 'REQUESTED').length;

  int get changesRequestedCount =>
      _bookings.where((b) => b.status.toUpperCase() == 'CHANGES_REQUESTED').length;

  int get confirmedCount =>
      _bookings.where((b) => b.status.toUpperCase() == 'CONFIRMED').length;

  void updateContext(String? token, String? restaurantId) {
    final tokenChanged = _token != token;
    final resChanged = _restaurantId != restaurantId;
    _token = token;
    _restaurantId = restaurantId;
    _service.updateToken(token);

    if (tokenChanged || resChanged) {
      _bookings = [];
      if (_restaurantId != null && _restaurantId!.isNotEmpty) {
        loadBookings();
      }
    }
  }

  Future<void> loadBookings() async {
    if (_restaurantId == null || _restaurantId!.isEmpty) return;
    _loading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _bookings = await _service.fetchRequests(_restaurantId!);
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<CorporateBookingModel?> getDetails(String requestId) async {
    if (_restaurantId == null || _restaurantId!.isEmpty) return null;
    return await _service.fetchRequestDetails(_restaurantId!, requestId);
  }

  Future<CorporateBookingModel?> sendQuotation(Map<String, dynamic> body) async {
    if (_restaurantId == null || _restaurantId!.isEmpty) return null;
    final result = await _service.sendQuotation(_restaurantId!, body);
    await loadBookings();
    return result;
  }

  Future<CorporateBookingModel?> updateStatus(String requestId, String status) async {
    if (_restaurantId == null || _restaurantId!.isEmpty) return null;
    final result = await _service.updateStatus(_restaurantId!, requestId, status);
    await loadBookings();
    return result;
  }
}
