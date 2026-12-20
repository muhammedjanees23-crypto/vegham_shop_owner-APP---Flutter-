class Product {
  const Product({required this.id, required this.shopId, required this.categoryId, required this.name,
    required this.imagePath, required this.description, required this.sellingPrice, required this.offerPrice,
    required this.unit, required this.quantity, required this.isAvailable});
  final String id, shopId, name, imagePath, description, unit;
  final int categoryId;
  final double sellingPrice, quantity;
  final double? offerPrice;
  final bool isAvailable;
  bool get inStock => isAvailable && quantity > 0;

  factory Product.fromJson(Map<String, dynamic> row) => Product(
    id: row['id'] as String, shopId: row['shop_id'] as String, categoryId: (row['category_id'] as num).toInt(),
    name: row['name'] as String, imagePath: row['image_url'] as String? ?? '',
    description: row['description'] as String? ?? '', sellingPrice: (row['selling_price'] as num).toDouble(),
    offerPrice: (row['offer_price'] as num?)?.toDouble(), unit: row['unit'] as String,
    quantity: (row['quantity'] as num).toDouble(), isAvailable: row['is_available'] == true,
  );
}

class ProductDraft {
  const ProductDraft({required this.name, required this.categoryId, required this.description,
    required this.sellingPrice, required this.offerPrice, required this.unit, required this.quantity, required this.isAvailable});
  final String name, description, unit;
  final int categoryId;
  final double sellingPrice, quantity;
  final double? offerPrice;
  final bool isAvailable;

  Map<String, dynamic> toFields(String imagePath) => {
    'name': name.trim(), 'category_id': categoryId, 'description': description.trim(),
    'image_url': imagePath, 'selling_price': sellingPrice, 'offer_price': offerPrice,
    'unit': unit, 'quantity': quantity, 'is_available': isAvailable && quantity > 0,
  };
}
