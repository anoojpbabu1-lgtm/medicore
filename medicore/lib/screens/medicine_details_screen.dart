import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../models/medicine.dart';
import '../services/cart_service.dart';
import '../widgets/status_chip.dart';
import 'cart_screen.dart';

class MedicineDetailsScreen extends StatefulWidget {
  final Medicine medicine;
  const MedicineDetailsScreen({super.key, required this.medicine});

  @override
  State<MedicineDetailsScreen> createState() => _MedicineDetailsScreenState();
}

class _MedicineDetailsScreenState extends State<MedicineDetailsScreen> {
  int _qty = 1;
  int _selected = 0;

  // Pharmacies sorted cheapest first
  List<PharmacyOffer> get _offers =>
      [...mockOffers]..sort((a, b) => a.price.compareTo(b.price));

  PharmacyOffer get _chosen => _offers[_selected];

  Future<void> _addToCart() async {
    final cart = CartService.instance;
    final m = widget.medicine;
    final chosen = _chosen;

    // Rule: one cart = one pharmacy
    if (!cart.canAdd(chosen)) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Replace cart?'),
          content: Text(
            'Your cart has items from ${cart.pharmacy!.name}. '
            'Adding from ${chosen.name} will clear it.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Replace'),
            ),
          ],
        ),
      );
      if (replace != true) return;
    }

    cart.add(medicine: m, offer: chosen, qty: _qty);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added $_qty × ${m.name}'),
        action: SnackBarAction(
          label: 'View cart',
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CartScreen()),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.medicine;
    final offers = _offers;
    final total = _chosen.price * _qty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Medicine Details'),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.bookmark_border),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Image area
          Container(
            height: 180,
            decoration: BoxDecoration(
              color: AppColors.secondary,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(m.icon, size: 72, color: AppColors.accent),
          ),
          const SizedBox(height: 14),

          // Tags
          Wrap(
            spacing: 8,
            children: [
              if (m.requiresRx) StatusChip.warning('Prescription Required'),
              StatusChip.success('In Stock · ${offers.length} Pharmacies'),
            ],
          ),
          const SizedBox(height: 10),

          Text(
            '${m.name} ${m.detail.split('·').first.trim()}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            '₹${offers.first.price.toStringAsFixed(2)}  Best price at ${offers.first.name}',
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),

          // About box
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'About this medicine',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 6),
                Text(
                  'Description, uses and typical dosage will come from the '
                  'Medicine table (generic_name, composition, description).',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),

          // Pharmacy comparison
          Padding(
            padding: const EdgeInsets.only(top: 20, bottom: 10),
            child: Text(
              'Available Pharmacies',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          for (var i = 0; i < offers.length; i++)
            _OfferCard(
              offer: offers[i],
              selected: _selected == i,
              isBest: i == 0,
              onTap: () => setState(() => _selected = i),
            ),
        ],
      ),

      // Bottom bar: quantity + Add to Cart
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: AppColors.outline),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
                      icon: const Icon(Icons.remove),
                    ),
                    Text(
                      '$_qty',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    IconButton(
                      onPressed: () => setState(() => _qty++),
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                  label: Text('Add to Cart · ₹${total.toStringAsFixed(2)}'),
                  onPressed: _addToCart,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// One pharmacy row in the comparison list
class _OfferCard extends StatelessWidget {
  final PharmacyOffer offer;
  final bool selected;
  final bool isBest;
  final VoidCallback onTap;

  const _OfferCard({
    required this.offer,
    required this.selected,
    required this.isBest,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? AppColors.secondary : Colors.white,
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.outlineVariant,
            width: selected ? 1.6 : 1,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        offer.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(width: 6),
                      if (isBest) StatusChip.info('Best Price'),
                    ],
                  ),
                  Text(
                    '${offer.distanceKm} km · ${offer.etaMin}-${offer.etaMin + 5} mins · ${offer.rating} ★',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '₹${offer.price.toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}