import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../models/medicine.dart';
import '../widgets/status_chip.dart';
import 'home_widgets.dart';
import 'search_screen.dart';
import 'cart_screen.dart';

// Shell: holds the bottom navigation bar
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _index = 0;

  final _pages = const <Widget>[
    HomeTab(),
    Center(child: Text('Categories - build later')),
    Center(child: Text('24/7 Doctor - build later')),
    Center(child: Text('Orders - build later')),
    Center(child: Text('Profile - build later')),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: _pages[_index]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.grid_view_rounded), label: 'Categories'),
          NavigationDestination(icon: Icon(Icons.medical_services_outlined), label: '24/7 Doctor'),
          NavigationDestination(icon: Icon(Icons.receipt_long_outlined), label: 'Orders'),
          NavigationDestination(icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }
}

// The Home tab content
class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 1. Delivery location + icons
        Row(
          children: [
            const Icon(Icons.location_on, color: AppColors.primary, size: 18),
            const SizedBox(width: 6),
            const Expanded(
              child: Text(
                'Delivering to  420 Maple Ave',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
            IconButton(
              onPressed: () {},
              icon: const Icon(Icons.notifications_none),
            ),
            IconButton(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CartScreen()),
    );
  },
  icon: const Icon(Icons.shopping_bag_outlined),
),
          ],
        ),

        // 2. Greeting
        Text('Good morning, Maya', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 4),
        const Text(
          'Find medicines from verified pharmacies near you.',
          style: TextStyle(color: AppColors.textMuted, fontSize: 12),
        ),
        const SizedBox(height: 14),

        // 3. Search box (opens the Search screen)
        TextField(
          readOnly: true,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SearchScreen()),
            );
          },
          decoration: const InputDecoration(
            hintText: 'Search medicines, brands, or generics...',
            prefixIcon: Icon(Icons.search),
            suffixIcon: Icon(Icons.mic_none),
          ),
        ),
        const SizedBox(height: 16),

        // 4. Prescription banner
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.secondary,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const StatusChip(
                      label: 'Fast Rx Upload',
                      color: AppColors.primary,
                      background: Colors.white,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Have a prescription?',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Upload a photo or PDF for pharmacist verification in 10 mins.',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: 140,
                      child: ElevatedButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.upload_file, size: 18),
                        label: const Text('Upload Rx'),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 40),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.description_rounded, size: 64, color: AppColors.accent),
            ],
          ),
        ),

        // 5. Categories
        const SectionTitle(title: 'Categories', action: 'See all'),
        const Row(
          children: [
            CategoryTile(Icons.healing, 'Pain Relief'),
            CategoryTile(Icons.local_florist, 'Vitamins'),
            CategoryTile(Icons.air, 'Respiratory'),
          ],
        ),

        // 6. Popular medicines
        const SectionTitle(title: 'Popular Medicines', action: 'View all'),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: mockMedicines.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.92,
          ),
          itemBuilder: (context, i) => MedicineCard(mockMedicines[i]),
        ),

        // 7. Nearby pharmacies
        const SectionTitle(title: 'Nearby Pharmacies', action: 'Map view'),
        for (final p in mockOffers.take(2)) PharmacyTile(p),
      ],
    );
  }
}