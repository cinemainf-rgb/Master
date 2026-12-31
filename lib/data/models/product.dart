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

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'barcode': barcode,
        'buyPrice': buyPrice,
        'sellPrice': sellPrice,
        'qty': qty,
        'trackSerial': trackSerial,
        'serials': serials,
      };

  factory Product.fromMap(Map<dynamic, dynamic> map) => Product(
        id: map['id']?.toString() ?? '',
        name: map['name']?.toString() ?? '',
        barcode: map['barcode']?.toString() ?? '',
        buyPrice: (map['buyPrice'] as num?)?.toDouble() ?? 0.0,
        sellPrice: (map['sellPrice'] as num?)?.toDouble() ?? 0.0,
        qty: (map['qty'] as num?)?.toInt() ?? 0,
        trackSerial: map['trackSerial'] == true,
        serials: (map['serials'] as List?)?.map((e) => e.toString()).toList() ?? [],
      );
}
