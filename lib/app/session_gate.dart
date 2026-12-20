import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/app_error.dart';
import '../core/widgets/common.dart';
import '../features/auth/controllers/session_controller.dart';
import '../features/auth/views/auth_view.dart';
import '../features/dashboard/views/dashboard_view.dart';
import '../features/shops/data/shop.dart';
import '../features/shops/views/register_shop_view.dart';
import '../features/shops/views/shop_status_view.dart';

class SessionGate extends GetView<SessionController> {
  const SessionGate({super.key});

  @override
  Widget build(BuildContext context) => Obx(() {
    final stage = controller.stage.value;
    switch (stage) {
      case SessionStage.loading:
        return const Scaffold(body: Center(child: Column(mainAxisSize: MainAxisSize.min,
          children: [BrandMark(), SizedBox(height: 27), CircularProgressIndicator(color: AppColors.primary)])));
      case SessionStage.signedOut:
        return const AuthView();
      case SessionStage.registerShop:
        return RegisterShopView(key: ValueKey(controller.profile.value?.id));
      case SessionStage.shop:
        final shop = controller.shop.value;
        if (shop == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
        if (shop.access == ShopAccess.active) return DashboardView(key: ValueKey('active-${shop.id}'), shop: shop, session: controller);
        return ShopStatusView(key: ValueKey('status-${shop.id}'), shop: shop, session: controller);
      case SessionStage.forbidden:
      case SessionStage.error:
        return Scaffold(appBar: AppBar(title: const BrandMark(), actions: [
          IconButton(tooltip: 'Sign out', icon: const Icon(Icons.logout), onPressed: () async {
            try { await controller.signOut(); } catch (e) { if (context.mounted) notifyUser(context, errorMessage(e)); }
          }),
        ]), body: EmptyState(
          icon: stage == SessionStage.forbidden ? Icons.lock_outline : Icons.cloud_off,
          title: stage == SessionStage.forbidden ? 'Shop owner access only' : 'Could not load your account',
          message: stage == SessionStage.forbidden ? 'Use a shop owner account in this app. Administrators sign in through the web panel.' : controller.error.value,
          action: OutlinedButton(onPressed: () => controller.load(), child: const Text('Retry')),
        ));
    }
  });
}
