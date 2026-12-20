import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import '../../../core/config/schema.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/utils/app_error.dart';
import 'shop.dart';

class ShopRepository {
  ShopRepository(this.client, this.storage);
  final SupabaseClient client;
  final StorageService storage;

  String get _ownerId => client.auth.currentUser?.id ??
      (throw const AppException('Please sign in again.'));

  Future<List<Shop>> listMine() async {
    final rows = await client.from(Schema.shops).select().eq('owner_id', _ownerId).order('created_at');
    return rows.map(Shop.fromJson).toList();
  }

  Stream<List<Shop>> watchMine(String ownerId) => client.from(Schema.shops)
      .stream(primaryKey: ['id']).eq('owner_id', ownerId).order('created_at')
      .map((rows) => rows.map(Shop.fromJson).toList());

  Future<List<LookupOption>> categories() async {
    final rows = await client.from(Schema.shopCategories).select().order('name');
    return rows.map(LookupOption.fromJson).toList();
  }
  Future<List<LookupOption>> zones() async {
    final rows = await client.from(Schema.deliveryZones).select().order('zone_number');
    return rows.map(LookupOption.fromJson).toList();
  }

  Future<Shop> register(ShopDraft draft, PickedPhoto photo) async {
    final ownerId = _ownerId;
    if (!draft.latitude.isFinite || !draft.longitude.isFinite ||
        draft.latitude.abs() > 90 || draft.longitude.abs() > 180) {
      throw const AppException('Invalid GPS coordinates. Capture your location again.');
    }
    if ((await listMine()).isNotEmpty) {
      throw const AppException('A shop is already registered to this account. Refresh your shop status.');
    }
    final id = const Uuid().v4();
    final path = await storage.upload(Schema.shopImages, '$ownerId/$id/shop_photo', photo);
    // Do not use service-role privileges or overwrite existing photos.
    // If the insert fails, an admin can clean up the orphaned storage object.
    final row = await client.from(Schema.shops)
        .insert(draft.toInsert(id: id, ownerId: ownerId, imagePath: path)).select().single();
    return Shop.fromJson(row);
  }
}
