enum OrderStatus { placed, accepted, packed, rejected }

class PharmacyOrder {
  final String id;
  final String customer;
  final List<String> items;
  final double total;
  final bool needsRx;
  bool rxVerified;
  OrderStatus status;

  PharmacyOrder({
    required this.id,
    required this.customer,
    required this.items,
    required this.total,
    this.needsRx = false,
    this.rxVerified = false,
    this.status = OrderStatus.placed,
  });
}

class StockItem {
  String name;
  int stock;
  double price;
  String expiry;

  StockItem({
    required this.name,
    required this.stock,
    required this.price,
    required this.expiry,
  });
}