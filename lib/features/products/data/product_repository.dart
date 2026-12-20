import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../../core/config/schema.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/utils/app_error.dart';
import '../../shops/data/shop.dart';
import 'product.dart';

class ProductRepository {
  ProductRepository(this.client, this.storage);
  final SupabaseClient client;
  final StorageService storage;

  Future<List<Product>> list(String shopId) async {
    final rows = await client.from(Schema.products).select().eq('shop_id', shopId).order('created_at', ascending: false);
    return rows.map(Product.fromJson).toList();
  }
  Stream<List<Product>> watch(String shopId) => client.from(Schema.products)
      .stream(primaryKey: ['id']).eq('shop_id', shopId).order('created_at', ascending: false)
      .map((rows) => rows.map(Product.fromJson).toList());
  Future<List<LookupOption>> categories() async {
    final rows = await client.from(Schema.productCategories).select().order('name');
    return rows.map(LookupOption.fromJson).toList();
  }

  // Client guards are only UX. The existing RLS policies are the security boundary.
  Future<String> _verifyAccess(String shopId) async {
    final owner = client.auth.currentUser?.id;
    if (owner == null) throw const AppException('Please sign in again.');
    final row = await client.from(Schema.shops).select('id').eq('id', shopId)
        .eq('owner_id', owner).eq('approval_status', 'approved').eq('is_active', true).maybeSingle();
    if (row == null) throw const AppException('This shop must be approved and active to manage products.');
    return owner;
  }

  void _validate(ProductDraft draft) {
    if (draft.name.trim().isEmpty || !Schema.units.contains(draft.unit) ||
        !draft.sellingPrice.isFinite || draft.sellingPrice <= 0 ||
        !draft.quantity.isFinite || draft.quantity < 0 ||
        (draft.offerPrice != null && (!draft.offerPrice!.isFinite ||
          draft.offerPrice! <= 0 || draft.offerPrice! > draft.sellingPrice))) {
      throw const AppException('Check product name, price, offer, unit and quantity.');
    }
  }

  Future<Product> create(String shopId, ProductDraft draft, PickedPhoto photo) async {
    _validate(draft);
    final owner = await _verifyAccess(shopId);
    final id = const Uuid().v4();
    final path = await storage.upload(Schema.productImages, '$owner/$shopId/$id', photo);
    final row = await client.from(Schema.products)
        .insert({'id': id, 'shop_id': shopId, ...draft.toFields(path)}).select().single();
    return Product.fromJson(row);
  }

  Future<Product> update(String shopId, Product product, ProductDraft draft, PickedPhoto? photo) async {
    if (product.shopId != shopId) throw const AppException('Wrong shop selected.');
    _validate(draft);
    final owner = await _verifyAccess(shopId);
    final path = photo == null ? product.imagePath : await storage.upload(Schema.productImages,
      '$owner/$shopId/${const Uuid().v4()}', photo);
    final row = await client.from(Schema.products).update(draft.toFields(path))
        .eq('id', product.id).eq('shop_id', shopId).select().maybeSingle();
    if (row == null) throw const AppException('Product could not be updated. Check your permission.');
    return Product.fromJson(row);
  }

  Future<Product> setAvailability(String shopId, Product product, bool available) async {
    if (available && product.quantity <= 0) {
      throw const AppException('Add available quantity before marking this product in stock.');
    }
    await _verifyAccess(shopId);
    final row = await client.from(Schema.products).update({'is_available': available})
        .eq('id', product.id).eq('shop_id', shopId).select().maybeSingle();
    if (row == null) throw const AppException('Product could not be updated. Check your permission.');
    return Product.fromJson(row);
  }

  Future<void> delete(String shopId, String productId) async {
    await _verifyAccess(shopId);
    final row = await client.from(Schema.products).delete().eq('id', productId).eq('shop_id', shopId)
        .select('id').maybeSingle();
    if (row == null) throw const AppException('Product could not be deleted. Check the owner DELETE policy.');
  }
}
