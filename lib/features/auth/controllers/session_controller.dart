import 'dart:async';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/config/schema.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/utils/app_error.dart';
import '../../shops/data/shop.dart';
import '../../shops/data/shop_repository.dart';
import '../data/auth_repository.dart';

enum SessionStage { loading, signedOut, error, forbidden, registerShop, shop }

class SessionController extends GetxController {
  SessionController(this.auth, this.shops);
  final AuthRepository auth;
  final ShopRepository shops;
  final stage = SessionStage.loading.obs;
  final profile = Rxn<OwnerProfile>();
  final shop = Rxn<Shop>();
  final allShops = <Shop>[].obs;
  final error = ''.obs;
  final realtimeWarning = ''.obs;
  final refreshing = false.obs;
  StreamSubscription<AuthState>? _authSubscription;
  StreamSubscription<List<Shop>>? _shopSubscription;
  String? _userId;
  int _generation = 0;
  bool _closed = false;

  bool get canManage => shop.value?.access == ShopAccess.active &&
      profile.value?.role == Schema.ownerRole &&
      auth.currentUser?.id == shop.value?.ownerId;
  String get email => auth.currentUser?.email ?? '';

  @override
  void onInit() {
    super.onInit();
    _authSubscription = auth.changes.listen((_) {
      if (_userId != auth.currentUser?.id || stage.value == SessionStage.loading) {
        unawaited(load());
      }
    }, onError: (Object e) {
      if (!_closed) {
        if (auth.currentUser == null) {
          unawaited(load());
        } else {
          realtimeWarning.value = 'Session connection interrupted. Pull down to refresh.';
        }
      }
    });
    unawaited(load());
  }

  bool _current(int generation, String? userId) =>
      !_closed && generation == _generation && auth.currentUser?.id == userId;

  Future<void> load({bool initial = true}) async {
    final currentUserId = auth.currentUser?.id;
    final generation = ++_generation;
    final identityChanged = currentUserId != _userId;
    _userId = currentUserId;
    final subscription = _shopSubscription;
    _shopSubscription = null;
    if (identityChanged || currentUserId == null) {
      profile.value = null;
      shop.value = null;
      allShops.clear();
    }
    if (initial || identityChanged) stage.value = SessionStage.loading;
    refreshing.value = true;
    error.value = '';
    realtimeWarning.value = '';
    try {
      await subscription?.cancel();
      if (!_current(generation, currentUserId)) return;
      if (currentUserId == null) {
        stage.value = SessionStage.signedOut;
        return;
      }
      final p = await auth.profile(currentUserId);
      if (!_current(generation, currentUserId)) return;
      profile.value = p;
      if (p.role != Schema.ownerRole) {
        shop.value = null;
        allShops.clear();
        stage.value = SessionStage.forbidden;
        return;
      }
      final records = await shops.listMine();
      if (!_current(generation, currentUserId)) return;
      _applyShops(records);
      _shopSubscription = shops.watchMine(currentUserId).listen((records) {
        if (!_current(generation, currentUserId)) return;
        realtimeWarning.value = '';
        _applyShops(records);
      }, onError: (Object error) {
        if (_current(generation, currentUserId)) {
          realtimeWarning.value = 'Live updates unavailable. Refresh to check your status.';
        }
      });
    } catch (err) {
      if (_current(generation, currentUserId)) {
        error.value = errorMessage(err);
        shop.value = null;
        allShops.clear();
        stage.value = SessionStage.error;
      }
    } finally {
      if (_current(generation, currentUserId)) refreshing.value = false;
    }
  }

  void _applyShops(List<Shop> records) {
    final oldId = shop.value?.id;
    allShops.assignAll(records);
    if (records.isEmpty) {
      shop.value = null;
      stage.value = SessionStage.registerShop;
      return;
    }
    shop.value = records.firstWhere((x) => x.id == oldId, orElse: () => records.first);
    stage.value = SessionStage.shop;
  }

  void selectShop(String id) {
    for (final record in allShops) {
      if (record.id == id) { shop.value = record; return; }
    }
  }

  Future<void> register(ShopDraft draft, PickedPhoto photo) async {
    if (profile.value?.role != Schema.ownerRole) throw const AppException('Shop owner account required.');
    await shops.register(draft, photo);
    await load(initial: false);
  }

  Future<void> signOut() async {
    // Auth stream also handles session expiration and external sign-out.
    await auth.signOut();
    if (auth.currentUser == null && _userId != null) await load();
  }

  @override
  void onClose() {
    _closed = true;
    ++_generation;
    unawaited(_authSubscription?.cancel());
    unawaited(_shopSubscription?.cancel());
    super.onClose();
  }
}
