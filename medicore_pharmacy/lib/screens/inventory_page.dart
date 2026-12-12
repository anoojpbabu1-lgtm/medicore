import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../models/pharmacy_models.dart';
import '../widgets/status_chip.dart';

class InventoryPage extends StatefulWidget {
  const InventoryPage({super.key});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  // Fake stock. Later: GET /api/pharmacy/inventory/
  final List<StockItem> _stock = [
    StockItem(name: 'Paracetamol 500 mg', stock: 240, price: 25, expiry: '08/2027'),
    StockItem(name: 'Amoxicillin 500 mg', stock: 12, price: 115, expiry: '03/2027'),
    StockItem(name: 'Vitamin D3 2000 IU', stock: 58, price: 340, expiry: '01/2027'),
  ];

  Future<void> _addMedicine() async {
    // The dialog returns a StockItem (or null if cancelled)
    final item = await showDialog<StockItem>(
      context: context,
      builder: (_) => const _AddMedicineDialog(),
    );
    if (item != null) {
      setState(() => _stock.add(item));
      // TODO: POST /api/pharmacy/inventory/
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: _addMedicine,
        icon: const Icon(Icons.add),
        label: const Text('Add medicine'),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
        itemCount: _stock.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) => _stockCard(i),
      ),
    );
  }

  Widget _stockCard(int i) {
    final s = _stock[i];
    final low = s.stock < 20;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.outlineVariant),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(
                  '₹${s.price.toStringAsFixed(0)} · Expiry ${s.expiry}',
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          low
              ? StatusChip(
                  label: '${s.stock} · Low',
                  color: AppColors.error,
                  background: const Color(0xFFFDECEC),
                )
              : StatusChip.success('${s.stock} in stock'),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: () => setState(() => _stock.removeAt(i)),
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