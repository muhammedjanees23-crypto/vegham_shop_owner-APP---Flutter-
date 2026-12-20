import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/config/schema.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_error.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/photo_widgets.dart';
import '../../auth/controllers/session_controller.dart';
import '../../products/controllers/products_controller.dart';
import '../../products/data/product.dart';
import '../../products/data/product_repository.dart';
import '../../products/views/product_form_view.dart';
import '../../products/views/product_list_view.dart';
import '../../shops/data/shop.dart';
import '../../shops/data/shop_repository.dart';
import '../../shops/views/shop_status_view.dart';

class DashboardView extends StatefulWidget {
  const DashboardView({super.key, required this.shop, required this.session});
  final Shop shop;
  final SessionController session;
  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView> {
  late final ProductsController controller;
  late final String _tag;
  int _tab = 0;
  String? _zone, _category;
  bool _lookupFailed = false;

  @override
  void initState() {
    super.initState();
    _tag = 'products-${widget.shop.id}';
    controller = Get.put(ProductsController(Get.find<ProductRepository>(), widget.session, widget.shop.id), tag: _tag);
    _loadShopLabels();
  }

  @override
  void didUpdateWidget(covariant DashboardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shop.zoneId != widget.shop.zoneId || oldWidget.shop.categoryId != widget.shop.categoryId) _loadShopLabels();
  }

  Future<void> _loadShopLabels() async {
    try {
      final id = widget.shop.id;
      final zoneId = widget.shop.zoneId;
      final categoryId = widget.shop.categoryId;
      final repository = Get.find<ShopRepository>();
      final result = await Future.wait([repository.zones(), repository.categories()]);
      if (!mounted || widget.shop.id != id || widget.shop.zoneId != zoneId || widget.shop.categoryId != categoryId) return;
      setState(() {
        _zone = null;
        _category = null;
        for (final z in result[0]) {
          if (z.id == zoneId) _zone = z.name;
        }
        for (final c in result[1]) {
          if (c.id == categoryId) _category = c.name;
        }
        _lookupFailed = false;
      });
    } catch (_) { if (mounted) setState(() => _lookupFailed = true); }
  }

  @override
  void dispose() {
    Get.delete<ProductsController>(tag: _tag, force: true);
    super.dispose();
  }

  void _selectTab(int index) => setState(() => _tab = index);

