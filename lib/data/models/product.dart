class Product {
  String id;
  String name;
  String barcode;
  double buyPrice;
  double sellPrice;
  int qty;
  bool trackSerial;
  List<String> serials;

  Product({
    required this.id,
    required this.name,
    required this.barcode,
    required this.buyPrice,
    required this.sellPrice,
    required this.qty,
    this.trackSerial = false,
    List<String>? serials,
  }) : serials = serials ?? [];

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'barcode': barcode,
      'buyPrice': buyPrice,
      'sellPrice': sellPrice,
      'qty': qty,
      'trackSerial': trackSerial,
      'serials': serials,
    };
  }

  factory Product.fromMap(Map<dynamic, dynamic> map) {
    return Product(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      barcode: map['barcode'] ?? '',
      buyPrice: (map['buyPrice'] as num?)?.toDouble() ?? 0.0,
      sellPrice: (map['sellPrice'] as num?)?.toDouble() ?? 0.0,
      qty: map['qty'] ?? 0,
      trackSerial: map['trackSerial'] ?? false,
      serials: (map['serials'] as List?)?.map((e) => e.toString()).toList() ?? [],
    );
  }
}
