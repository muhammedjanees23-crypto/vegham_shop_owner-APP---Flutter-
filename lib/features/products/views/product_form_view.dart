import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../core/config/schema.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_error.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/photo_widgets.dart';
import '../../shops/data/shop.dart';
import '../controllers/products_controller.dart';
import '../data/product.dart';

class ProductFormView extends StatefulWidget {
  const ProductFormView({super.key, required this.controller, this.product});
  final ProductsController controller;
  final Product? product;
  @override
  State<ProductFormView> createState() => _ProductFormViewState();
}

class _ProductFormViewState extends State<ProductFormView> {
  final _first = GlobalKey<FormState>();
  final _second = GlobalKey<FormState>();
  late final TextEditingController _name, _selling, _offer, _quantity, _description;
  int _step = 0;
  int? _category;
  String? _unit;
  bool _available = true, _busy = false, _loading = true;
  String? _error, _categoryError;
  PickedPhoto? _photo;
  List<LookupOption> _categories = [];
  Worker? _shopWorker, _stageWorker;

  bool get editing => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _name = TextEditingController(text: p?.name ?? '');
    _selling = TextEditingController(text: p?.sellingPrice.toStringAsFixed(2) ?? '');
    _offer = TextEditingController(text: p?.offerPrice?.toStringAsFixed(2) ?? '');
    _quantity = TextEditingController(text: p == null ? '' : formatNumber(p.quantity));
    _description = TextEditingController(text: p?.description ?? '');
    _category = p?.categoryId;
    _unit = p?.unit;
    _available = p?.isAvailable ?? true;
    _loadCategories();
    void closeIfAccessLost() {
      final session = widget.controller.session;
      if (mounted && (!session.canManage || session.shop.value?.id != widget.controller.shopId)) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context);
        });
      }
    }
    _shopWorker = ever(widget.controller.session.shop, (_) => closeIfAccessLost());
    _stageWorker = ever(widget.controller.session.stage, (_) => closeIfAccessLost());
  }

  @override
  void dispose() {
    _shopWorker?.dispose();
    _stageWorker?.dispose();
    for (final c in [_name, _selling, _offer, _quantity, _description]) { c.dispose(); }
    super.dispose();
  }

  Future<void> _loadCategories() async {
    setState(() { _loading = true; _categoryError = null; });
    try {
      final records = await widget.controller.repository.categories();
      if (!mounted) return;
      setState(() {
        _categories = records.where((c) => c.active || c.id == widget.product?.categoryId).toList();
        if (_category != null && !_categories.any((c) => c.id == _category)) {
          _categories.add(LookupOption(id: _category!, name: 'Current category', active: false));
        }
        if (_categories.isEmpty) _categoryError = 'No active product categories. Contact the admin.';
      });
    } catch (err) {
      if (mounted) setState(() => _categoryError = errorMessage(err));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool _validateFirst() {
    if (!_first.currentState!.validate()) return false;
    if (_photo == null && (widget.product?.imagePath.isEmpty ?? true)) {
      setState(() => _error = 'Choose a product photograph.');
      return false;
    }
    return true;
  }

  Future<void> _nextOrSave() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    if (editing || _step == 0) {
      if (!_validateFirst()) return;
      if (!editing) { setState(() => _step = 1); return; }
    }
    if (!_second.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final draft = ProductDraft(name: _name.text, categoryId: _category!, description: _description.text,
        sellingPrice: double.parse(_selling.text.trim()),
        offerPrice: _offer.text.trim().isEmpty ? null : double.parse(_offer.text.trim()),
        unit: _unit!, quantity: double.parse(_quantity.text.trim()), isAvailable: _available);
      await widget.controller.save(widget.product, draft, _photo);
      if (mounted) Navigator.pop(context, true);
    } catch (err) {
      if (mounted) setState(() => _error = errorMessage(err));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Delete product?'),
      content: Text('Remove “${widget.product!.name}” from your catalogue?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(ctx, true),
          style: TextButton.styleFrom(foregroundColor: Colors.red), child: const Text('Delete')),
      ],
    ));
    if (confirmed != true || !mounted) return;
    setState(() { _busy = true; _error = null; });
    try {
      await widget.controller.remove(widget.product!);
      if (mounted) Navigator.pop(context, true);
    } catch (err) {
      if (mounted) setState(() => _error = errorMessage(err));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  InputDecoration decoration(String label, IconData icon) =>
    InputDecoration(labelText: label, prefixIcon: Icon(icon, color: AppColors.primary));

  Widget firstForm() => Form(key: _first, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    PhotoField(photo: _photo, existingPath: widget.product?.imagePath, bucket: Schema.productImages,
      enabled: !_busy, onChanged: (p) => setState(() => _photo = p)),
    const SizedBox(height: 18),
    TextFormField(controller: _name, enabled: !_busy, validator: Validators.requiredText,
      decoration: decoration('Product name *', Icons.inventory_2_outlined)),
    const SizedBox(height: 12),
    if (_loading) const LinearProgressIndicator()
    else if (_categoryError != null) ...[
      Notice(_categoryError!), TextButton(onPressed: _loadCategories, child: const Text('Retry categories')),
    ] else DropdownButtonFormField<int>(initialValue: _category, isExpanded: true,
      decoration: decoration('Product category *', Icons.list_alt),
      items: _categories.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name, overflow: TextOverflow.ellipsis))).toList(),
      onChanged: _busy ? null : (v) => setState(() => _category = v),
      validator: (v) => v == null ? 'Select a product category' : null),
    const SizedBox(height: 12),
    LayoutBuilder(builder: (context, constraints) {
      final selling = TextFormField(controller: _selling, enabled: !_busy,
        keyboardType: const TextInputType.numberWithOptions(decimal: true), validator: (v) => Validators.price(v),
        decoration: decoration('Selling price (₹) *', Icons.currency_rupee));
      final offer = TextFormField(controller: _offer, enabled: !_busy,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        validator: (v) => Validators.price(v, optional: true, maximum: double.tryParse(_selling.text.trim())),
        decoration: decoration('Offer price (₹)', Icons.sell_outlined));
      return constraints.maxWidth >= 525
        ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: selling), const SizedBox(width: 12), Expanded(child: offer)])
        : Column(children: [selling, const SizedBox(height: 12), offer]);
    }),
  ]));

  Widget secondForm() => Form(key: _second, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    DropdownButtonFormField<String>(initialValue: _unit, isExpanded: true,
      decoration: decoration('Unit *', Icons.scale_outlined),
      items: Schema.units.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
      onChanged: _busy ? null : (v) => setState(() => _unit = v),
      validator: (v) => v == null ? 'Select a unit' : null),
    const SizedBox(height: 12),
    TextFormField(controller: _quantity, enabled: !_busy, validator: Validators.quantity,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: decoration('Available quantity *', Icons.layers_outlined)),
    const SizedBox(height: 12),
    TextFormField(controller: _description, enabled: !_busy, minLines: 3, maxLines: 6,
      decoration: decoration('Product description', Icons.description_outlined)),
    const SizedBox(height: 22),
    const SectionLabel('Stock status'),
    RadioGroup<bool>(groupValue: _available, onChanged: (v) { if (!_busy && v != null) setState(() => _available = v); },
      child: Column(children: [
        Container(decoration: BoxDecoration(color: _available ? AppColors.pale : Colors.white,
          borderRadius: BorderRadius.circular(12)),
          child: const RadioListTile<bool>(value: true, title: Text('Available (In Stock)'))),
        const SizedBox(height: 6),
        Container(decoration: BoxDecoration(color: !_available ? AppColors.pale : Colors.white,
          borderRadius: BorderRadius.circular(12)),
          child: const RadioListTile<bool>(value: false, title: Text('Out of Stock'))),
      ])),
    const SizedBox(height: 6),
    const Text('Quantity 0 automatically marks a product out of stock.', style: TextStyle(color: AppColors.muted, fontSize: 12)),
  ]));

  @override
  Widget build(BuildContext context) => PopScope(canPop: !_busy, child: Scaffold(
    appBar: AppBar(title: Text(editing ? 'Edit Product' : 'Add Product'), leading: IconButton(
      onPressed: _busy ? null : () {
        if (!editing && _step == 1) setState(() => _step = 0); else Navigator.pop(context);
      }, icon: const Icon(Icons.arrow_back_rounded))),
    body: SafeArea(child: SingleChildScrollView(child: PageWidth(child: Padding(padding: const EdgeInsets.only(top: 8, bottom: 28),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (!editing) ...[
          Row(children: [
            Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(5), child: const LinearProgressIndicator(value: 1, minHeight: 5))),
            const SizedBox(width: 6),
            Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(5), child: LinearProgressIndicator(value: _step == 1 ? 1 : 0, minHeight: 5))),
          ]),
          const SizedBox(height: 10),
          Text(_step == 0 ? 'Product details' : 'Inventory & stock', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 16),
        ],
        if (editing || _step == 0) firstForm(),
        if (editing) const SizedBox(height: 16),
        if (editing || _step == 1) secondForm(),
        if (_error != null) ...[const SizedBox(height: 15), Notice(_error!)],
        const SizedBox(height: 24),
        if (editing) ...[
          Row(children: [
            OutlinedButton.icon(onPressed: _busy ? null : _delete, icon: const Icon(Icons.delete_outline),
              label: const Text('Delete'), style: OutlinedButton.styleFrom(foregroundColor: Colors.red, side: const BorderSide(color: Colors.red))),
            const SizedBox(width: 12),
            Expanded(child: BusyButton(label: 'Update Product', busy: _busy,
              onPressed: _loading || _categoryError != null ? null : _nextOrSave)),
          ]),
        ] else BusyButton(label: _step == 0 ? 'Next' : 'Add Product', busy: _busy,
          onPressed: _loading || _categoryError != null ? null : _nextOrSave),
      ]),
    )))),
  ));
}
