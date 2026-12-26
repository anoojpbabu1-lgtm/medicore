import 'package:material_ui/material_ui.dart';
import '../data/sample_orders.dart';
import '../models/medicine.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import '../widgets/app_footer.dart';
import '../widgets/category_card.dart';
import '../widgets/medicine_artwork.dart';
import '../widgets/pharmacy_card.dart';
import '../widgets/product_card.dart';
import '../widgets/search_bar_widget.dart';

/// Responsive Home screen: Panel 4 mobile experience on phones,
/// expanding into full Medi Core customer landing page on tablet/desktop.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = AppBreakpoints.isDesktop(width);
    final horizontalPad = isDesktop ? 24.0 : 16.0;

    final popularMedicines = state.allMedicines
        .where((m) => m.isPopular)
        .toList();
    final featuredMedicines = state.allMedicines
        .where((m) => m.isFeatured)
        .take(4)
        .toList();
    final recentlyViewed = state.recentlyViewedMedicines;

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
                  horizontal: horizontalPad,
                  vertical: isDesktop ? 24 : 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isDesktop)
                      _DesktopHeroSection(state: state)
                    else
                      _MobileTopSection(state: state),
                    const SizedBox(height: 26),

                    // Categories Section
                    _SectionHeader(
                      title: 'Medicine Categories',
                      actionLabel: 'See all',
                      onAction: () => state.openMedicines(),
                    ),
                    const SizedBox(height: 12),
                    _CategoriesSection(isDesktop: isDesktop, width: width),
                    const SizedBox(height: 28),

                    // Popular Medicines Section
                    _SectionHeader(
                      title: 'Popular Medicines',
                      subtitle: 'Most ordered medicines with live pharmacy price comparison',
                      actionLabel: 'View all',
                      onAction: () => state.openMedicines(),
                    ),
                    const SizedBox(height: 12),
                    _MedicineResponsiveGrid(
                      medicines: popularMedicines,
                      width: width,
                    ),
                    const SizedBox(height: 28),

                    // Special Offers Section
                    const _SectionHeader(
                      title: 'Special Offers',
                      subtitle: 'Tap an offer to apply instant savings in your cart',
                    ),
                    const SizedBox(height: 12),
                    _SpecialOffersSection(width: width),
                    const SizedBox(height: 28),

                    // Nearby Pharmacies Section
                    _SectionHeader(
                      title: 'Nearby Pharmacies',
                      subtitle: 'Verified local chemists delivering to ${state.defaultAddress.shortLine}',
                      actionLabel: 'Compare all',
                      onAction: () => state.openPharmacyComparison(),
                    ),
                    const SizedBox(height: 12),
                    _NearbyPharmaciesGrid(width: width),
                    const SizedBox(height: 28),

                    // Featured Medicines Section
                    _SectionHeader(
                      title: 'Featured Essentials',
                      actionLabel: 'Shop all',
                      onAction: () => state.openMedicines(),
                    ),
                    const SizedBox(height: 12),
                    _MedicineResponsiveGrid(
                      medicines: featuredMedicines,
                      width: width,
                    ),

                    if (recentlyViewed.isNotEmpty) ...[
                      const SizedBox(height: 28),
                      const _SectionHeader(
                        title: 'Recently Viewed Medicines',
                        subtitle: 'Quickly pick up where you left off',
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 272,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: recentlyViewed.length,
                          separatorBuilder: (context, index) =>
                              const SizedBox(width: 12),
                          itemBuilder: (context, idx) {
                            return SizedBox(
                              width: 196,
                              child: ProductCard(
                                medicine: recentlyViewed[idx],
                                compact: true,
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                    const SizedBox(height: 32),

                    // How Medi Core Works
                    _HowItWorksSection(width: width),
                    const SizedBox(height: 28),

                    // Why Choose Medi Core
                    _WhyChooseUsSection(width: width),
                    const SizedBox(height: 28),

                    // Customer Testimonials
                    _TestimonialsSection(width: width),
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
}

class _MobileTopSection extends StatelessWidget {
  const _MobileTopSection({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final greetingName =
        state.isSignedIn ? state.userProfile.firstName : 'Guest';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Good morning, $greetingName',
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            color: AppColors.primaryText,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Your Health, Delivered to Your Doorstep.',
          style: TextStyle(
            fontSize: 13.5,
            color: AppColors.secondaryText,
          ),
        ),
        const SizedBox(height: 14),
        MedicineSearchBar(
          onSubmitted: (q) => state.openMedicines(initialQuery: q),
          onFilterTap: () => state.openMedicines(),
        ),
        const SizedBox(height: 16),
        // Prescription Upload Banner Card (matches Panel 4)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFF3EEFF), Color(0xFFE7DDFD)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.outlineStrong),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Quick Rx Order',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Have a prescription?',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Upload a photo or PDF to compare verified pharmacies.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.secondaryText,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          onPressed: state.openPrescriptionUpload,
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            minimumSize: const Size(0, 38),
                          ),
                          icon: const Icon(Icons.upload_file_rounded, size: 17),
                          label: const Text('Upload Rx'),
                        ),
                        OutlinedButton(
                          onPressed: () => state.openMedicines(),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            minimumSize: const Size(0, 38),
                          ),
                          child: const Text('Shop Medicines'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 68,
                height: 82,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: AppColors.cardShadow,
                ),
                child: const Icon(
                  Icons.document_scanner_rounded,
                  color: AppColors.primary,
                  size: 34,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DesktopHeroSection extends StatelessWidget {
  const _DesktopHeroSection({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFF2ECFF)],
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.outline),
        boxShadow: AppColors.softShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.secondary,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.bolt_rounded,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Express Delivery in ${state.defaultAddress.city} • Compare 6 Verified Pharmacies',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Your Health, Delivered to Your Doorstep.',
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    height: 1.14,
                    letterSpacing: -0.8,
                    color: AppColors.primaryText,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Search genuine medicines by brand or generic name, compare real-time prices across trusted neighborhood chemists, upload prescriptions safely, and track delivery in minutes.',
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: AppColors.secondaryText,
                  ),
                ),
                const SizedBox(height: 20),
                MedicineSearchBar(
                  onSubmitted: (q) => state.openMedicines(initialQuery: q),
                  onFilterTap: () => state.openMedicines(),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      onPressed: state.openPrescriptionUpload,
                      icon: const Icon(Icons.upload_file_rounded, size: 19),
                      label: const Text('Upload Prescription'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => state.openMedicines(),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.medication_rounded, size: 19),
                      label: const Text('Shop Medicines'),
                    ),
                    TextButton.icon(
                      onPressed: () => state.openPharmacyComparison(),
                      icon: const Icon(Icons.compare_arrows_rounded, size: 18),
                      label: const Text('Compare Prices'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 28),
          const Expanded(
            flex: 5,
            child: HeroHealthcareVisual(),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: AppColors.primaryText,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            child: Text(actionLabel!),
          ),
      ],
    );
  }
}

