import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import '../data/sample_categories.dart';
import '../data/sample_medicines.dart';
import '../data/sample_orders.dart';
import '../data/sample_pharmacies.dart';
import '../models/cart_item.dart';
import '../models/category.dart';
import '../models/medicine.dart';
import '../models/order.dart';
import '../models/pharmacy.dart';
import '../models/prescription.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';

/// Top-level customer sections in navigation.
enum AppSection {
  home,
  medicines,
  pharmacies,
  orders,
  profile,
}

/// Secondary customer routes pushed on top of sections.
enum SecondaryPageType {
  medicineDetails,
  prescription,
  cart,
  checkout,
  orderTracking,
  auth,
}

/// Lightweight route entry supporting cross-platform back navigation.
class AppRouteEntry {
  const AppRouteEntry({
    required this.section,
    this.secondaryPage,
    this.medicineId,
    this.pharmacyId,
    this.orderId,
    this.authStartInRegister = false,
  });

  final AppSection section;
  final SecondaryPageType? secondaryPage;
  final String? medicineId;
  final String? pharmacyId;
  final String? orderId;
  final bool authStartInRegister;

  bool get isRoot => secondaryPage == null;
}

/// Sort modes for the Medicine Search & Catalog page.
enum MedicineSortOption {
  popularity,
  priceLowToHigh,
  priceHighToLow,
  rating,
  nearestPharmacy,
}

extension MedicineSortOptionX on MedicineSortOption {
  String get label => switch (this) {
    MedicineSortOption.popularity => 'Popularity',
    MedicineSortOption.priceLowToHigh => 'Price: Low to High',
    MedicineSortOption.priceHighToLow => 'Price: High to Low',
    MedicineSortOption.rating => 'Highest Rated',
    MedicineSortOption.nearestPharmacy => 'Nearest Pharmacy',
  };
}

/// Result returned when attempting to add an item to the single-pharmacy cart.
enum AddToCartResult {
  added,
  pharmacyConflict,
  outOfStock,
}

/// Central reactive state for the Medi Core customer prototype.
class AppState extends ChangeNotifier {
  AppState() {
    _routeStack = [const AppRouteEntry(section: AppSection.home)];
    final user = AuthService.instance.currentUser;
    if (user != null) {
      _isSignedIn = true;
      _userProfile = UserProfile(
        id: user.uid,
        fullName: AuthService.instance.fallbackDisplayName,
        email: user.email ?? '',
        phone: '',
        memberSince: 'Member since Dec 2026',
      );
      _syncFirebaseProfile(user);
      _listenToFirebaseOrders(user.uid);
      _listenToFirebaseNotifications(user.uid);
      _listenToFirebasePharmacies();
    } else {
      _isSignedIn = false;
    }
  }

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _ordersSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _notifSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _pharmaciesSub;
  final List<Pharmacy> _livePharmacies = [];

  void _listenToFirebasePharmacies() {
    _pharmaciesSub?.cancel();
    _pharmaciesSub = FirebaseFirestore.instance
        .collection('users')
        .where('role', isEqualTo: 'pharmacy')
        .where('approvalStatus', isEqualTo: 'approved')
        .snapshots()
        .listen((snap) {
      final list = snap.docs.where((d) => d.data()['blocked'] != true).map((d) {
        final data = d.data();
        return Pharmacy(
          id: d.id,
          name: (data['name'] as String?)?.trim().isNotEmpty == true
              ? (data['name'] as String).trim()
              : 'Medi Core Pharmacy',
          address: (data['address'] as String?)?.trim().isNotEmpty == true
              ? (data['address'] as String).trim()
              : 'Verified Partner Pharmacy',
          distanceKm: 1.2,
          rating: ((data['rating'] as num?) ?? 4.8).toDouble(),
          reviewCount: (data['reviewCount'] as int?) ?? 120,
          deliveryMinutesMin: 15,
          deliveryMinutesMax: 25,
          deliveryFee: 19,
          freeDeliveryThreshold: 299,
          isOpen: data['isStoreOpen'] != false,
          openHours: data['isStoreOpen'] == false ? 'Currently Closed' : 'Open Now',
          verified: true,
          phone: (data['phone'] as String?) ?? '',
          badgeColor: const Color(0xFF5E179B),
          tagline: 'Verified Medi Core Partner Pharmacy',
        );
      }).toList();
      _livePharmacies
        ..clear()
        ..addAll(list);
      if (_livePharmacies.isNotEmpty &&
          !_livePharmacies.any((p) => p.id == _selectedCartPharmacyId) &&
          _selectedCartPharmacyId == 'careplus') {
        _selectedCartPharmacyId = _livePharmacies.first.id;
      }
      notifyListeners();
    });
  }

  void _listenToFirebaseNotifications(String uid) {
    _notifSub?.cancel();
    _notifSub = FirebaseFirestore.instance
        .collection('notifications')
        .where('recipientUid', isEqualTo: uid)
        .snapshots()
        .listen((snap) {
      final liveNotifs = snap.docs.map((doc) {
        final d = doc.data();
        return AppNotification(
          id: doc.id,
          title: (d['title'] as String?) ?? 'Medi Core Update',
          body: (d['body'] as String?) ?? '',
          timeAgo: 'Live',
          isRead: d['isRead'] == true,
          category: (d['type'] as String?) ?? 'order',
          relatedOrderId: d['orderId'] as String?,
        );
      }).toList();
      if (liveNotifs.isNotEmpty) {
        final liveIds = liveNotifs.map((n) => n.id).toSet();
        final existing =
            _notifications.where((n) => !liveIds.contains(n.id)).toList();
        _notifications
          ..clear()
          ..addAll(liveNotifs)
          ..addAll(existing);
        notifyListeners();
      }
    });
  }

  void _listenToFirebaseOrders(String uid) {
    _ordersSub?.cancel();
    _ordersSub = FirebaseFirestore.instance
        .collection('orders')
        .where('customerUid', isEqualTo: uid)
        .snapshots()
        .listen((snap) {
      final liveOrders = snap.docs.map(_orderFromDoc).toList()
        ..sort((a, b) => b.id.compareTo(a.id));
      final liveIds = liveOrders.map((o) => o.id).toSet();
      _orders
        ..clear()
        ..addAll(liveOrders)
        ..addAll(initialOrders.where((o) => !liveIds.contains(o.id)));
      notifyListeners();
    });
  }

