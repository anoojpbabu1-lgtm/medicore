import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../data/admin_store.dart';
import '../models/admin_models.dart';
import '../widgets/admin_card.dart';
import '../widgets/admin_stat_card.dart';
import '../widgets/status_chip.dart';

class InventoryPage extends StatefulWidget {
  final String globalSearch;
  const InventoryPage({super.key, this.globalSearch = ''});

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  String _search = '';
  String _filter = 'All';

  Future<void> _addMedicineDialog() async {
    final nameCtrl = TextEditingController();
    final catCtrl = TextEditingController(text: 'OTC · General');
    final pharmacyCtrl = TextEditingController(text: 'CarePlus Pharmacy');
    final priceCtrl = TextEditingController();
    final stockCtrl = TextEditingController();
    bool requiresRx = false;

    final created = await showDialog<AdminMedicine>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Add Medicine'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Medicine Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: catCtrl,
                  decoration: const InputDecoration(labelText: 'Category'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: pharmacyCtrl,
                  decoration: const InputDecoration(labelText: 'Pharmacy'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: priceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Price (₹)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: stockCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Stock'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: requiresRx,
                  onChanged: (v) =>
                      setModalState(() => requiresRx = v ?? false),
                  title: const Text('Prescription Required (Rx)',
                      style: TextStyle(fontSize: 13)),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                Navigator.pop(
                  ctx,
                  AdminMedicine(
                    id: 'MED-${DateTime.now().millisecondsSinceEpoch % 1000}',
                    name: nameCtrl.text.trim(),
                    category: catCtrl.text.trim(),
                    pharmacy: pharmacyCtrl.text.trim(),
                    requiresRx: requiresRx,
                    price: double.tryParse(priceCtrl.text) ?? 50,
                    stock: int.tryParse(stockCtrl.text) ?? 20,
                  ),
                );
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );

    nameCtrl.dispose();
    catCtrl.dispose();
    pharmacyCtrl.dispose();
    priceCtrl.dispose();
    stockCtrl.dispose();

    if (created != null) {
      AdminStore.instance.addMedicine(created);
    }
  }

  Widget _stockChip(AdminMedicine m) {
    if (m.stock <= 0) return StatusChip.danger('Out of Stock');
    if (m.stock < 20) return StatusChip.warning('Low Stock');
    return StatusChip.success('In Stock');
  }

  @override
  Widget build(BuildContext context) {
    final store = AdminStore.instance;
    final width = MediaQuery.of(context).size.width;
    final isWide = width >= 860;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final all = store.medicines;
        final available = all.where((m) => m.stock > 0).length;
        final lowStock = all.where((m) => m.stock > 0 && m.stock < 20).length;
        final outOfStock = all.where((m) => m.stock <= 0).length;

        final q = (_search.isNotEmpty ? _search : widget.globalSearch)
            .trim()
            .toLowerCase();
        final filtered = all.where((m) {
          final matchQ = q.isEmpty ||
              m.name.toLowerCase().contains(q) ||
              m.category.toLowerCase().contains(q) ||
              m.pharmacy.toLowerCase().contains(q);
          final matchFilter = switch (_filter) {
            'Low Stock' => m.stock > 0 && m.stock < 20,
            'Rx Required' => m.requiresRx,
            'Out of Stock' => m.stock <= 0,
            _ => true,
          };
          return matchQ && matchFilter;
        }).toList();

        return SingleChildScrollView(
          padding: EdgeInsets.all(isWide ? 24 : 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminPageHeader(
                title: 'Inventory & Medicines',
                subtitle:
                    'Monitor stock levels, Rx flags, and pricing across partner pharmacies (Demo store).',
                trailing: ElevatedButton.icon(
                  onPressed: _addMedicineDialog,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add Medicine'),
                ),
              ),
              const SizedBox(height: 16),
              AdminStatsRow(
                children: [
                  AdminStatCard(
                    label: 'Total Medicines',
                    value: '${all.length}',
                    icon: Icons.medication_rounded,
                  ),
                  AdminStatCard(
                    label: 'Available',
                    value: '$available',
                    tinted: true,
                    icon: Icons.inventory_2_outlined,
                  ),
                  AdminStatCard(
                    label: 'Low Stock',
                    value: '$lowStock',
                    positiveDelta: lowStock == 0,
                    icon: Icons.warning_amber_rounded,
                  ),
                  AdminStatCard(
                    label: 'Out of Stock',
                    value: '$outOfStock',
                    positiveDelta: outOfStock == 0,
                    icon: Icons.remove_shopping_cart_outlined,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              AdminCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        SizedBox(
                          width: isWide ? 320 : double.infinity,
                          child: TextField(
                            onChanged: (v) => setState(() => _search = v),
                            decoration: const InputDecoration(
                              hintText: 'Search medicine, category, or store...',
                              prefixIcon: Icon(Icons.search_rounded, size: 18),
                            ),
                          ),
                        ),
                        for (final f in [
                          'All',
                          'Low Stock',
                          'Rx Required',
                          'Out of Stock',
                        ])
                          ChoiceChip(
                            label: Text(f, style: const TextStyle(fontSize: 12)),
                            selected: _filter == f,
                            selectedColor: AppColors.secondary,
                            onSelected: (_) => setState(() => _filter = f),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (isWide)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          headingTextStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted,
                          ),
                          columns: const [
                            DataColumn(label: Text('Medicine')),
                            DataColumn(label: Text('Category')),
                            DataColumn(label: Text('Pharmacy')),
                            DataColumn(label: Text('Price')),
                            DataColumn(label: Text('Stock Qty')),
                            DataColumn(label: Text('Availability')),
                            DataColumn(label: Text('Actions')),
                          ],
                          rows: [
                            for (final m in filtered)
                              DataRow(
                                cells: [
                                  DataCell(
                                    Row(
                                      children: [
                                        Container(
                                          width: 34,
                                          height: 34,
                                          decoration: BoxDecoration(
                                            color: AppColors.secondary,
                                            borderRadius:
                                                BorderRadius.circular(9),
                                          ),
                                          child: const Icon(
                                            Icons.medication_rounded,
                                            size: 18,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Text(m.name,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700)),
                                      ],
                                    ),
                                  ),
                                  DataCell(Text(m.category)),
                                  DataCell(Text(m.pharmacy)),
                                  DataCell(Text(
                                      '₹${m.price.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700))),
                                  DataCell(Text('${m.stock}')),
                                  DataCell(_stockChip(m)),
                                  DataCell(
                                    ElevatedButton(
                                      onPressed: () =>
                                          store.restockMedicine(m, 50),
                                      style: ElevatedButton.styleFrom(
                                        minimumSize: const Size(0, 32),
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12),
                                      ),
                                      child: const Text('Restock +50',
                                          style: TextStyle(fontSize: 11.5)),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      )
                    else
                      Column(
                        children: [
                          for (final m in filtered)
                            Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                border: Border.all(
                                    color: AppColors.outlineVariant),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: AppColors.secondary,
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                    child: const Icon(
                                      Icons.medication_rounded,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(m.name,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700)),
                                        Text(
                                          '${m.category} · Qty ${m.stock}',
                                          style: const TextStyle(
                                              color: AppColors.textMuted,
                                              fontSize: 11.5),
                                        ),
                                        Text(
                                          '₹${m.price.toStringAsFixed(2)}',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              color: AppColors.primary),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      _stockChip(m),
                                      const SizedBox(height: 6),
                                      TextButton(
                                        onPressed: () =>
                                            store.restockMedicine(m, 50),
                                        child: const Text('Restock'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