  Future<void> _openEditor([Product? product]) async {
    if (!widget.session.canManage || widget.session.shop.value?.id != widget.shop.id) {
      notifyUser(context, 'Your shop must be active to manage products.'); return;
    }
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => ProductFormView(controller: controller, product: product),
    ));
    if (saved == true && mounted) {
      notifyUser(context, product == null ? 'Product added successfully.' : 'Catalogue updated.');
    }
  }

  Future<void> _refresh() async {
    await widget.session.load(initial: false);
    if (!mounted || !widget.session.canManage || widget.session.shop.value?.id != widget.shop.id) return;
    await Future.wait([controller.refresh(), _loadShopLabels()]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: _tab == 0 ? const BrandMark() : Text(_tab == 1 ? 'Products' : 'Shop Profile',
        style: const TextStyle(fontWeight: FontWeight.w800)),
      actions: [IconButton(tooltip: 'Refresh', onPressed: _refresh, icon: const Icon(Icons.refresh_rounded))],
    ),
    body: SafeArea(top: false, child: IndexedStack(index: _tab, children: [
      _home(),
      ProductListView(controller: controller, onAdd: () => _openEditor(), onEdit: _openEditor),
      _profile(),
    ])),
    floatingActionButton: _tab == 1 ? FloatingActionButton(onPressed: () => _openEditor(),
      backgroundColor: AppColors.dark, foregroundColor: Colors.white, tooltip: 'Add product',
      child: const Icon(Icons.add, size: 30)) : null,
    bottomNavigationBar: NavigationBar(selectedIndex: _tab, onDestinationSelected: _selectTab, destinations: const [
      NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded, color: AppColors.primary), label: 'Home'),
      NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2, color: AppColors.primary), label: 'Products'),
      NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person, color: AppColors.primary), label: 'Profile'),
    ]),
  );

  Widget _home() => RefreshIndicator(onRefresh: _refresh, child: ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.only(top: 10, bottom: 24),
    children: [PageWidth(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ShopSelector(session: widget.session),
      Heading('Hi, ${widget.shop.ownerName.trim().split(RegExp(r"\s+")).first}', subtitle: '${widget.shop.name} · ${_zone ?? 'Zone ${widget.shop.zoneId}'}'),
      const SizedBox(height: 14),
      Align(alignment: Alignment.centerLeft, child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(color: AppColors.pale, borderRadius: BorderRadius.circular(20)),
        child: const Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.check_circle, color: AppColors.primary, size: 16), SizedBox(width: 6),
          Text('Shop active', style: TextStyle(color: AppColors.dark, fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
      )),
      const SizedBox(height: 18),
      Obx(() {
        final warning = widget.session.realtimeWarning.value;
        final error = controller.error.value;
        final live = controller.liveWarning.value;
        final loading = controller.loading.value;
        final total = controller.products.length;
        final available = controller.available;
        final out = controller.outOfStock;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (warning.isNotEmpty) ...[Notice(warning), const SizedBox(height: 10)],
          if (error.isNotEmpty) ...[Notice(error), const SizedBox(height: 10)],
          if (live.isNotEmpty) ...[Notice(live), const SizedBox(height: 10)],
          if (loading) const LinearProgressIndicator(),
          LayoutBuilder(builder: (context, constraints) {
            final columns = constraints.maxWidth >= 540 ? 3 : 2;
            final width = (constraints.maxWidth - (columns - 1) * 10) / columns;
            return Wrap(spacing: 10, runSpacing: 10, children: [
              SizedBox(width: width, child: _MetricCard(label: 'Total Products', value: error.isEmpty && (!loading || total > 0) ? total : null,
                icon: Icons.inventory_2_outlined, tint: const Color(0xFFE4F6EB), color: AppColors.dark,
                onTap: () { controller.filter.value = ProductFilter.all; _selectTab(1); })),
              SizedBox(width: width, child: _MetricCard(label: 'Available', value: error.isEmpty && (!loading || total > 0) ? available : null,
                icon: Icons.check_circle_outline, tint: const Color(0xFFEAF7DA), color: const Color(0xFF348834),
                onTap: () { controller.filter.value = ProductFilter.available; _selectTab(1); })),
              SizedBox(width: width, child: _MetricCard(label: 'Out of Stock', value: error.isEmpty && (!loading || total > 0) ? out : null,
                icon: Icons.warning_amber_rounded, tint: const Color(0xFFFFF1D9), color: const Color(0xFFC77C09),
                onTap: () { controller.filter.value = ProductFilter.outOfStock; _selectTab(1); })),
            ]);
          }),
        ]);
      }),
      const SizedBox(height: 18),
      BusyButton(label: 'Add New Product', onPressed: () => _openEditor(), icon: Icons.add),
      const SizedBox(height: 24),
      Panel(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), child: Column(children: [
        _QuickAction(icon: Icons.inventory_2_outlined, title: 'Products', subtitle: 'Manage your shop products', onTap: () => _selectTab(1)),
        const Divider(height: 1),
        _QuickAction(icon: Icons.storefront_outlined, title: 'Shop Profile', subtitle: 'View your registered shop details', onTap: () => _selectTab(2)),
      ])),
    ]))],
  ));

  Widget _profile() => RefreshIndicator(onRefresh: _refresh, child: ListView(
    padding: const EdgeInsets.symmetric(vertical: 12), physics: const AlwaysScrollableScrollPhysics(),
    children: [PageWidth(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      ShopSelector(session: widget.session),
      ClipRRect(borderRadius: BorderRadius.circular(19), child: SizedBox(height: 175,
        child: PrivateImage(bucket: Schema.shopImages, path: widget.shop.imagePath))),
      const SizedBox(height: 16),
      Heading(widget.shop.name, subtitle: '${_category ?? 'Shop'} · ${_zone ?? 'Zone ${widget.shop.zoneId}'}'),
      if (_lookupFailed) ...[const SizedBox(height: 10), const Notice('Category and zone labels could not be loaded. Pull down to retry.')],
      const SizedBox(height: 18),
      Panel(child: Column(children: [
        _Detail(icon: Icons.person_outline, label: 'Owner name', value: widget.shop.ownerName),
        _Detail(icon: Icons.phone_outlined, label: 'Mobile', value: widget.shop.mobile),
        _Detail(icon: Icons.email_outlined, label: 'Email', value: widget.shop.email),
        _Detail(icon: Icons.location_on_outlined, label: 'Address', value: widget.shop.address),
        _Detail(icon: Icons.my_location, label: 'GPS location',
          value: '${widget.shop.latitude.toStringAsFixed(5)}, ${widget.shop.longitude.toStringAsFixed(5)}'),
        _Detail(icon: Icons.verified_outlined, label: 'Status', value: 'Approved and active', last: true),
      ])),
      const SizedBox(height: 16),
      const Text('Contact the admin if your registered shop details need to change.', style: TextStyle(color: AppColors.muted, fontSize: 13)),
      const SizedBox(height: 20),
      OutlinedButton.icon(onPressed: () async {
        final yes = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
          title: const Text('Sign out?'), content: const Text('You can sign in again using your email and password.'),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sign out'))],
        ));
        if (yes != true || !mounted) return;
        try { await widget.session.signOut(); } catch (e) { if (mounted) notifyUser(context, errorMessage(e)); }
      }, icon: const Icon(Icons.logout), label: const Text('Sign out')),
    ]))],
  ));
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value, required this.icon, required this.tint, required this.color, required this.onTap});
  final String label;
  final int? value;
  final IconData icon;
  final Color tint, color;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(color: tint, borderRadius: BorderRadius.circular(15),
    child: InkWell(borderRadius: BorderRadius.circular(15), onTap: onTap,
      child: Padding(padding: const EdgeInsets.all(13), child: Row(children: [
        Icon(icon, color: color, size: 26),
        const SizedBox(width: 9),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value?.toString() ?? '—', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          Text(label, maxLines: 2, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
        ])),
      ]))),
  );
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ListTile(contentPadding: EdgeInsets.zero,
    leading: Container(width: 40, height: 40, decoration: BoxDecoration(color: AppColors.pale, borderRadius: BorderRadius.circular(10)),
      child: Icon(icon, color: AppColors.dark)),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
    trailing: const Icon(Icons.chevron_right, size: 20), onTap: onTap);
}

class _Detail extends StatelessWidget {
  const _Detail({required this.icon, required this.label, required this.value, this.last = false});
  final IconData icon;
  final String label, value;
  final bool last;
  @override
  Widget build(BuildContext context) => Column(children: [
    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, color: AppColors.primary, size: 23), const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        const SizedBox(height: 3), Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ])),
    ]),
    if (!last) const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider(height: 1)),
  ]);
}