class _CategoriesSection extends StatelessWidget {
  const _CategoriesSection({
    required this.isDesktop,
    required this.width,
  });

  final bool isDesktop;
  final double width;

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final categories = state.categories;

    if (!isDesktop) {
      return SizedBox(
        height: 112,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: categories.length,
          separatorBuilder: (context, index) => const SizedBox(width: 10),
          itemBuilder: (context, index) {
            final cat = categories[index];
            return SizedBox(
              width: 106,
              child: CategoryCard(
                category: cat,
                compact: true,
                onTap: () => state.openMedicines(categoryId: cat.id),
              ),
            );
          },
        ),
      );
    }

    final cols = width >= 1120 ? 6 : 3;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: categories.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cols,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        childAspectRatio: 1.18,
      ),
      itemBuilder: (context, index) {
        final cat = categories[index];
        return CategoryCard(
          category: cat,
          onTap: () => state.openMedicines(categoryId: cat.id),
        );
      },
    );
  }
}

class _MedicineResponsiveGrid extends StatelessWidget {
  const _MedicineResponsiveGrid({
    required this.medicines,
    required this.width,
  });

  final List<Medicine> medicines;
  final double width;

  @override
  Widget build(BuildContext context) {
    final cols = width >= 1140
        ? 4
        : width >= 780
            ? 3
            : 2;
    final compact = width < 640;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: medicines.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cols,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: compact ? 270 : 304,
      ),
      itemBuilder: (context, index) {
        return ProductCard(
          medicine: medicines[index],
          compact: compact,
        );
      },
    );
  }
}

