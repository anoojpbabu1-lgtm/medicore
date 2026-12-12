import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../models/medicine.dart';
import '../widgets/status_chip.dart';
import 'medicine_details_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  String _query = '';
  final Set<String> _filters = {'Price: Low-High'};

  static const _allFilters = ['In Stock', 'Price: Low-High', '< 2 km', '4.5+ ★'];

  List<Medicine> get _results {
    final q = _query.trim().toLowerCase();
    final list = mockMedicines
        .where((m) => q.isEmpty || m.name.toLowerCase().contains(q))
        .toList();
    if (_filters.contains('Price: Low-High')) {
      list.sort((a, b) => a.price.compareTo(b.price));
    }
    return list;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          onChanged: (value) => setState(() => _query = value),
          decoration: InputDecoration(
            hintText: 'Search medicines',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _query.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () {
                      _controller.clear();
                      setState(() => _query = '');
                    },
                  ),
          ),
        ),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final f in _allFilters)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(f, style: const TextStyle(fontSize: 12)),
                      selected: _filters.contains(f),
                      selectedColor: AppColors.secondary,
                      checkmarkColor: AppColors.primary,
                      onSelected: (on) => setState(() {
                        on ? _filters.add(f) : _filters.remove(f);
                      }),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Showing ${results.length} results',
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
            ),
          ),
          Expanded(
            child: results.isEmpty
                ? const Center(child: Text('No medicines found'))
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: results.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, i) => _ResultTile(results[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

// One row in the result list (kept as its own widget to keep the file short)
class _ResultTile extends StatelessWidget {
  final Medicine m;
  const _ResultTile(this.m);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => MedicineDetailsScreen(medicine: m)),
      ),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.outlineVariant),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              height: 56,
              width: 56,
              decoration: BoxDecoration(
                color: AppColors.secondary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(m.icon, color: AppColors.accent),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text(m.detail,
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                  const SizedBox(height: 4),
                  Text('₹${m.price.toStringAsFixed(2)}',
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, color: AppColors.primary)),
                ],
              ),
            ),
            if (m.requiresRx) StatusChip.warning('Rx'),
          ],
        ),
      ),
    );
  }
}