import 'medicine.dart';

/// Item inside the customer's active shopping cart.
class CartItem {
  const CartItem({
    required this.medicine,
    required this.quantity,
  });

  final Medicine medicine;
  final int quantity;

  CartItem copyWith({
    Medicine? medicine,
    int? quantity,
  }) {
    return CartItem(
      medicine: medicine ?? this.medicine,
      quantity: quantity ?? this.quantity,
    );
  }
}
