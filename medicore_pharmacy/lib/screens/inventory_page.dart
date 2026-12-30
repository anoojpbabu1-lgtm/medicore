import 'package:material_ui/material_ui.dart';
import '../core/app_colors.dart';
import '../models/pharmacy_models.dart';
import '../modules/pharmacy/services/pharmacy_service.dart';
import '../services/auth_service.dart';
import '../widgets/status_chip.dart';

class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  Future<void> _addMedicine(String uid) async {
    final item = await showDialog<StockItem>(
      context: context,
      builder: (_) => const _AddMedicineDialog(),
    );
    if (item == null) return;
    try {
      await PharmacyService.instance.addInventoryItem(
        pharmacyUid: uid,
        name: item.name,
        stock: item.stock,
        price: item.price,
        expiry: item.expiry,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to add medicine: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = AuthService.instance.currentUser?.uid;
    if (uid == null) {
      return const Center(child: Text('Sign in to manage inventory.'));
    }

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => _addMedicine(uid),
        icon: const Icon(Icons.add),
        label: const Text('Add medicine'),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: PharmacyService.instance.watchInventory(uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snapshot.data ?? const [];
          if (items.isEmpty) {
            return const Center(
              child: Text(
                'No medicines in inventory yet.\nTap "Add medicine" to add stock.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textMuted),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, i) => _stockCard(uid, items[i]),
          );
        },
      ),
    );
  }

  Widget _stockCard(String uid, Map<String, dynamic> data) {
    final id = data['id'] as String;
    final name = (data['name'] as String?) ?? 'Medicine';
    final stock = (data['stock'] as num?)?.toInt() ?? 0;
    final price = (data['price'] as num?)?.toDouble() ?? 0;
    final expiry = (data['expiry'] as String?) ?? '-';
    final low = stock < 20;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.outlineVariant),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(
                  '₹${price.toStringAsFixed(0)} · Expiry $expiry',
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          low
              ? StatusChip(
                  label: '$stock · Low',
                  color: AppColors.error,
                  background: AppColors.errorBg,
                )
              : StatusChip.success('$stock in stock'),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => PharmacyService.instance.deleteInventoryItem(
              pharmacyUid: uid,
              itemId: id,
            ),
          ),
        ],
      ),
    );
  }
}

// The "Add medicine" pop-up. It owns its text controllers
// and disposes them properly when closed.
class _AddMedicineDialog extends StatefulWidget {
  const _AddMedicineDialog();

  @override
  State<_AddMedicineDialog> createState() => _AddMedicineDialogState();
}

class _AddMedicineDialogState extends State<_AddMedicineDialog> {
  final _name = TextEditingController();
  final _qty = TextEditingController();
  final _price = TextEditingController();
  final _expiry = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _qty.dispose();
    _price.dispose();
    _expiry.dispose();
    super.dispose();
  }

  void _save() {
    if (_name.text.trim().isEmpty) return;
    Navigator.pop(
      context,
      StockItem(
        name: _name.text.trim(),
        stock: int.tryParse(_qty.text) ?? 0,
        price: double.tryParse(_price.text) ?? 0,
        expiry: _expiry.text.trim().isEmpty ? '-' : _expiry.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add medicine'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _qty,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Stock quantity'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _price,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Price (₹)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _expiry,
              decoration: const InputDecoration(labelText: 'Expiry (MM/YYYY)'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}