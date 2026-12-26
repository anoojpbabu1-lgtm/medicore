import 'package:material_ui/material_ui.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/app_footer.dart';
import '../widgets/product_card.dart';
import '../widgets/search_bar_widget.dart';

/// Complete Medicine Search & Filter experience matching Panel 5 on mobile
/// and expanding into a sidebar-filtered catalog on desktop.
class MedicinesScreen extends StatelessWidget {
  const MedicinesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = AppBreakpoints.isDesktop(width);
    final results = state.filteredMedicines;

    return SingleChildScrollView(
      child: Column(
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppBreakpoints.maxContentWidth,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isDesktop ? 24 : 16,
                  vertical: 18,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Search Medicines',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryText,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Search by medicine name, brand, manufacturer, or generic compound',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppColors.secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (!isDesktop)
                          OutlinedButton.icon(
                            onPressed: () => _openMobileFiltersSheet(context),
                            icon: const Icon(Icons.tune_rounded, size: 17),
                            label: const Text('Filters'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    MedicineSearchBar(
                      initialValue: state.searchQuery,
                      onChanged: (value) => state.setSearchQuery(value),
                      onSubmitted: (value) =>
                          state.setSearchQuery(value, recordRecent: true),
                      onFilterTap: isDesktop
                          ? null
                          : () => _openMobileFiltersSheet(context),
                    ),
                    const SizedBox(height: 12),

                    // Quick Filter Chips & Sort Bar
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          FilterChip(
                            label: const Text('In Stock'),
                            selected: state.inStockOnly,
                            onSelected: state.setInStockOnly,
                          ),
                          const SizedBox(width: 8),
                          FilterChip(
                            label: const Text('Prescription Only'),
                            selected: state.prescriptionOnlyFilter == true,
                            onSelected: (v) => state.setPrescriptionFilter(
                              v ? true : null,
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilterChip(
                            label: const Text('OTC Medicines'),
                            selected: state.prescriptionOnlyFilter == false,
                            onSelected: (v) => state.setPrescriptionFilter(
                              v ? false : null,
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilterChip(
                            label: const Text('Under ₹200'),
                            selected: state.maxPrice <= 200,
                            onSelected: (v) => state.setMaxPrice(v ? 200 : 600),
                          ),
                          const SizedBox(width: 8),
                          FilterChip(
                            label: const Text('Within 2 km'),
                            selected: state.maxDistanceKm <= 2.0,
                            onSelected: (v) =>
                                state.setMaxDistanceKm(v ? 2.0 : 5.0),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: AppColors.outline),
                            ),
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<MedicineSortOption>(
                                value: state.sortOption,
                                icon: const Icon(
                                  Icons.sort_rounded,
                                  size: 18,
                                  color: AppColors.primary,
                                ),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.primaryText,
                                ),
                                onChanged: (opt) {
                                  if (opt != null) state.setSortOption(opt);
                                },
                                items: [
                                  for (final opt in MedicineSortOption.values)
                                    DropdownMenuItem(
                                      value: opt,
                                      child: Text('Sort: ${opt.label}'),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (state.recentSearches.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text(
                            'Recent:',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.secondaryText,
                            ),
                          ),
                          for (final term in state.recentSearches)
                            ActionChip(
                              avatar: const Icon(
                                Icons.history_rounded,
                                size: 14,
                                color: AppColors.primary,
                              ),
                              label: Text(
                                term,
                                style: const TextStyle(fontSize: 12),
                              ),
                              onPressed: () => state.setSearchQuery(
                                term,
                                recordRecent: true,
                              ),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 18),

                    if (isDesktop)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(
                            width: 280,
                            child: _FilterPanel(),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            child: _ResultsArea(
                              resultsCount: results.length,
                              width: width - 325,
                            ),
                          ),
                        ],
                      )
                    else
                      _ResultsArea(resultsCount: results.length, width: width),
                  ],
                ),
              ),
            ),
          ),
          const AppFooter(),
        ],
      ),
    );
  }

  Future<void> _openMobileFiltersSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.78,
        maxChildSize: 0.92,
        minChildSize: 0.5,
        expand: false,
        builder: (context, scrollCtrl) {
          return SingleChildScrollView(
            controller: scrollCtrl,
            padding: const EdgeInsets.all(20),
            child: const _FilterPanel(isModal: true),
          );
        },
      ),
    );
  }
}

