import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/services/location_service.dart';
import '../core/services/storage_service.dart';
import '../features/auth/controllers/session_controller.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/products/data/product_repository.dart';
import '../features/shops/data/shop_repository.dart';

class AppBinding extends Bindings {
  @override
  void dependencies() {
    final client = Supabase.instance.client;
    Get.put<SupabaseClient>(client, permanent: true);
    Get.put(StorageService(client), permanent: true);
    Get.put(LocationService(), permanent: true);
    Get.put(AuthRepository(client), permanent: true);
    Get.put(ShopRepository(client, Get.find<StorageService>()), permanent: true);
    Get.put(ProductRepository(client, Get.find<StorageService>()), permanent: true);
    Get.put(SessionController(Get.find<AuthRepository>(), Get.find<ShopRepository>()), permanent: true);
  }
}
