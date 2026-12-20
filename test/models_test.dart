import 'package:flutter_test/flutter_test.dart';
import 'package:vegham_shop_owner/features/shops/data/shop.dart';
import 'package:vegham_shop_owner/features/products/data/product.dart';

void main() {
  final shopJson = <String, dynamic>{
    'id': 'shop-1', 'owner_id': 'owner-1', 'owner_name': 'Salik', 'shop_name': 'Salik Mart',
    'mobile_number': '9876543210', 'email': 'owner@example.com', 'address': 'Malappuram',
    'image_url': 'owner-1/shop-1/shop_photo.jpg', 'category_id': 1, 'zone_id': 3,
    'latitude': 11.04, 'longitude': 76.08, 'approval_status': 'pending', 'is_active': false,
  };
  test('shop lifecycle respects separate approval and active status', () {
    expect(Shop.fromJson(shopJson).access, ShopAccess.pending);
    expect(Shop.fromJson({...shopJson, 'is_active': true}).access, ShopAccess.pending);
    expect(Shop.fromJson({...shopJson, 'approval_status': 'approved'}).access, ShopAccess.inactive);
    expect(Shop.fromJson({...shopJson, 'approval_status': 'approved', 'is_active': true}).access, ShopAccess.active);
    expect(Shop.fromJson({...shopJson, 'approval_status': 'rejected'}).access, ShopAccess.rejected);
  });
  test('new shop cannot be active without admin action', () {
    const draft = ShopDraft(ownerName: 'Salik', name: 'Salik Mart', mobile: '9876543210', email: 'owner@example.com',
      categoryId: 1, zoneId: 3, address: 'Malappuram', latitude: 11.04, longitude: 76.08);
    final json = draft.toInsert(id: 'shop-1', ownerId: 'owner-1', imagePath: 'owner-1/shop-1/shop_photo.jpg');
    expect(json['approval_status'], 'pending');
    expect(json['is_active'], false);
    expect(json['zone_id'], 3);
  });
  test('zero quantity serializes as unavailable', () {
    const draft = ProductDraft(name: 'Tomato', categoryId: 1, description: '', sellingPrice: 40,
      offerPrice: 32, unit: 'kg', quantity: 0, isAvailable: true);
    expect(draft.toFields('owner-1/shop-1/product.jpg')['is_available'], false);
    expect(draft.toFields('owner-1/shop-1/product.jpg')['offer_price'], 32);
  });
  test('product stock requires availability and positive quantity', () {
    final json = <String, dynamic>{
      'id': 'p', 'shop_id': 's', 'category_id': 1, 'name': 'Tomato', 'description': '',
      'image_url': 'o/s/p.jpg', 'selling_price': 40, 'offer_price': 32, 'unit': 'kg', 'quantity': 25,
      'is_available': true,
    };
    expect(Product.fromJson(json).inStock, true);
    expect(Product.fromJson({...json, 'quantity': 0}).inStock, false);
    expect(Product.fromJson({...json, 'is_available': false}).inStock, false);
  });
}
