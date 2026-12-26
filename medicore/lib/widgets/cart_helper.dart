import 'package:material_ui/material_ui.dart';
import '../data/sample_pharmacies.dart';
import '../models/medicine.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';

/// Adds [medicine] to the single-pharmacy cart and prompts if the cart
/// currently holds items from a different pharmacy.
Future<void> handleAddToCartWithPrompt(
  BuildContext context,
  Medicine medicine, {
  String? pharmacyId,
  int quantity = 1,
}) async {
  final state = AppStateScope.of(context);
  final targetPharmacyId = pharmacyId ?? medicine.bestOffer.pharmacyId;
  final result = state.addToCart(
    medicine,
    pharmacyId: targetPharmacyId,
    quantity: quantity,
  );

  if (result != AddToCartResult.pharmacyConflict || !context.mounted) {
    return;
  }

  final currentPharmacy = state.selectedCartPharmacy;
  final nextPharmacy = pharmacyById(targetPharmacyId);

  final confirmReplace = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Switch Pharmacy for Cart?'),
      content: Text(
        'Each Medi Core order is fulfilled by one pharmacy. Your cart currently contains ${state.cartItemCount} item(s) from ${currentPharmacy.name}.\n\nReplace your cart with ${medicine.name} from ${nextPharmacy.name}?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Keep Current Cart'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text('Switch to ${nextPharmacy.name}'),
        ),
      ],
    ),
  );

  if (confirmReplace == true) {
    state.addToCart(
      medicine,
      pharmacyId: targetPharmacyId,
      quantity: quantity,
      replacePharmacyOnConflict: true,
    );
  }
}
