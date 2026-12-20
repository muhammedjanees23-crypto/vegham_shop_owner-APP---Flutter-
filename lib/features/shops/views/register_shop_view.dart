import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:geolocator/geolocator.dart';
import '../../../core/config/schema.dart';
import '../../../core/services/location_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/app_error.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/photo_widgets.dart';
import '../../auth/controllers/session_controller.dart';
import '../data/shop.dart';
import '../data/shop_repository.dart';

class RegisterShopView extends StatefulWidget {
  const RegisterShopView({super.key});
  @override
  State<RegisterShopView> createState() => _RegisterShopViewState();
}

class _RegisterShopViewState extends State<RegisterShopView> {
  final session = Get.find<SessionController>();
  final _form = GlobalKey<FormState>();
  late final TextEditingController _owner, _shop, _phone, _email, _address;
  List<LookupOption> _categories = [], _zones = [];
  int? _category, _zone;
  Position? _position;
  PickedPhoto? _photo;
  String? _locationName;
  String? _error, _lookupError;
  bool _loading = true, _saving = false, _locating = false;

  @override
  void initState() {
    super.initState();
    _owner = TextEditingController(text: session.profile.value?.name ?? '');
    _phone = TextEditingController(text: session.profile.value?.phone ?? '');
    _email = TextEditingController(text: session.email);
    _shop = TextEditingController();
    _address = TextEditingController();
    _loadLookups();
  }