class _SpecialOffersSection extends StatelessWidget {
  const _SpecialOffersSection({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final cols = width >= 900 ? 3 : 1;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: samplePromoOffers.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cols,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 146,
      ),
      itemBuilder: (context, idx) {
        final offer = samplePromoOffers[idx];
        final isApplied = state.appliedPromoCode == offer.code;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: idx == 0
                  ? const [Color(0xFF4B1B91), Color(0xFF6B36C4)]
                  : idx == 1
                      ? const [Color(0xFF167B62), Color(0xFF16B889)]
                      : const [Color(0xFF6833C9), Color(0xFF8955F6)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: AppColors.cardShadow,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'CODE: ${offer.code}',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      offer.title,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      offer.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: () {
                  if (state.cartItems.isEmpty) {
                    state.showToast('Add medicines to cart to apply ${offer.code}.');
                    state.openMedicines();
                  } else {
                    state.applyPromoCode(offer.code);
                  }
                },
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
                child: Text(
                  isApplied ? 'Applied' : 'Apply',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NearbyPharmaciesGrid extends StatelessWidget {
  const _NearbyPharmaciesGrid({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final cols = width >= 1120
        ? 3
        : width >= 720
            ? 2
            : 1;
    final visible = state.pharmacies.take(cols == 1 ? 3 : 6).toList();

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: visible.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cols,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 132,
      ),
      itemBuilder: (context, idx) {
        final pharmacy = visible[idx];
        return PharmacyCard(
          pharmacy: pharmacy,
          onTap: () => state.openPharmacyComparison(pharmacyId: pharmacy.id),
        );
      },
    );
  }
}

class _HowItWorksSection extends StatelessWidget {
  const _HowItWorksSection({required this.width});

  final double width;

  static const _steps = [
    (
      icon: Icons.search_rounded,
      title: '1. Search or Upload Rx',
      body: 'Look up any medicine by brand or generic name, or upload a prescription image/PDF.',
    ),
    (
      icon: Icons.compare_arrows_rounded,
      title: '2. Compare Pharmacies',
      body: 'View transparent prices, stock availability, and delivery ETAs from local chemists.',
    ),
    (
      icon: Icons.verified_user_rounded,
      title: '3. Pharmacist Verification',
      body: 'Licensed pharmacists review Rx orders and pack tamper-proof genuine medicines.',
    ),
    (
      icon: Icons.local_shipping_rounded,
      title: '4. Fast Doorstep Delivery',
      body: 'Track every stage live from confirmation to doorstep arrival in 15-30 mins.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final cols = width >= 1020
        ? 4
        : width >= 640
            ? 2
            : 1;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'How Medi Core Works',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 14),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _steps.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              mainAxisExtent: 146,
            ),
            itemBuilder: (context, idx) {
              final step = _steps[idx];
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.secondary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(step.icon, color: AppColors.primary, size: 20),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      step.title,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: Text(
                        step.body,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _WhyChooseUsSection extends StatelessWidget {
  const _WhyChooseUsSection({required this.width});

  final double width;

  static const _pillars = [
    (
      icon: Icons.verified_rounded,
      color: AppColors.success,
      bg: AppColors.successContainer,
      title: '100% Verified Pharmacies',
      desc: 'Every partner pharmacy is licensed and audited for genuine batch sourcing.',
    ),
    (
      icon: Icons.savings_rounded,
      color: AppColors.primary,
      bg: AppColors.secondary,
      title: 'Real-Time Price Comparison',
      desc: 'Never overpay—compare medicine prices across nearby chemists in one tap.',
    ),
    (
      icon: Icons.schedule_rounded,
      color: AppColors.accent,
      bg: AppColors.surfaceContainer,
      title: '15-30 Min Local Dispatch',
      desc: 'Fulfilled directly from your neighborhood so urgent prescriptions arrive fast.',
    ),
    (
      icon: Icons.lock_outline_rounded,
      color: AppColors.info,
      bg: AppColors.infoContainer,
      title: 'Private & Safe Rx Handling',
      desc: 'Digital prescriptions are encrypted and reviewed solely by licensed pharmacists.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final cols = width >= 1020
        ? 4
        : width >= 640
            ? 2
            : 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Why Choose Medi Core?',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: AppColors.primaryText,
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _pillars.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 124,
          ),
          itemBuilder: (context, idx) {
            final item = _pillars[idx];
            return Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.outline),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: item.bg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(item.icon, color: item.color, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primaryText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Expanded(
                          child: Text(
                            item.desc,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _TestimonialsSection extends StatelessWidget {
  const _TestimonialsSection({required this.width});

  final double width;

  @override
  Widget build(BuildContext context) {
    final cols = width >= 900 ? 3 : 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Trusted by Customers Nearby',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
            color: AppColors.primaryText,
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: sampleTestimonials.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 158,
          ),
          itemBuilder: (context, idx) {
            final t = sampleTestimonials[idx];
            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.outline),
                boxShadow: AppColors.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      for (var i = 0; i < 5; i++)
                        const Icon(
                          Icons.star_rounded,
                          size: 16,
                          color: AppColors.warning,
                        ),
                      const Spacer(),
                      Text(
                        t.rating.toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Text(
                      '"${t.quote}"',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        color: AppColors.primaryText,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${t.name} • ${t.neighborhood}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  Text(
                    t.orderTag,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