  CustomerOrder _orderFromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final rawItems = (d['items'] as List<dynamic>?) ?? [];
    final items = rawItems.map((raw) {
      final m = Map<String, dynamic>.from(raw as Map);
      final vIdx = (m['visualTypeIndex'] as int?) ?? 0;
      final visualType = MedicineVisualType
          .values[vIdx.clamp(0, MedicineVisualType.values.length - 1)];
      return OrderLineItem(
        medicineId: (m['medicineId'] as String?) ?? '',
        medicineName: (m['medicineName'] as String?) ?? '',
        strength: (m['strength'] as String?) ?? '',
        unitPrice: ((m['unitPrice'] as num?) ?? 0).toDouble(),
        quantity: (m['quantity'] as int?) ?? 1,
        visualType: visualType,
        accentColor: Color((m['accentColor'] as int?) ?? 0xFF5D32C9),
      );
    }).toList();

    final pIdx = (d['paymentMethodIndex'] as int?) ?? 0;
    final paymentMethod =
        PaymentMethod.values[pIdx.clamp(0, PaymentMethod.values.length - 1)];
    final sIdx = (d['stageIndex'] as int?) ?? 0;
    final stage = OrderStage.values[sIdx.clamp(0, OrderStage.values.length - 1)];

    return CustomerOrder(
      id: (d['id'] as String?) ?? doc.id,
      pharmacyId: (d['pharmacyId'] as String?) ?? 'careplus',
      pharmacyName: (d['pharmacyName'] as String?) ?? 'Medi Core Pharmacy',
      pharmacyAddress: (d['pharmacyAddress'] as String?) ?? '',
      pharmacyPhone: (d['pharmacyPhone'] as String?) ?? '',
      items: items,
      subtotal: ((d['subtotal'] as num?) ?? 0).toDouble(),
      deliveryFee: ((d['deliveryFee'] as num?) ?? 0).toDouble(),
      discount: ((d['discount'] as num?) ?? 0).toDouble(),
      total: ((d['total'] as num?) ?? 0).toDouble(),
      paymentMethod: paymentMethod,
      paymentStatus: (d['paymentStatus'] as String?) ?? 'Paid',
      deliveryAddress: (d['deliveryAddress'] as String?) ?? '',
      customerName: (d['customerName'] as String?) ?? '',
      customerPhone: (d['customerPhone'] as String?) ?? '',
      placedAt: (d['placedAtLabel'] as String?) ?? 'Just now',
      estimatedDeliveryLabel:
          (d['estimatedDeliveryLabel'] as String?) ?? '20-25 mins',
      currentStage: stage,
      attachedPrescriptionId: d['attachedPrescriptionId'] as String?,
      deliveryPartnerName:
          (d['deliveryPartnerName'] as String?) ?? 'Unassigned',
      deliveryPartnerPhone:
          (d['deliveryPartnerPhone'] as String?) ?? '+91 98450 22190',
      deliveryPartnerLat: (d['deliveryPartnerLat'] as num?)?.toDouble(),
      deliveryPartnerLng: (d['deliveryPartnerLng'] as num?)?.toDouble(),
      rxStatus: d['rxStatus'] as String?,
      handoverOtp: d['handoverOtp'] as String?,
      deliveryOtp: d['deliveryOtp'] as String?,
      liveStatus: d['status'] as String?,
      declineReason: d['declineReason'] as String?,
    );
  }

  Future<void> _syncFirebaseProfile(User user) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (!doc.exists) return;
      final data = doc.data()!;
      final fsName = (data['name'] as String?)?.trim();
      final fsPhone = (data['phone'] as String?)?.trim();
      final fsEmail = (data['email'] as String?)?.trim();
      _userProfile = _userProfile.copyWith(
        fullName: (fsName != null && fsName.isNotEmpty)
            ? fsName
            : AuthService.instance.fallbackDisplayName,
        phone: fsPhone ?? _userProfile.phone,
        email: (fsEmail != null && fsEmail.isNotEmpty)
            ? fsEmail
            : (user.email ?? _userProfile.email),
      );
      notifyListeners();
    } catch (_) {
      // Keep fallback profile if offline or Firestore unavailable.
    }
  }

  // Splash
  bool _showSplash = true;
  bool get showSplash => _showSplash;

  void dismissSplash() {
    if (!_showSplash) return;
    _showSplash = false;
    notifyListeners();
  }

  // Navigation stack
  late List<AppRouteEntry> _routeStack;

  AppRouteEntry get currentRoute => _routeStack.last;
  AppSection get currentSection => currentRoute.section;
  bool get canPop => _routeStack.length > 1;

  bool _hasSelectedMedicine = false;
  bool get hasSelectedMedicine =>
      _hasSelectedMedicine || _cartItems.isNotEmpty;

  void selectSection(AppSection section, {String? categoryId, String? pharmacyId}) {
    if (section == AppSection.pharmacies && !hasSelectedMedicine) {
      showToast('Select a medicine first before choosing a pharmacy.');
      openMedicines(categoryId: categoryId);
      return;
    }
    if (categoryId != null) {
      _selectedCategoryId = categoryId;
    }
    if (pharmacyId != null) {
      _focusedPharmacyId = pharmacyId;
    }
    _routeStack = [AppRouteEntry(section: section, pharmacyId: pharmacyId)];
    notifyListeners();
  }

  void openMedicines({String? categoryId, String? initialQuery}) {
    if (categoryId != null) {
      _selectedCategoryId = categoryId;
    }
    if (initialQuery != null) {
      setSearchQuery(initialQuery, recordRecent: initialQuery.trim().isNotEmpty);
    }
    _routeStack = [const AppRouteEntry(section: AppSection.medicines)];
    notifyListeners();
  }

  void openPharmacyComparison({String? medicineId, String? pharmacyId}) {
    if (medicineId != null) {
      _hasSelectedMedicine = true;
      _comparisonMedicineId = medicineId;
    } else if (!hasSelectedMedicine) {
      showToast('Select a medicine first before choosing a pharmacy.');
      openMedicines();
      return;
    }
    if (pharmacyId != null) {
      _focusedPharmacyId = pharmacyId;
    }
    _routeStack = [
      AppRouteEntry(
        section: AppSection.pharmacies,
        medicineId: medicineId,
        pharmacyId: pharmacyId,
      ),
    ];
    notifyListeners();
  }

  void openMedicineDetails(String medicineId) {
    _hasSelectedMedicine = true;
    _comparisonMedicineId = medicineId;
    _recordRecentlyViewed(medicineId);
    _routeStack.add(
      AppRouteEntry(
        section: currentSection,
        secondaryPage: SecondaryPageType.medicineDetails,
        medicineId: medicineId,
      ),
    );
    notifyListeners();
  }

  void openPrescriptionUpload() {
    _routeStack.add(
      AppRouteEntry(
        section: currentSection,
        secondaryPage: SecondaryPageType.prescription,
      ),
    );
    notifyListeners();
  }

  void openCart() {
    if (currentRoute.secondaryPage == SecondaryPageType.cart) return;
    _routeStack.add(
      AppRouteEntry(
        section: currentSection,
        secondaryPage: SecondaryPageType.cart,
      ),
    );
    notifyListeners();
  }

  void openCheckout() {
    _routeStack.add(
      AppRouteEntry(
        section: currentSection,
        secondaryPage: SecondaryPageType.checkout,
      ),
    );
    notifyListeners();
  }

  void openOrderTracking(String orderId) {
    _routeStack.add(
      AppRouteEntry(
        section: AppSection.orders,
        secondaryPage: SecondaryPageType.orderTracking,
        orderId: orderId,
      ),
    );
    notifyListeners();
  }

  void openAuth({bool startInRegister = false}) {
    _routeStack.add(
      AppRouteEntry(
        section: currentSection,
        secondaryPage: SecondaryPageType.auth,
        authStartInRegister: startInRegister,
      ),
    );
    notifyListeners();
  }

  bool popRoute() {
    if (_routeStack.length <= 1) return false;
    _routeStack.removeLast();
    notifyListeners();
    return true;
  }

  // Toast feedback stream (read by AppShell overlay)
  String? _toastMessage;
  bool _toastIsError = false;
  int _toastCounter = 0;

  String? get toastMessage => _toastMessage;
  bool get toastIsError => _toastIsError;
  int get toastCounter => _toastCounter;

  void showToast(String message, {bool isError = false}) {
    _toastMessage = message;
    _toastIsError = isError;
    _toastCounter++;
    notifyListeners();
  }

  void clearToast(int id) {
    if (_toastCounter == id) {
      _toastMessage = null;
      notifyListeners();
    }
  }

  // Catalog accessors
  List<MedicineCategory> get categories => sampleCategories;
  List<Pharmacy> get pharmacies {
    if (_livePharmacies.isEmpty) return samplePharmacies;
    final liveNames =
        _livePharmacies.map((p) => p.name.trim().toLowerCase()).toSet();
    return [
      ..._livePharmacies,
      ...samplePharmacies
          .where((p) => !liveNames.contains(p.name.trim().toLowerCase())),
    ];
  }

  /// Looks up a pharmacy by ID across live Firebase pharmacies and sample fallbacks.
  Pharmacy pharmacyById(String id) {
    final pool = pharmacies;
    return pool.firstWhere(
      (p) => p.id == id,
      orElse: () => pool.first,
    );
  }

  /// Returns all offers for [medicine], including live Firebase-registered pharmacies.
  List<PharmacyOffer> offersForMedicine(Medicine medicine) {
    final existingIds = medicine.offers.map((o) => o.pharmacyId).toSet();
    final baseOffer = medicine.bestOffer;
    final liveOffers = _livePharmacies
        .where((p) => !existingIds.contains(p.id) && p.isOpen)
        .map(
          (p) => PharmacyOffer(
            pharmacyId: p.id,
            price: baseOffer.price,
            mrp: baseOffer.mrp,
            inStock: true,
            stockCount: baseOffer.stockCount,
            deliveryMinutes: p.deliveryMinutesMin,
          ),
        )
        .toList();
    return [...liveOffers, ...medicine.offers];
  }
  List<Medicine> get allMedicines => sampleMedicines;

  Medicine medicineById(String id) => sampleMedicines.firstWhere(
    (m) => m.id == id,
    orElse: () => sampleMedicines.first,
  );

  // Search & Filter state
  String _searchQuery = '';
  String? _selectedCategoryId;
  String? _selectedBrand;
  String? _selectedManufacturer;
  double _maxPrice = 600;
  double _maxDistanceKm = 5.0;
  double _minRating = 0;
  bool _inStockOnly = false;
  bool? _prescriptionOnlyFilter; // null=all, true=Rx, false=OTC
  MedicineSortOption _sortOption = MedicineSortOption.popularity;
  bool _isSearchingSkeleton = false;

  final List<String> _recentSearches = [
    'Amoxicillin 500 mg',
    'Augmentin 625 Duo',
    'Paracetamol 500 mg',
  ];

  String get searchQuery => _searchQuery;
  String? get selectedCategoryId => _selectedCategoryId;
  String? get selectedBrand => _selectedBrand;
  String? get selectedManufacturer => _selectedManufacturer;
  double get maxPrice => _maxPrice;
  double get maxDistanceKm => _maxDistanceKm;
  double get minRating => _minRating;
  bool get inStockOnly => _inStockOnly;
  bool? get prescriptionOnlyFilter => _prescriptionOnlyFilter;
  MedicineSortOption get sortOption => _sortOption;
  bool get isSearchingSkeleton => _isSearchingSkeleton;
  List<String> get recentSearches => List.unmodifiable(_recentSearches);

  List<String> get availableBrands {
    final set = <String>{for (final m in sampleMedicines) m.brand};
    final list = set.toList()..sort();
    return list;
  }

  List<String> get availableManufacturers {
    final set = <String>{for (final m in sampleMedicines) m.manufacturer};
    final list = set.toList()..sort();
    return list;
  }

  void setSearchQuery(String value, {bool recordRecent = false}) {
    _searchQuery = value;
    if (recordRecent) {
      final trimmed = value.trim();
      if (trimmed.isNotEmpty) {
        _recentSearches.removeWhere(
          (item) => item.toLowerCase() == trimmed.toLowerCase(),
        );
        _recentSearches.insert(0, trimmed);
        if (_recentSearches.length > 6) {
          _recentSearches.removeLast();
        }
      }
    }
    notifyListeners();
  }

  void clearRecentSearches() {
    _recentSearches.clear();
    notifyListeners();
  }

  void setCategoryFilter(String? categoryId) {
    _selectedCategoryId = categoryId;
    notifyListeners();
  }

  void setBrandFilter(String? brand) {
    _selectedBrand = brand;
    notifyListeners();
  }

  void setManufacturerFilter(String? manufacturer) {
    _selectedManufacturer = manufacturer;
    notifyListeners();
  }

  void setMaxPrice(double price) {
    _maxPrice = price;
    notifyListeners();
  }

  void setMaxDistanceKm(double km) {
    _maxDistanceKm = km;
    notifyListeners();
  }

  void setMinRating(double rating) {
    _minRating = rating;
    notifyListeners();
  }

  void setInStockOnly(bool value) {
    _inStockOnly = value;
    notifyListeners();
  }

  void setPrescriptionFilter(bool? value) {
    _prescriptionOnlyFilter = value;
    notifyListeners();
  }

  void setSortOption(MedicineSortOption option) {
    _sortOption = option;
    notifyListeners();
  }

  Future<void> resetAllFilters() async {
    _isSearchingSkeleton = true;
    notifyListeners();
    _searchQuery = '';
    _selectedCategoryId = null;
    _selectedBrand = null;
    _selectedManufacturer = null;
    _maxPrice = 600;
    _maxDistanceKm = 5.0;
    _minRating = 0;
    _inStockOnly = false;
    _prescriptionOnlyFilter = null;
    _sortOption = MedicineSortOption.popularity;
    await Future<void>.delayed(const Duration(milliseconds: 220));
    _isSearchingSkeleton = false;
    notifyListeners();
  }

  List<String> searchSuggestions(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return _recentSearches;
    final matches = <String>{};
    for (final m in sampleMedicines) {
      if (m.name.toLowerCase().contains(q) ||
          m.brand.toLowerCase().contains(q) ||
          m.genericName.toLowerCase().contains(q) ||
          m.manufacturer.toLowerCase().contains(q)) {
        matches.add(m.name);
      }
    }
    return matches.take(6).toList();
  }

  double _nearestPharmacyDistanceForMedicine(Medicine m) {
    double best = 999;
    for (final offer in m.offers) {
      if (!offer.inStock) continue;
      final pharmacy = pharmacyById(offer.pharmacyId);
      if (pharmacy.distanceKm < best) {
        best = pharmacy.distanceKm;
      }
    }
    return best;
  }

  List<Medicine> get filteredMedicines {
    final q = _searchQuery.trim().toLowerCase();
    final results = sampleMedicines.where((m) {
      if (q.isNotEmpty) {
        final matchesText =
            m.name.toLowerCase().contains(q) ||
            m.brand.toLowerCase().contains(q) ||
            m.manufacturer.toLowerCase().contains(q) ||
            m.genericName.toLowerCase().contains(q) ||
            m.strength.toLowerCase().contains(q);
        if (!matchesText) return false;
      }
      if (_selectedCategoryId != null && m.categoryId != _selectedCategoryId) {
        return false;
      }
      if (_selectedBrand != null && m.brand != _selectedBrand) {
        return false;
      }
      if (_selectedManufacturer != null &&
          m.manufacturer != _selectedManufacturer) {
        return false;
      }
      if (m.lowestPrice > _maxPrice) return false;
      if (m.rating < _minRating) return false;
      if (_inStockOnly && !m.hasAnyStock) return false;
      if (_prescriptionOnlyFilter != null &&
          m.prescriptionRequired != _prescriptionOnlyFilter) {
        return false;
      }
      final nearestDist = _nearestPharmacyDistanceForMedicine(m);
      if (nearestDist > _maxDistanceKm) return false;
      return true;
    }).toList();

    results.sort((a, b) {
      return switch (_sortOption) {
        MedicineSortOption.popularity =>
          b.popularityScore.compareTo(a.popularityScore),
        MedicineSortOption.priceLowToHigh =>
          a.lowestPrice.compareTo(b.lowestPrice),
        MedicineSortOption.priceHighToLow =>
          b.lowestPrice.compareTo(a.lowestPrice),
        MedicineSortOption.rating => b.rating.compareTo(a.rating),
        MedicineSortOption.nearestPharmacy => _nearestPharmacyDistanceForMedicine(
          a,
        ).compareTo(_nearestPharmacyDistanceForMedicine(b)),
      };
    });
    return results;
  }

  // Pharmacy comparison state
  String _comparisonMedicineId = 'paracetamol_500';
  String? _focusedPharmacyId;

  String get comparisonMedicineId => _comparisonMedicineId;
  String? get focusedPharmacyId => _focusedPharmacyId;

  void setComparisonMedicine(String medicineId) {
    _comparisonMedicineId = medicineId;
    notifyListeners();
  }

  void setFocusedPharmacy(String? pharmacyId) {
    _focusedPharmacyId = pharmacyId;
    notifyListeners();
  }

  // Wishlist & Recently viewed
  final Set<String> _wishlistIds = {'vitamin_d3', 'amoxicillin_500'};
  final List<String> _recentlyViewedIds = ['paracetamol_500', 'amoxicillin_500'];

  Set<String> get wishlistIds => Set.unmodifiable(_wishlistIds);

  bool isWishlisted(String medicineId) => _wishlistIds.contains(medicineId);

  void toggleWishlist(String medicineId) {
    final med = medicineById(medicineId);
    if (_wishlistIds.contains(medicineId)) {
      _wishlistIds.remove(medicineId);
      showToast('Removed ${med.name} from Wishlist');
    } else {
      _wishlistIds.add(medicineId);
      showToast('Saved ${med.name} to Wishlist');
    }
    notifyListeners();
  }

  List<Medicine> get recentlyViewedMedicines =>
      _recentlyViewedIds.map(medicineById).toList();

  void _recordRecentlyViewed(String medicineId) {
    _recentlyViewedIds.remove(medicineId);
    _recentlyViewedIds.insert(0, medicineId);
    if (_recentlyViewedIds.length > 6) {
      _recentlyViewedIds.removeLast();
    }
  }

  // Shopping Cart (single pharmacy per order)
  String _selectedCartPharmacyId = 'careplus';
  final List<CartItem> _cartItems = [
    CartItem(medicine: sampleMedicines[0], quantity: 1),
    CartItem(medicine: sampleMedicines[3], quantity: 1),
  ];
  String _appliedPromoCode = '';

  String get selectedCartPharmacyId => _selectedCartPharmacyId;
  Pharmacy get selectedCartPharmacy => pharmacyById(_selectedCartPharmacyId);
  List<CartItem> get cartItems => List.unmodifiable(_cartItems);
  String get appliedPromoCode => _appliedPromoCode;

  int get cartItemCount =>
      _cartItems.fold<int>(0, (sum, item) => sum + item.quantity);

  bool get cartRequiresPrescription =>
      _cartItems.any((item) => item.medicine.prescriptionRequired);

  double unitPriceForCartItem(Medicine medicine) {
    final offer = medicine.offerForPharmacy(_selectedCartPharmacyId);
    if (offer != null && offer.inStock) return offer.price;
    return medicine.lowestPrice;
  }

  double get cartSubtotal {
    return _cartItems.fold<double>(
      0,
      (sum, item) => sum + (unitPriceForCartItem(item.medicine) * item.quantity),
    );
  }

  double get cartDeliveryFee {
    if (_cartItems.isEmpty) return 0;
    if (_appliedPromoCode == 'FREEDEL') return 0;
    final pharmacy = selectedCartPharmacy;
    if (cartSubtotal >= pharmacy.freeDeliveryThreshold) return 0;
    return pharmacy.deliveryFee;
  }

  double get cartDiscount {
    if (_cartItems.isEmpty) return 0;
    if (_appliedPromoCode == 'MEDI20') {
      final raw = cartSubtotal * 0.20;
      return raw > 150 ? 150 : raw.roundToDouble();
    }
    if (_appliedPromoCode == 'CARE10' && cartSubtotal >= 150) {
      return (cartSubtotal * 0.10).roundToDouble();
    }
    return 0;
  }

  double get cartTotal {
    final total = cartSubtotal + cartDeliveryFee - cartDiscount;
    return total < 0 ? 0 : total;
  }

  bool applyPromoCode(String code) {
    final normalized = code.trim().toUpperCase();
    if (normalized.isEmpty) {
      _appliedPromoCode = '';
      notifyListeners();
      return false;
    }
    final valid = samplePromoOffers.any((p) => p.code == normalized);
    if (!valid) {
      showToast('Invalid promo code "$normalized". Try MEDI20 or FREEDEL.', isError: true);
      return false;
    }
    if (normalized == 'CARE10' && cartSubtotal < 150) {
      showToast('Add ₹${(150 - cartSubtotal).round()} more to unlock CARE10.', isError: true);
      return false;
    }
    _appliedPromoCode = normalized;
    showToast('Promo code $normalized applied!');
    notifyListeners();
    return true;
  }

  void removePromoCode() {
    _appliedPromoCode = '';
    showToast('Promo code removed');
    notifyListeners();
  }

  /// Adds [medicine] from [pharmacyId]. Returns [AddToCartResult.pharmacyConflict]
  /// when the cart already contains items from a different pharmacy and
  /// [replacePharmacyOnConflict] is false.
  AddToCartResult addToCart(
    Medicine medicine, {
    String? pharmacyId,
    int quantity = 1,
    bool replacePharmacyOnConflict = false,
  }) {
    final targetPharmacyId = pharmacyId ?? medicine.bestOffer.pharmacyId;
    final offer = medicine.offerForPharmacy(targetPharmacyId);
    if (offer != null && !offer.inStock) {
      showToast('Currently out of stock at ${pharmacyById(targetPharmacyId).name}.', isError: true);
      return AddToCartResult.outOfStock;
    }

    if (_cartItems.isEmpty) {
      _selectedCartPharmacyId = targetPharmacyId;
    }
    final existingIdx = _cartItems.indexWhere(
      (item) => item.medicine.id == medicine.id,
    );
    if (existingIdx >= 0) {
      final current = _cartItems[existingIdx];
      _cartItems[existingIdx] = current.copyWith(
        quantity: (current.quantity + quantity).clamp(1, 20),
      );
    } else {
      _cartItems.add(CartItem(medicine: medicine, quantity: quantity.clamp(1, 20)));
    }

    showToast('Added ${medicine.name} to cart');
    notifyListeners();
    return AddToCartResult.added;
  }

  void switchCartPharmacy(String pharmacyId) {
    _selectedCartPharmacyId = pharmacyId;
    showToast('Switched cart pharmacy to ${pharmacyById(pharmacyId).name}');
    notifyListeners();
  }

  void updateCartQuantity(String medicineId, int newQuantity) {
    final idx = _cartItems.indexWhere((i) => i.medicine.id == medicineId);
    if (idx < 0) return;
    if (newQuantity <= 0) {
      final removed = _cartItems.removeAt(idx);
      showToast('Removed ${removed.medicine.name} from cart');
    } else {
      _cartItems[idx] = _cartItems[idx].copyWith(quantity: newQuantity.clamp(1, 20));
    }
    notifyListeners();
  }

  void removeFromCart(String medicineId) {
    final idx = _cartItems.indexWhere((i) => i.medicine.id == medicineId);
    if (idx < 0) return;
    final removed = _cartItems.removeAt(idx);
    showToast('Removed ${removed.medicine.name} from cart');
    notifyListeners();
  }

  void clearCart() {
    _cartItems.clear();
    _appliedPromoCode = '';
    notifyListeners();
  }

  // Prescriptions
  final List<PrescriptionRecord> _prescriptions = List<PrescriptionRecord>.from(
    initialPrescriptions,
  );
  String? _selectedPrescriptionIdForOrder = 'RX-4091';

  List<PrescriptionRecord> get prescriptions => List.unmodifiable(_prescriptions);
  String? get selectedPrescriptionIdForOrder => _selectedPrescriptionIdForOrder;

  void selectPrescriptionForOrder(String? rxId) {
    _selectedPrescriptionIdForOrder = rxId;
    notifyListeners();
  }

  Future<PrescriptionRecord> submitPrescription({
    required PrescriptionAttachment attachment,
    required String pharmacyId,
    required String customerNotes,
  }) async {
    final pharmacy = pharmacyById(pharmacyId);
    final newId = 'RX-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    final resolvedNotes =
        customerNotes.trim().isNotEmpty ? customerNotes.trim() : attachment.notes;
    final record = PrescriptionRecord(
      id: newId,
      attachment: PrescriptionAttachment(
        id: attachment.id,
        fileName: attachment.fileName,
        fileType: attachment.fileType,
        fileSizeLabel: attachment.fileSizeLabel,
        doctorName: attachment.doctorName,
        clinicName: attachment.clinicName,
        dateLabel: attachment.dateLabel,
        notes: resolvedNotes,
        suggestedMedicineIds: attachment.suggestedMedicineIds,
        previewAccentColor: attachment.previewAccentColor,
        imageDataUrl: attachment.imageDataUrl,
      ),
      uploadedAt: 'Just now',
      status: PrescriptionStatus.pendingVerification,
      pharmacyName: pharmacy.name,
      reviewerNote: 'Sent to ${pharmacy.name} pharmacist for review',
    );
    _prescriptions.insert(0, record);
    _selectedPrescriptionIdForOrder = record.id;

    final uid = AuthService.instance.currentUser?.uid;
    if (uid != null) {
      await FirebaseFirestore.instance.collection('prescriptions').doc(newId).set({
        'id': newId,
        'customerUid': uid,
        'customerName': _userProfile.fullName,
        'customerPhone': _userProfile.phone,
        'pharmacyId': pharmacy.id,
        'pharmacyName': pharmacy.name,
        'fileName': attachment.fileName,
        'fileType': attachment.fileType,
        'doctorName': attachment.doctorName,
        'notes': resolvedNotes,
        'rxImageUrl': attachment.imageDataUrl,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      await FirebaseFirestore.instance.collection('notifications').add({
        'recipientUid': pharmacy.id,
        'title': 'New Prescription $newId',
        'body': '${_userProfile.fullName} sent ${attachment.fileName} for verification.',
        'type': 'rx',
        'rxId': newId,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    _notifications.insert(
      0,
      AppNotification(
        id: 'notif_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Prescription $newId Submitted',
        body: '${pharmacy.name} received ${attachment.fileName} for verification.',
        timeAgo: 'Just now',
        isRead: false,
        category: 'rx',
      ),
    );
    showToast('Prescription $newId submitted to ${pharmacy.name}');
    notifyListeners();
    return record;
  }

  void simulateVerifyPrescription(String rxId) {
    final idx = _prescriptions.indexWhere((r) => r.id == rxId);
    if (idx < 0) return;
    _prescriptions[idx] = _prescriptions[idx].copyWith(
      status: PrescriptionStatus.verified,
      reviewerNote: 'Verified by licensed pharmacist • Ready to order',
    );
    showToast('Prescription $rxId verified!');
    notifyListeners();
  }

  // Orders & Order Tracking
  final List<CustomerOrder> _orders = List<CustomerOrder>.from(initialOrders);
  List<CustomerOrder> get orders => List.unmodifiable(_orders);

  CustomerOrder orderById(String id) => _orders.firstWhere(
    (o) => o.id == id,
    orElse: () => _orders.first,
  );

  Future<CustomerOrder> placeOrder({
    required String customerName,
    required String customerPhone,
    required String deliveryAddress,
    required PaymentMethod paymentMethod,
    String? prescriptionId,
  }) async {
    final pharmacy = selectedCartPharmacy;
    final orderId =
        'MC-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    final deliveryOtp = (1000 + Random.secure().nextInt(9000)).toString();
    final itemsSnapshot = _cartItems
        .map(
          (c) => OrderLineItem(
            medicineId: c.medicine.id,
            medicineName: c.medicine.name,
            strength: '${c.medicine.strength} • ${c.medicine.packSize}',
            unitPrice: unitPriceForCartItem(c.medicine),
            quantity: c.quantity,
            visualType: c.medicine.visualType,
            accentColor: c.medicine.accentColor,
          ),
        )
        .toList();

    final order = CustomerOrder(
      id: orderId,
      pharmacyId: pharmacy.id,
      pharmacyName: pharmacy.name,
      pharmacyAddress: pharmacy.address,
      pharmacyPhone: pharmacy.phone,
      items: itemsSnapshot,
      subtotal: cartSubtotal,
      deliveryFee: cartDeliveryFee,
      discount: cartDiscount,
      total: cartTotal,
      paymentMethod: paymentMethod,
      paymentStatus: paymentMethod == PaymentMethod.cod
          ? 'Pending'
          : 'Paid',
      deliveryAddress: deliveryAddress,
      customerName: customerName,
      customerPhone: customerPhone,
      placedAt: 'Just now',
      estimatedDeliveryLabel:
          '${pharmacy.deliveryMinutesMin}-${pharmacy.deliveryMinutesMax} mins',
      currentStage: OrderStage.placed,
      attachedPrescriptionId: prescriptionId,
      deliveryPartnerName: 'Unassigned',
      deliveryOtp: deliveryOtp,
    );

    final uid = AuthService.instance.currentUser?.uid;
    PrescriptionRecord? attachedRx;
    if (prescriptionId != null) {
      for (final r in _prescriptions) {
        if (r.id == prescriptionId) {
          attachedRx = r;
          break;
        }
      }
    }
    if (uid != null) {
      await FirebaseFirestore.instance.collection('orders').doc(orderId).set({
        'id': orderId,
        'customerUid': uid,
        'customerName': customerName,
        'customerPhone': customerPhone,
        'deliveryAddress': deliveryAddress,
        'pharmacyId': pharmacy.id,
        'pharmacyName': pharmacy.name,
        'pharmacyAddress': pharmacy.address,
        'pharmacyPhone': pharmacy.phone,
        'deliveryPartnerName': 'Unassigned',
        'deliveryPartnerPhone': '+91 98450 22190',
        'items': itemsSnapshot
            .map((e) => {
                  'medicineId': e.medicineId,
                  'medicineName': e.medicineName,
                  'strength': e.strength,
                  'unitPrice': e.unitPrice,
                  'quantity': e.quantity,
                  'visualTypeIndex': e.visualType.index,
                  'accentColor': e.accentColor.toARGB32(),
                })
            .toList(),
        'subtotal': order.subtotal,
        'deliveryFee': order.deliveryFee,
        'discount': order.discount,
        'total': order.total,
        'paymentMethod': paymentMethod.label,
        'paymentMethodIndex': paymentMethod.index,
        'paymentStatus': order.paymentStatus,
        'status': 'Placed',
        'stageIndex': OrderStage.placed.stepIndex,
        'placedAtLabel': 'Just now',
        'estimatedDeliveryLabel': order.estimatedDeliveryLabel,
        'attachedPrescriptionId': prescriptionId,
        if (attachedRx != null) ...{
          'rxImageUrl': attachedRx.attachment.imageDataUrl,
          'rxDoctorName': attachedRx.attachment.doctorName,
          'rxStatus': 'pending',
        },
        'deliveryOtp': deliveryOtp,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await FirebaseFirestore.instance.collection('notifications').add({
        'recipientUid': pharmacy.id,
        'title': 'New Order #$orderId',
        'body': '$customerName placed an order of ₹${order.total.toStringAsFixed(0)}.',
        'type': 'order',
        'orderId': orderId,
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    _orders.insert(0, order);
    _notifications.insert(
      0,
      AppNotification(
        id: 'notif_${DateTime.now().millisecondsSinceEpoch}',
        title: 'Order #$orderId Placed',
        body: '${pharmacy.name} received your order of ₹${order.total.toStringAsFixed(0)}.',
        timeAgo: 'Just now',
        isRead: false,
        category: 'order',
        relatedOrderId: orderId,
      ),
    );
    _cartItems.clear();
    _appliedPromoCode = '';
    showToast('Order #$orderId placed successfully!');
    notifyListeners();
    return order;
  }

  void advanceOrderStage(String orderId) {
    final idx = _orders.indexWhere((o) => o.id == orderId);
    if (idx < 0) return;
    final current = _orders[idx];
    final nextIndex = current.currentStage.stepIndex + 1;
    if (nextIndex >= OrderStage.values.length) {
      showToast('Order #$orderId is already delivered.');
      return;
    }
    final nextStage = OrderStage.values[nextIndex];
    final eta = switch (nextStage) {
      OrderStage.placed => '20-25 mins',
      OrderStage.confirmed => '18-22 mins',
      OrderStage.preparing => '15-18 mins',
      OrderStage.outForDelivery => '10 mins away',
      OrderStage.delivered => 'Delivered just now',
    };
    final newPaymentStatus = nextStage == OrderStage.delivered &&
            current.paymentMethod == PaymentMethod.cod
        ? 'Paid'
        : current.paymentStatus;
    _orders[idx] = current.copyWith(
      currentStage: nextStage,
      estimatedDeliveryLabel: eta,
      paymentStatus: newPaymentStatus,
    );
    final adminStatus = switch (nextStage) {
      OrderStage.placed => 'Placed',
      OrderStage.confirmed => 'Confirmed',
      OrderStage.preparing => 'Ready for Pickup',
      OrderStage.outForDelivery => 'Out for Delivery',
      OrderStage.delivered => 'Delivered',
    };
    FirebaseFirestore.instance
        .collection('orders')
        .doc(orderId)
        .update({
          'stageIndex': nextStage.stepIndex,
          'status': adminStatus,
          'estimatedDeliveryLabel': eta,
          'paymentStatus': newPaymentStatus,
        })
        .catchError((_) {});
    showToast('Order #$orderId updated: ${nextStage.title}');
    notifyListeners();
  }

  void reorderFromOrder(CustomerOrder order) {
    _cartItems.clear();
    _selectedCartPharmacyId = order.pharmacyId;
    for (final item in order.items) {
      final med = medicineById(item.medicineId);
      _cartItems.add(CartItem(medicine: med, quantity: item.quantity));
    }
    showToast('Added ${order.items.length} items from #${order.id} to cart');
    openCart();
  }

  void rescheduleOrderToPharmacy(CustomerOrder order, String newPharmacyId) {
    _cartItems.clear();
    _selectedCartPharmacyId = newPharmacyId;
    for (final item in order.items) {
      final med = medicineById(item.medicineId);
      _cartItems.add(CartItem(medicine: med, quantity: item.quantity));
    }
    final target = pharmacyById(newPharmacyId);
    showToast('Rescheduled #${order.id} items to ${target.name}');
    openCart();
  }

  // Customer Account, Addresses & Notifications
  bool _isSignedIn = true;
  UserProfile _userProfile = initialUserProfile;
  final List<DeliveryAddress> _addresses = List<DeliveryAddress>.from(
    initialAddresses,
  );
  final List<AppNotification> _notifications = List<AppNotification>.from(
    initialNotifications,
  );

  bool get isSignedIn => _isSignedIn;
  UserProfile get userProfile => _userProfile;
  List<DeliveryAddress> get addresses => List.unmodifiable(_addresses);
  List<AppNotification> get notifications => List.unmodifiable(_notifications);

  int get unreadNotificationCount =>
      _notifications.where((n) => !n.isRead).length;

  DeliveryAddress get defaultAddress => _addresses.firstWhere(
    (a) => a.isDefault,
    orElse: () => _addresses.first,
  );

  void selectDefaultAddress(String addressId) {
    for (var i = 0; i < _addresses.length; i++) {
      _addresses[i] = _addresses[i].copyWith(
        isDefault: _addresses[i].id == addressId,
      );
    }
    showToast('Delivering to ${defaultAddress.shortLine}');
    notifyListeners();
  }

  void addAddress({
    required String label,
    required String street,
    required String city,
    required String pincode,
    required String phone,
  }) {
    for (var i = 0; i < _addresses.length; i++) {
      _addresses[i] = _addresses[i].copyWith(isDefault: false);
    }
    _addresses.insert(
      0,
      DeliveryAddress(
        id: 'addr_${DateTime.now().millisecondsSinceEpoch}',
        label: label,
        street: street,
        city: city,
        pincode: pincode,
        phone: phone,
        isDefault: true,
      ),
    );
    showToast('Added $label address and set as default');
    notifyListeners();
  }

  void deleteAddress(String id) {
    if (_addresses.length <= 1) {
      showToast('Keep at least one delivery address.', isError: true);
      return;
    }
    final wasDefault = _addresses.firstWhere((a) => a.id == id).isDefault;
    _addresses.removeWhere((a) => a.id == id);
    if (wasDefault && _addresses.isNotEmpty) {
      _addresses[0] = _addresses[0].copyWith(isDefault: true);
    }
    showToast('Address removed');
    notifyListeners();
  }

  Future<void> signInWithFirebase({
    required String email,
    required String password,
  }) async {
    await AuthService.instance.signIn(email: email, password: password);
    final user = AuthService.instance.currentUser;
    _isSignedIn = true;
    if (user != null) {
      _userProfile = UserProfile(
        id: user.uid,
        fullName: AuthService.instance.fallbackDisplayName,
        email: user.email ?? email.trim(),
        phone: '',
        memberSince: 'Member since Dec 2026',
      );
      await _syncFirebaseProfile(user);
      _listenToFirebaseOrders(user.uid);
      _listenToFirebaseNotifications(user.uid);
      _listenToFirebasePharmacies();
    }
    _routeStack = [const AppRouteEntry(section: AppSection.home)];
    showToast('Welcome back, ${_userProfile.firstName}!');
    notifyListeners();
  }

  Future<void> registerWithFirebase({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    await AuthService.instance.signUpCustomer(
      name: fullName,
      email: email,
      phone: phone,
      password: password,
    );
    final user = AuthService.instance.currentUser;
    _isSignedIn = true;
    _userProfile = UserProfile(
      id: user?.uid ?? 'usr_${DateTime.now().millisecondsSinceEpoch}',
      fullName: fullName.trim(),
      email: email.trim(),
      phone: phone.trim(),
      memberSince: 'Member since Dec 2026',
    );
    _routeStack = [const AppRouteEntry(section: AppSection.home)];
    if (user != null) {
      _listenToFirebaseOrders(user.uid);
      _listenToFirebaseNotifications(user.uid);
      _listenToFirebasePharmacies();
    }
    showToast('Account created! Welcome to Medi Core, ${_userProfile.firstName}.');
    notifyListeners();
  }

  Future<void> sendPasswordReset(String email) async {
    await AuthService.instance.sendPasswordReset(email);
    showToast('Password reset link sent to ${email.trim()}');
  }

  void signIn({required String emailOrPhone}) {
    final trimmed = emailOrPhone.trim();
    _isSignedIn = true;
    if (trimmed.contains('@')) {
      final rawName = trimmed.split('@').first.replaceAll('.', ' ');
      final displayName = rawName.isEmpty
          ? 'Maya Sharma'
          : rawName
              .split(' ')
              .where((p) => p.isNotEmpty)
              .map((p) => '${p[0].toUpperCase()}${p.substring(1)}')
              .join(' ');
      _userProfile = _userProfile.copyWith(
        email: trimmed,
        fullName: trimmed == 'maya.sharma@example.com' ? 'Maya Sharma' : displayName,
      );
    } else if (trimmed.isNotEmpty) {
      _userProfile = _userProfile.copyWith(phone: trimmed);
    }
    _routeStack = [const AppRouteEntry(section: AppSection.home)];
    showToast('Welcome back, ${_userProfile.firstName}!');
    notifyListeners();
  }

  void register({
    required String fullName,
    required String email,
    required String phone,
  }) {
    _isSignedIn = true;
    _userProfile = UserProfile(
      id: 'usr_${DateTime.now().millisecondsSinceEpoch}',
      fullName: fullName.trim(),
      email: email.trim(),
      phone: phone.trim(),
      memberSince: 'Member since Dec 2026',
    );
    _routeStack = [const AppRouteEntry(section: AppSection.home)];
    showToast('Account created! Welcome to Medi Core, ${_userProfile.firstName}.');
    notifyListeners();
  }

  void updateProfile({
    required String fullName,
    required String email,
    required String phone,
  }) {
    _userProfile = _userProfile.copyWith(
      fullName: fullName.trim(),
      email: email.trim(),
      phone: phone.trim(),
    );
    showToast('Profile updated successfully');
    notifyListeners();
  }

  void logout() {
    _ordersSub?.cancel();
    _ordersSub = null;
    _notifSub?.cancel();
    _notifSub = null;
    _pharmaciesSub?.cancel();
    _pharmaciesSub = null;
    AuthService.instance.signOut();
    _isSignedIn = false;
    _routeStack = [const AppRouteEntry(section: AppSection.home)];
    showToast('Signed out of Medi Core');
    notifyListeners();
  }

  @override
  void dispose() {
    _ordersSub?.cancel();
    _notifSub?.cancel();
    _pharmaciesSub?.cancel();
    super.dispose();
  }

  void markAllNotificationsRead() {
    for (var i = 0; i < _notifications.length; i++) {
      _notifications[i] = _notifications[i].copyWith(isRead: true);
    }
    notifyListeners();
  }

  void markNotificationRead(String id) {
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx < 0) return;
    _notifications[idx] = _notifications[idx].copyWith(isRead: true);
    notifyListeners();
  }
}

/// InheritedNotifier wrapper so any widget accesses [AppState] cleanly without external packages.
class AppStateScope extends InheritedNotifier<AppState> {
  const AppStateScope({
    super.key,
    required AppState state,
    required super.child,
  }) : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppStateScope>();
    assert(scope != null, 'AppStateScope not found in widget tree.');
    return scope!.notifier!;
  }
}
