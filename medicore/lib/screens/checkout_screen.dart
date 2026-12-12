import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../services/cart_service.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _address = TextEditingController(text: '420 Maple Ave');
  String _payment = 'UPI';
  bool _rxUploaded = false;
  bool _placing = false;
  String? _error;

  Future<void> _placeOrder() async {
    final cart = CartService.instance;

    if (_address.text.trim().isEmpty) {
      setState(() => _error = 'Enter a delivery address.');
      return;
    }
    if (cart.needsPrescription && !_rxUploaded) {
      setState(() => _error = 'Upload a prescription for the Rx medicines.');
      return;
    }

    setState(() {
      _placing = true;
      _error = null;
    });

    // TODO: POST /api/customer/orders/  (pharmacy, items, address, payment)
    await Future.delayed(const Duration(seconds: 1));

    final orderId = '#MC-${DateTime.now().millisecondsSinceEpoch % 100000}';
    cart.clear();

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => OrderSuccessScreen(orderId: orderId)),
    );
  }

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = CartService.instance;

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Delivery address', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          TextField(
            controller: _address,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.location_on_outlined),
              hintText: 'House no, street, area',
            ),
          ),

          // Prescription section (only if the cart has Rx medicines)
          if (cart.needsPrescription) ...[
            const SizedBox(height: 20),
            Text('Prescription', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => setState(() => _rxUploaded = true),
              // Real upload later: image_picker + POST /api/customer/prescriptions/
              icon: Icon(_rxUploaded ? Icons.check_circle : Icons.upload_file,
                  color: _rxUploaded ? AppColors.success : AppColors.primary),
              label: Text(_rxUploaded ? 'Prescription uploaded' : 'Upload prescription'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            ),
            const SizedBox(height: 4),
            const Text('The pharmacist will verify it before packing your order.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ],

          const SizedBox(height: 20),
          Text('Payment method', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          _PaymentTile(
            label: 'UPI',
            icon: Icons.account_balance_wallet_outlined,
            selected: _payment == 'UPI',
            onTap: () => setState(() => _payment = 'UPI'),
          ),
          _PaymentTile(
            label: 'Credit / Debit card',
            icon: Icons.credit_card,
            selected: _payment == 'Card',
            onTap: () => setState(() => _payment = 'Card'),
          ),
          _PaymentTile(
            label: 'Cash on Delivery',
            icon: Icons.payments_outlined,
            selected: _payment == 'COD',
            onTap: () => setState(() => _payment = 'COD'),
          ),

          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: AppColors.error)),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton(
            onPressed: _placing ? null : _placeOrder,
            child: _placing
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Text('Place Order · ₹${cart.total.toStringAsFixed(2)}'),
          ),
        ),
      ),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const _PaymentTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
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
            Icon(icon, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
            if (selected) const Icon(Icons.check_circle, color: AppColors.primary),
          ],
        ),
      ),
    );
  }
}

class OrderSuccessScreen extends StatelessWidget {
  final String orderId;
  const OrderSuccessScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle, size: 88, color: AppColors.success),
              const SizedBox(height: 16),
              Text('Order placed!', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(orderId,
                  style: const TextStyle(
                      color: AppColors.primary, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              const Text(
                'The pharmacy will verify and accept your order. '
                'You will be notified at every step.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted),
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: () => Navigator.popUntil(context, (route) => route.isFirst),
                child: const Text('Back to Home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}