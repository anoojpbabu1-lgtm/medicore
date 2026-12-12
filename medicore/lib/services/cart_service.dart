import 'package:flutter/foundation.dart';
import '../models/medicine.dart';

class CartItem {
  final Medicine medicine;
  final double unitPrice;   // the chosen pharmacy's price, not the base price
  int qty;

  CartItem({required this.medicine, required this.unitPrice, required this.qty});

  double get total => unitPrice * qty;
}

// ChangeNotifier = screens can "listen" and redraw when the cart changes
class CartService extends ChangeNotifier {
  CartService._();
  static final CartService instance = CartService._();   // one shared cart

  PharmacyOffer? pharmacy;          // the cart belongs to ONE pharmacy
  final List<CartItem> items = [];

  bool get isEmpty => items.isEmpty;
  int get count => items.fold(0, (sum, i) => sum + i.qty);
  double get subtotal => items.fold(0.0, (sum, i) => sum + i.total);
  double get deliveryFee => isEmpty ? 0 : (subtotal >= 500 ? 0 : 25);
  double get total => subtotal + deliveryFee;
  bool get needsPrescription => items.any((i) => i.medicine.requiresRx);

  // Can we add from this pharmacy without clearing the cart?
  bool canAdd(PharmacyOffer offer) => pharmacy == null || pharmacy!.name == offer.name;

  void add({
    required Medicine medicine,
    required PharmacyOffer offer,
    required int qty,
  }) {
    if (!canAdd(offer)) clear();   // caller asks the user to confirm first
    pharmacy = offer;

    final i = items.indexWhere((e) => e.medicine.name == medicine.name);
    if (i >= 0) {
      items[i].qty += qty;
    } else {
      items.add(CartItem(medicine: medicine, unitPrice: offer.price, qty: qty));
    }
    notifyListeners();   // tell listening screens to redraw
  }

  void changeQty(CartItem item, int delta) {
    item.qty += delta;
    if (item.qty <= 0) items.remove(item);
    if (items.isEmpty) pharmacy = null;
    notifyListeners();
  }

  void clear() {
    items.clear();
    pharmacy = null;
    notifyListeners();
  }
}