class PricingSetting {
  final String id;
  final String type; // 'diagnosis' or 'lab_test'
  final String name;
  final double price;

  PricingSetting({
    required this.id,
    required this.type,
    required this.name,
    required this.price,
  });

  Map<String, dynamic> toJson() {
    return {
      'type': type,
      'name': name,
      'price': price,
    };
  }

  factory PricingSetting.fromJson(Map<String, dynamic> json) {
    return PricingSetting(
      id: json[r'$id'] ?? '',
      type: json['type'] ?? '',
      name: json['name'] ?? '',
      price: (json['price'] ?? 0.0).toDouble(),
    );
  }
}
