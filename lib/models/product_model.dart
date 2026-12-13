class ProductModel {
  final String id;
  final String name;
  final String category;
  final Map<String, int> prices;
  final String imageUrl;

  ProductModel({
    required this.id,
    required this.name,
    required this.category,
    required this.prices,
    this.imageUrl = '',
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'category': category,
        'prices': prices,
        'imageUrl': imageUrl,
      };

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final rawPrices = json['prices'] as Map<String, dynamic>? ?? {};
    final parsedPrices = rawPrices.map(
      (key, value) => MapEntry(key, int.tryParse(value.toString()) ?? 0),
    );

    return ProductModel(
      id: json['id'].toString(),
      name: json['name']?.toString() ?? '',
      category: json['category']?.toString() ?? 'Lainnya',
      prices: parsedPrices,
      imageUrl: json['imageUrl']?.toString() ?? '',
    );
  }
}