class _FilterPanel extends StatelessWidget {
  const _FilterPanel({this.isModal = false});

  final bool isModal;

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);

    return Container(
      padding: EdgeInsets.all(isModal ? 4 : 16),
      decoration: isModal
          ? null
          : BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.outline),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Filters',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryText,
                  ),
                ),
              ),
              TextButton(
                onPressed: state.resetAllFilters,
                child: const Text('Reset'),
              ),
            ],
          ),
          const Divider(),
          const SizedBox(height: 12),

          const Text(
            'Category',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: state.selectedCategoryId == null,
                onSelected: (_) => state.setCategoryFilter(null),
              ),
              for (final cat in state.categories)
                ChoiceChip(
                  label: Text(cat.name),
                  selected: state.selectedCategoryId == cat.id,
                  onSelected: (_) => state.setCategoryFilter(
                    state.selectedCategoryId == cat.id ? null : cat.id,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

          const Text(
            'Brand',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String?>(
            initialValue: state.selectedBrand,
            isExpanded: true,
            decoration: const InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('All Brands', overflow: TextOverflow.ellipsis),
              ),
              for (final brand in state.availableBrands)
                DropdownMenuItem<String?>(
                  value: brand,
                  child: Text(brand, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: state.setBrandFilter,
          ),
          const SizedBox(height: 14),

          const Text(
            'Manufacturer',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String?>(
            initialValue: state.selectedManufacturer,
            isExpanded: true,
            decoration: const InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text(
                  'All Manufacturers',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              for (final mfg in state.availableManufacturers)
                DropdownMenuItem<String?>(
                  value: mfg,
                  child: Text(mfg, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: state.setManufacturerFilter,
          ),
          const SizedBox(height: 16),

          Row(
            children: [
              const Expanded(
                child: Text(
                  'Max Price',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryText,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '≤ ₹${state.maxPrice.round()}',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          Slider(
            value: state.maxPrice,
            min: 50,
            max: 600,
            divisions: 11,
            activeColor: AppColors.primary,
            onChanged: state.setMaxPrice,
          ),

          Row(
            children: [
              const Expanded(
                child: Text(
                  'Distance',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryText,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '≤ ${state.maxDistanceKm.toStringAsFixed(1)} km',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          Slider(
            value: state.maxDistanceKm,
            min: 1.0,
            max: 5.0,
            divisions: 8,
            activeColor: AppColors.primary,
            onChanged: state.setMaxDistanceKm,
          ),

          const Text(
            'Minimum Rating',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: [
              for (final rating in [0.0, 4.5, 4.8])
                ChoiceChip(
                  label: Text(rating == 0.0 ? 'Any' : '${rating.toStringAsFixed(1)}★+'),
                  selected: state.minRating == rating,
                  onSelected: (_) => state.setMinRating(rating),
                ),
            ],
          ),
          if (isModal) ...[
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Apply Filters'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ResultsArea extends StatelessWidget {
  const _ResultsArea({
    required this.resultsCount,
    required this.width,
  });

  final int resultsCount;
  final double width;

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final results = state.filteredMedicines;

    if (state.isSearchingSkeleton) {
      return const _SearchLoadingSkeleton();
    }

    if (results.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 44),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.outline),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: const BoxDecoration(
                color: AppColors.secondary,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.search_off_rounded,
                size: 40,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'No medicines match your search',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryText,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Try clearing some filters or searching by generic name (e.g. Paracetamol, Amoxicillin).',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                color: AppColors.secondaryText,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: state.resetAllFilters,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Reset All Filters'),
            ),
          ],
        ),
      );
    }

    final cols = width >= 920
        ? 3
        : width >= 540
            ? 2
            : 1;
    final compact = width < 540;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Showing $resultsCount ${resultsCount == 1 ? 'medicine' : 'medicines'} near you',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.secondaryText,
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: results.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: compact ? 270 : 304,
          ),
          itemBuilder: (context, idx) {
            return ProductCard(
              medicine: results[idx],
              compact: compact,
            );
          },
        ),
      ],
    );
  }
}

class _SearchLoadingSkeleton extends StatelessWidget {
  const _SearchLoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 6,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 250,
      ),
      itemBuilder: (context, idx) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 112,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              height: 14,
              width: 120,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              height: 11,
              width: 80,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
