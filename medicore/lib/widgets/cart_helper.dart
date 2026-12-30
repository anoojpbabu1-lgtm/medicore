import 'package:material_ui/material_ui.dart';
import '../models/medicine.dart';
import '../state/app_state.dart';

/// Adds [medicine] to the cart without interrupting the user with a
/// pharmacy-switch prompt; the fulfilling pharmacy is chosen at Cart/Checkout.
Future<void> handleAddToCartWithPrompt(
  BuildContext context,
  Medicine medicine, {
  String? pharmacyId,
  int quantity = 1,
}) async {
  final state = AppStateScope.of(context);
  final targetPharmacyId = pharmacyId ?? medicine.bestOffer.pharmacyId;
  state.addToCart(
    medicine,
    pharmacyId: targetPharmacyId,
    quantity: quantity,
  );
}