  @override
  void dispose() {
    for (final c in [_owner, _shop, _phone, _email, _address]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadLookups() async {
    setState(() {
      _loading = true;
      _lookupError = null;
    });
    try {
      final repository = Get.find<ShopRepository>();
      final results = await Future.wait([
        repository.categories(),
        repository.zones(),
      ]);
      if (!mounted) return;
      setState(() {
        _categories = results[0].where((x) => x.active).toList();
        _zones = results[1].where((x) => x.active).toList();
        if (_categories.isEmpty || _zones.isEmpty) {
          _lookupError =
              'No active shop categories or zones. Ask the admin to configure them.';
        }
      });
    } catch (err) {
      if (mounted) setState(() => _lookupError = errorMessage(err));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _locate() async {
    if (_locating) return;

    setState(() {
      _locating = true;
      _error = null;
      _locationName = null;
    });

    try {
      final service = Get.find<LocationService>();
      final position = await service.currentPosition();

      if (!mounted) return;

      setState(() => _position = position);

      try {
        final address = await service
            .getAddress(position)
            .timeout(const Duration(seconds: 15));

        if (!mounted) return;

        setState(() => _locationName = address);

        if (address != null && _address.text.trim().isEmpty) {
          _address.text = address;
        }
      } catch (_) {
        if (mounted) {
          setState(() {
            _locationName = 'Address unavailable';
          });
        }
      }
    } catch (err) {
      if (mounted) {
        setState(() => _error = errorMessage(err));
      }
    } finally {
      if (mounted) {
        setState(() => _locating = false);
      }
    }
  }

  Future<void> _submit() async {
    if (_saving || !_form.currentState!.validate()) return;
    if (_photo == null || _position == null) {
      setState(
        () =>
            _error = 'Add a shop photograph and capture GPS before submitting.',
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    FocusScope.of(context).unfocus();
    try {
      await session.register(
        ShopDraft(
          ownerName: _owner.text,
          name: _shop.text,
          mobile: _phone.text,
          email: _email.text,
          categoryId: _category!,
          zoneId: _zone!,
          address: _address.text,
          latitude: _position!.latitude,
          longitude: _position!.longitude,
        ),
        _photo!,
      );
    } catch (err) {
      if (mounted) setState(() => _error = errorMessage(err));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration decoration(String label, IconData icon) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: AppColors.primary),
  );
  Widget field(
    TextEditingController c,
    String label,
    IconData icon, {
    String? Function(String?)? validator,
    TextInputType? keyboard,
    List<TextInputFormatter>? inputFormatters,
    bool autocorrect = true,
    int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: c,
      enabled: !_saving,
      minLines: lines,
      maxLines: lines,
      keyboardType: keyboard,
      inputFormatters: inputFormatters,
      autocorrect: autocorrect,
      validator: validator ?? Validators.requiredText,
      decoration: decoration(label, icon),
      autovalidateMode: AutovalidateMode.onUserInteraction,
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const BrandMark(),
      actions: [
        IconButton(
          tooltip: 'Sign out',
          onPressed: _saving
              ? null
              : () async {
                  try {
                    await session.signOut();
                  } catch (e) {
                    if (context.mounted) notifyUser(context, errorMessage(e));
                  }
                },
          icon: const Icon(Icons.logout),
        ),
      ],
    ),
    body: SafeArea(
      child: SingleChildScrollView(
        child: PageWidth(
          child: Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 28),
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Heading(
                    'Register Your Shop',
                    subtitle: 'Create your shop account on Vegham',
                  ),
                  const SizedBox(height: 20),
                  field(_owner, 'Owner name *', Icons.person_outline),
                  field(_shop, 'Shop name *', Icons.storefront_outlined),
                  field(
                    _phone,
                    'Mobile number *',
                    Icons.phone_outlined,
                    validator: Validators.mobile,
                    keyboard: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                  ),
                  field(
                    _email,
                    'Email address *',
                    Icons.mail_outline,
                    validator: Validators.email,
                    keyboard: TextInputType.emailAddress,
                    autocorrect: false,
                    inputFormatters: [
                      FilteringTextInputFormatter.deny(RegExp(r'\s')),
                    ],
                  ),
                  if (_loading)
                    const LinearProgressIndicator()
                  else if (_lookupError != null) ...[
                    Notice(_lookupError!),
                    TextButton(
                      onPressed: _loadLookups,
                      child: const Text('Retry categories & zones'),
                    ),
                  ] else ...[
                    DropdownButtonFormField<int>(
                      initialValue: _category,
                      isExpanded: true,
                      decoration: decoration(
                        'Shop category *',
                        Icons.grid_view,
                      ),
                      items: _categories
                          .map(
                            (c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(c.name),
                            ),
                          )
                          .toList(),
                      onChanged: _saving
                          ? null
                          : (v) => setState(() => _category = v),
                      validator: (v) =>
                          v == null ? 'Select a shop category' : null,
                    ),
                    const SizedBox(height: 12),
                  ],
                  field(
                    _address,
                    'Shop address *',
                    Icons.location_on_outlined,
                    lines: 3,
                  ),
                  if (!_loading && _lookupError == null) ...[
                    DropdownButtonFormField<int>(
                      initialValue: _zone,
                      isExpanded: true,
                      decoration: decoration(
                        'Delivery zone *',
                        Icons.map_outlined,
                      ),
                      items: _zones
                          .map(
                            (z) => DropdownMenuItem(
                              value: z.id,
                              child: Text(
                                z.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: _saving
                          ? null
                          : (v) => setState(() => _zone = v),
                      validator: (v) =>
                          v == null ? 'Select a delivery zone' : null,
                    ),
                    const SizedBox(height: 20),
                  ],
                  const SectionLabel('Shop photograph *'),
                  PhotoField(
                    photo: _photo,
                    enabled: !_saving,
                    bucket: Schema.shopImages,
                    onChanged: (p) => setState(() => _photo = p),
                  ),
                  const SizedBox(height: 24),
                  const SectionLabel('GPS location *'),
                  Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          height: 95,
                          decoration: BoxDecoration(
                            color: AppColors.pale,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Icon(
                              _position == null
                                  ? Icons.location_searching_rounded
                                  : Icons.location_on_rounded,
                              color: AppColors.primary,
                              size: 48,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _position == null
                              ? 'Capture your shop’s current GPS location'
                              : 'Location captured',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        if (_position != null) ...[
                          const SizedBox(height: 8),

                          Text(
                            _locationName ?? 'Finding address...',
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),

                          const SizedBox(height: 6),

                          Text(
                            'Latitude: ${_position!.latitude.toStringAsFixed(6)}',
                            style: const TextStyle(color: AppColors.muted),
                          ),

                          Text(
                            'Longitude: ${_position!.longitude.toStringAsFixed(6)}',
                            style: const TextStyle(color: AppColors.muted),
                          ),
                        ],
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: _saving || _locating ? null : _locate,
                          icon: Icon(
                            _position == null
                                ? Icons.my_location
                                : Icons.refresh,
                          ),
                          label: Text(
                            _locating
                                ? 'Getting location…'
                                : _position == null
                                ? 'Capture location'
                                : 'Capture again',
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 14),
                    Notice(_error!),
                  ],
                  const SizedBox(height: 24),
                  BusyButton(
                    label: 'Submit Registration',
                    busy: _saving,
                    onPressed: _loading || _lookupError != null || _locating
                        ? null
                        : _submit,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Your shop must be approved and activated by the admin before you add products.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
