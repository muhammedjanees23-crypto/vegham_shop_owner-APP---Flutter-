import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/config/schema.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_error.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/photo_widgets.dart';
import '../../shops/data/shop.dart';
import '../controllers/products_controller.dart';
import '../data/product.dart';

class ProductListView extends StatefulWidget {
  const ProductListView({super.key, required this.controller, required this.onAdd, required this.onEdit});
  final ProductsController controller;
  final VoidCallback onAdd;
  final ValueChanged<Product> onEdit;

  @override
  State<ProductListView> createState() => _ProductListViewState();
}

class _ProductListViewState extends State<ProductListView> {
  ProductsController get controller => widget.controller;
  VoidCallback get onAdd => widget.onAdd;
  ValueChanged<Product> get onEdit => widget.onEdit;
  late final TextEditingController _search;
  @override
  void initState() {
    super.initState();
    _search = TextEditingController(text: controller.query.value);
  }
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }
  Future<void> _chooseCategory(BuildContext context) async {
    try {
      final categories = await controller.repository.categories();
      if (!context.mounted) return;
      final options = <LookupOption>[const LookupOption(id: -1, name: 'All categories', active: true), ...categories];
      final value = await showModalBottomSheet<int>(context: context, showDragHandle: true,
        builder: (ctx) => SafeArea(child: ListView(shrinkWrap: true, children: [
          const Padding(padding: EdgeInsets.all(16), child: Text('Filter by category', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700))),
          ...options.map((c) => ListTile(title: Text(c.name), trailing: (controller.categoryFilter.value ?? -1) == c.id
            ? const Icon(Icons.check, color: AppColors.primary) : null, onTap: () => Navigator.pop(ctx, c.id))),
        ])));
      if (value != null && !controller.isClosed) controller.categoryFilter.value = value == -1 ? null : value;
    } catch (e) {
      if (context.mounted) notifyUser(context, errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) => Obx(() {
    final items = controller.visible;
    final loading = controller.loading.value;
    final error = controller.error.value;
    final live = controller.liveWarning.value;
    final count = controller.products.length;
    final available = controller.available;
    final out = controller.outOfStock;
    final selected = controller.filter.value;
    final category = controller.categoryFilter.value;
    return Column(children: [
      PageWidth(child: Row(children: [
        Expanded(child: TextFormField(controller: _search, onChanged: (v) => controller.query.value = v,
          decoration: const InputDecoration(hintText: 'Search products', prefixIcon: Icon(Icons.search)))),
        const SizedBox(width: 9),
        IconButton.filledTonal(tooltip: 'Filter by category', onPressed: () => _chooseCategory(context),
          icon: Icon(category == null ? Icons.filter_list : Icons.filter_alt, color: AppColors.dark)),
      ])),
      const SizedBox(height: 9),
      PageWidth(child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
        for (final (f, label) in [(ProductFilter.all, 'All ($count)'), (ProductFilter.available, 'Available ($available)'), (ProductFilter.outOfStock, 'Out of Stock ($out)')])
          Padding(padding: const EdgeInsets.only(right: 6), child: ChoiceChip(
            selected: selected == f, label: Text(label),
            labelStyle: TextStyle(fontWeight: FontWeight.w600, fontSize: 12, color: selected == f ? Colors.white : AppColors.ink),
            selectedColor: AppColors.dark, showCheckmark: false, side: BorderSide.none,
            backgroundColor: const Color(0xFFEDF1EF), onSelected: (_) => controller.filter.value = f)),
      ]))),
      if (live.isNotEmpty) PageWidth(child: Notice(live)),
      Expanded(child: RefreshIndicator(onRefresh: controller.refresh, child: loading && count == 0
        ? ListView(physics: const AlwaysScrollableScrollPhysics(), children: const [
            SizedBox(height: 120), Center(child: CircularProgressIndicator()),
          ])
        : error.isNotEmpty
          ? ListView(physics: const AlwaysScrollableScrollPhysics(), children: [
            EmptyState(icon: Icons.cloud_off, title: 'Could not load products', message: error,
              action: OutlinedButton(onPressed: controller.refresh, child: const Text('Retry'))),
          ])
          : items.isEmpty
            ? ListView(physics: const AlwaysScrollableScrollPhysics(), children: [
              EmptyState(icon: Icons.inventory_2_outlined, title: count == 0 ? 'No products yet' : 'No matching products',
                message: count == 0 ? 'Add your first product to build your shop catalogue.' : 'Try a different search or filter.',
                action: count == 0 ? FilledButton.icon(onPressed: onAdd, icon: const Icon(Icons.add), label: const Text('Add Product'))
                  : TextButton(onPressed: () {controller.filter.value = ProductFilter.all; controller.categoryFilter.value = null; controller.query.value = ''; _search.clear();},
                      child: const Text('Clear filters'))),
            ])
            : ListView.separated(padding: const EdgeInsets.only(top: 5, bottom: 90),
              physics: const AlwaysScrollableScrollPhysics(), itemCount: items.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final p = items[i];
                return PageWidth(child: _ProductTile(key: ValueKey(p.id), product: p, controller: controller, onEdit: () => onEdit(p)));
              },
            ))),
    ]);
  });
}

class _ProductTile extends StatelessWidget {
  const _ProductTile({super.key, required this.product, required this.controller, required this.onEdit});
  final Product product;
  final ProductsController controller;
  final VoidCallback onEdit;
  @override
  Widget build(BuildContext context) => Panel(padding: const EdgeInsets.all(11), child: Row(children: [
    InkWell(onTap: onEdit, child: ClipRRect(borderRadius: BorderRadius.circular(10), child: SizedBox(width: 77, height: 77,
      child: PrivateImage(bucket: Schema.productImages, path: product.imagePath)))),
    const SizedBox(width: 11),
    Expanded(child: InkWell(onTap: onEdit, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(product.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
      const SizedBox(height: 5),
      Wrap(spacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
        if (product.offerPrice != null && product.offerPrice! < product.sellingPrice) ...[
          Text(rupees(product.sellingPrice), style: const TextStyle(fontSize: 12, color: AppColors.muted, decoration: TextDecoration.lineThrough)),
          Text(rupees(product.offerPrice!), style: const TextStyle(color: AppColors.dark, fontWeight: FontWeight.w800)),
        ] else Text(rupees(product.sellingPrice), style: const TextStyle(color: AppColors.dark, fontWeight: FontWeight.w800)),
      ]),
      const SizedBox(height: 4),
      Wrap(spacing: 5, children: [
        Text(product.inStock ? 'In Stock' : 'Out of Stock', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700,
          color: product.inStock ? AppColors.primary : Colors.red.shade700)),
        Text('· ${formatNumber(product.quantity)} ${product.unit}', style: const TextStyle(fontSize: 12, color: AppColors.muted)),
      ]),
    ]))),
    const SizedBox(width: 4),
    Obx(() {
      final busy = controller.busyIds.contains(product.id);
      return Column(children: [
        IconButton(tooltip: 'Edit product', onPressed: busy ? null : onEdit, visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.more_horiz)),
        SizedBox(height: 30, child: Transform.scale(scale: .77, child: Switch(
          value: product.inStock, onChanged: busy ? null : (v) async {
            try { await controller.toggle(product, v); }
            catch (e) { if (context.mounted) notifyUser(context, errorMessage(e)); }
          },
        ))),
      ]);
    }),
  ]));
}
