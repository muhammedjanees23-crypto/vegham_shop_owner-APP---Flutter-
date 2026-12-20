import 'dart:async';
import 'package:get/get.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/utils/app_error.dart';
import '../../auth/controllers/session_controller.dart';
import '../data/product.dart';
import '../data/product_repository.dart';

enum ProductFilter { all, available, outOfStock }

class ProductsController extends GetxController {
  ProductsController(this.repository, this.session, this.shopId);
  final ProductRepository repository;
  final SessionController session;
  final String shopId;
  final products = <Product>[].obs;
  final loading = true.obs;
  final error = ''.obs;
  final liveWarning = ''.obs;
  final query = ''.obs;
  final filter = ProductFilter.all.obs;
  final categoryFilter = Rxn<int>();
  final busyIds = <String>{}.obs;
  StreamSubscription<List<Product>>? subscription;
  int _generation = 0;

  int get available => products.where((p) => p.inStock).length;
  int get outOfStock => products.length - available;
  List<Product> get visible {
    final text = query.value.trim().toLowerCase();
    return products.where((p) {
      final category = categoryFilter.value;
      if (category != null && p.categoryId != category) return false;
      if (!p.name.toLowerCase().contains(text)) return false;
      return switch (filter.value) {
        ProductFilter.all => true,
        ProductFilter.available => p.inStock,
        ProductFilter.outOfStock => !p.inStock,
      };
    }).toList();
  }

  @override
  void onInit() { super.onInit(); unawaited(refresh()); }
  bool _canManage() => session.canManage && session.shop.value?.id == shopId;
  void _guard() {
    if (!_canManage()) throw const AppException('This shop is no longer active. Return to your shop status.');
  }

  Future<void> refresh() async {
    final generation = ++_generation;
    final previous = subscription;
    subscription = null;
    loading.value = true; error.value = ''; liveWarning.value = '';
    try {
      await previous?.cancel();
      if (isClosed || generation != _generation) return;
      _guard();
      final rows = await repository.list(shopId);
      if (isClosed || generation != _generation) return;
      products.assignAll(rows);
      subscription = repository.watch(shopId).listen((rows) {
        if (!isClosed && generation == _generation) {
          products.assignAll(rows); liveWarning.value = '';
        }
      }, onError: (Object e) {
        if (!isClosed && generation == _generation) liveWarning.value = 'Live updates unavailable. Pull down to refresh.';
      });
    } catch (e) {
      if (!isClosed && generation == _generation) error.value = errorMessage(e);
    } finally {
      if (!isClosed && generation == _generation) loading.value = false;
    }
  }

  void _replace(Product product) {
    if (isClosed) return;
    final index = products.indexWhere((x) => x.id == product.id);
    if (index < 0) products.insert(0, product); else products[index] = product;
  }

  Future<void> save(Product? existing, ProductDraft draft, PickedPhoto? photo) async {
    _guard();
    if (existing == null && photo == null) throw const AppException('Choose a product photograph.');
    final saved = existing == null
      ? await repository.create(shopId, draft, photo!)
      : await repository.update(shopId, existing, draft, photo);
    _replace(saved);
  }

  Future<void> toggle(Product product, bool available) async {
    _guard();
    if (busyIds.contains(product.id)) return;
    busyIds.add(product.id);
    try { _replace(await repository.setAvailability(shopId, product, available)); }
    finally { if (!isClosed) busyIds.remove(product.id); }
  }

  Future<void> remove(Product product) async {
    _guard();
    if (busyIds.contains(product.id)) return;
    busyIds.add(product.id);
    try {
      await repository.delete(shopId, product.id);
      if (!isClosed) products.removeWhere((p) => p.id == product.id);
    } finally { if (!isClosed) busyIds.remove(product.id); }
  }

  @override
  void onClose() {
    ++_generation;
    unawaited(subscription?.cancel());
    super.onClose();
  }
}
