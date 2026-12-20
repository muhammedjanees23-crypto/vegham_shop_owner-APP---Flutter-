/// Contract shared with the existing Vegham admin panel.
abstract final class Schema {
  static const profiles = 'profiles';
  static const shops = 'shops';
  static const products = 'products';
  static const shopCategories = 'shop_categories';
  static const productCategories = 'product_categories';
  static const deliveryZones = 'delivery_zones';
  static const shopImages = 'shop-images';
  static const productImages = 'product-images';
  static const ownerRole = 'shop_owner';
  static const units = ['kg', 'gram', 'litre', 'ml', 'piece', 'packet', 'box', 'dozen'];
}
