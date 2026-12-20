import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_error.dart';
import '../../../core/widgets/common.dart';
import '../../auth/controllers/session_controller.dart';
import '../data/shop.dart';

class ShopSelector extends StatelessWidget {
  const ShopSelector({super.key, required this.session});
  final SessionController session;
  @override
  Widget build(BuildContext context) => Obx(() {
    if (session.allShops.length < 2) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.only(bottom: 14),
      child: DropdownButtonFormField<String>(
        key: ValueKey(session.shop.value?.id),
        initialValue: session.shop.value?.id, isExpanded: true,
        decoration: const InputDecoration(labelText: 'Your shops', prefixIcon: Icon(Icons.storefront)),
        items: session.allShops.map((s) => DropdownMenuItem(value: s.id, child: Text(s.name, overflow: TextOverflow.ellipsis))).toList(),
        onChanged: (id) { if (id != null) session.selectShop(id); },
      ),
    );
  });
}

class ShopStatusView extends StatelessWidget {
  const ShopStatusView({super.key, required this.shop, required this.session});
  final Shop shop;
  final SessionController session;

  @override
  Widget build(BuildContext context) {
    final (title, message, badge, icon, color) = switch (shop.access) {
      ShopAccess.pending => ('Registration Submitted', 'Your shop registration is under review by the Vegham admin team.', 'Pending Approval', Icons.assignment_outlined, const Color(0xFFB77906)),
      ShopAccess.rejected => ('Registration Rejected', 'Your application was not approved. Contact the admin to discuss the next steps.', 'Rejected', Icons.cancel_outlined, Colors.red),
      ShopAccess.inactive => ('Shop Not Active', 'Your shop is approved, but the admin must activate it before you manage products.', 'Awaiting Activation', Icons.storefront_outlined, const Color(0xFFB77906)),
      _ => ('Shop Unavailable', 'Contact the Vegham admin to check your shop access.', 'Unavailable', Icons.info_outline, AppColors.muted),
    };
    final approved = shop.approvalStatus == 'approved';
    final rejected = shop.approvalStatus == 'rejected';
    return Scaffold(appBar: AppBar(title: const BrandMark(), actions: [
      IconButton(tooltip: 'Sign out', onPressed: () async {
        try { await session.signOut(); } catch (e) { if (context.mounted) notifyUser(context, errorMessage(e)); }
      }, icon: const Icon(Icons.logout)),
    ]), body: SafeArea(child: RefreshIndicator(onRefresh: () => session.load(initial: false), child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [PageWidth(child: Padding(padding: const EdgeInsets.symmetric(vertical: 20), child:
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ShopSelector(session: session),
          Center(child: Container(width: 114, height: 114, decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.pale),
            child: Icon(icon, size: 60, color: AppColors.primary))),
          const SizedBox(height: 23),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800, letterSpacing: -.5)),
          const SizedBox(height: 10),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, height: 1.5)),
          const SizedBox(height: 18),
          Center(child: Container(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(color: color.withValues(alpha: .13), borderRadius: BorderRadius.circular(40)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(rejected ? Icons.error_outline : Icons.schedule_rounded, color: color, size: 19),
              const SizedBox(width: 8), Text(badge, style: TextStyle(color: color, fontWeight: FontWeight.w700)),
            ]))),
          const SizedBox(height: 24),
          Panel(child: Column(children: [
            _TimelineRow('Registration submitted', shop.name, done: true, last: false),
            _TimelineRow(rejected ? 'Review completed' : 'Under review', rejected ? 'Not approved' : approved ? 'Review complete' : 'Waiting for the admin’s decision',
              done: approved || rejected, current: !approved && !rejected, last: false),
            _TimelineRow(rejected ? 'Rejected' : 'Approved', approved ? 'Admin approved your shop' : null,
              done: approved, blocked: rejected, last: false),
            _TimelineRow('Start adding products', approved ? 'Waiting for activation' : null,
              current: approved, last: true),
          ])),
          const SizedBox(height: 18),
          Obx(() => session.realtimeWarning.value.isEmpty ? const SizedBox.shrink() : Notice(session.realtimeWarning.value)),
          const SizedBox(height: 12),
          Obx(() => BusyButton(label: 'Refresh Status', icon: Icons.refresh, busy: session.refreshing.value,
            onPressed: () => session.load(initial: false))),
        ]),
      ))],
    ))));
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow(this.title, this.subtitle, {this.done = false, this.current = false, this.blocked = false, required this.last});
  final String title;
  final String? subtitle;
  final bool done, current, blocked, last;
  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Column(children: [
        Icon(done ? Icons.check_circle : blocked ? Icons.cancel_outlined : Icons.radio_button_unchecked,
          color: done || current ? AppColors.primary : blocked ? Colors.red : const Color(0xFFCBD5D1), size: 23),
        if (!last) Expanded(child: Container(width: 2, color: done ? AppColors.primary : AppColors.line)),
      ]),
      const SizedBox(width: 12),
      Expanded(child: Padding(padding: EdgeInsets.only(bottom: last ? 0 : 18, top: 2),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TextStyle(fontWeight: done || current ? FontWeight.w700 : FontWeight.w500)),
          if (subtitle != null) ...[const SizedBox(height: 4), Text(subtitle!, style: const TextStyle(color: AppColors.muted, fontSize: 12))],
        ]))),
    ]),
  );
}
