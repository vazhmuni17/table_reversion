import 'package:flutter/material.dart';

class TakeawayItem {
  TakeawayItem({
    required this.id,
    required this.name,
    required this.image,
    required this.price,
    required this.isVeg,
    this.description = '',
    this.customizations = '',
    this.instructions = '',
    this.quantity = 1,
  });

  final String id;
  final String name;
  final String image;
  final double price;
  final bool isVeg;
  final String description;
  String customizations;
  String instructions;
  int quantity;

  double get totalPrice => price * quantity;
}

class TakeawayCartController extends ChangeNotifier {
  static final TakeawayCartController instance = TakeawayCartController._();
  TakeawayCartController._() {
    _initDefaultItems();
  }

  String restaurantId = '';
  String restaurantName = '';
  String restaurantCuisine = '';
  String restaurantImage = '';
  String restaurantAddress = '';
  String restaurantCity = '';
  String pickupInformation = '';
  String estimatedTime = '';
  bool freePickup = true;
  String lastOrderId = '';

  final List<TakeawayItem> _items = <TakeawayItem>[];

  List<TakeawayItem> get items => List.unmodifiable(_items);

  int get totalItemCount => _items.fold(0, (sum, item) => sum + item.quantity);

  double get subtotal => _items.fold(0, (sum, item) => sum + item.totalPrice);

  double packagingCharges = 0.0;
  double get foodGst => (subtotal * 0.05).roundToDouble();
  double get serviceCharge => 0.0;
  double get taxesAndCharges => foodGst + serviceCharge;
  double discount = 0.0;
  String couponCode = '';

  void applyCoupon({required String code, required double discountAmount}) {
    couponCode = code;
    discount = discountAmount < 0 ? 0 : discountAmount;
    notifyListeners();
  }

  void removeCoupon() {
    couponCode = '';
    discount = 0.0;
    notifyListeners();
  }

  double get grandTotal => (subtotal + packagingCharges + taxesAndCharges - discount).clamp(0, double.infinity);

  // Selected Pickup Schedule
  String selectedDate = '';
  String selectedTime = '';
  String fullName = '';
  String phoneNumber = '';
  String emailAddress = '';
  String pickupInstructions = '';

  void _initDefaultItems() {
    _items.clear();
  }

  void addItem(TakeawayItem item) {
    final index = _items.indexWhere((element) => element.name == item.name);
    if (index >= 0) {
      _items[index].quantity++;
    } else {
      _items.add(item);
    }
    notifyListeners();
  }

  void incrementQuantity(int index) {
    if (index >= 0 && index < _items.length) {
      _items[index].quantity++;
      notifyListeners();
    }
  }

  void decrementQuantity(int index) {
    if (index >= 0 && index < _items.length) {
      if (_items[index].quantity > 1) {
        _items[index].quantity--;
      } else {
        _items.removeAt(index);
      }
      notifyListeners();
    }
  }

  void removeItem(int index) {
    if (index >= 0 && index < _items.length) {
      _items.removeAt(index);
      notifyListeners();
    }
  }

  void updateItemInstruction(int index, String instruction) {
    if (index >= 0 && index < _items.length) {
      _items[index].instructions = instruction;
      notifyListeners();
    }
  }

  void clearCart() {
    _items.clear();
    notifyListeners();
  }
}
