# Vegham Delivery — Shop Owner Portal

Flutter Android/iOS source project for the Vegham Delivery practical assessment.
Uses the supplied green mobile UI reference and the existing Admin Panel's Supabase backend.

## Build prerequisites

- Flutter 3.38.x / Dart 3.10 recommended (minimum Flutter 3.35).
- Android SDK and JDK 17; Android minSdk 24. Run `flutter doctor`.
- iOS builds require macOS and Xcode. The setup scripts create both native platform folders.
- The Supabase project's **publishable** key (or legacy **anon** JWT). Never use a service role/secret key.

The Flutter SDK was not available in the authoring workspace, so this archive contains the complete application source, dependencies, native generation/permission scripts, and test source instead of generated platform scaffolding, a prebuilt APK, or a compiled iOS bundle. No database migrations are needed or included.

## 1. Windows (VS Code)

Extract the archive, open the extracted `vegham_shop_owner` directory in VS Code, and open its PowerShell terminal:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\setup.ps1
```

The script creates `android/`, `ios/`, and `.metadata` from the locally installed Flutter SDK in a temporary folder, copies only missing native folders, sets Android location/network permissions and minSdk 24, adds iOS camera/photo/location explanations, then installs dependencies. It never replaces your Dart source. If you already have native folders, the script preserves them but patches their permissions.

If Flutter is managed through FVM, ensure the chosen Flutter SDK is on PATH when running the script (or temporarily change the `flutter` command in it to `fvm flutter`).

## 2. Configure Supabase

Go to the same Supabase project you used for the admin application. Copy its public publishable key from project settings (legacy anon key is also supported).

```powershell
Copy-Item config.example.json config.local.json
```

Open `config.local.json`, replace `YOUR_PUBLISHABLE_KEY`, and keep the existing URL if it is still your project. If you use the legacy anon JWT, remove the publishable key field and add `SUPABASE_ANON_KEY` instead.

The local config file is gitignored. These are public client credentials protected by RLS; do not include administrative credentials or passwords.

## 3. Run on Android

```powershell
flutter devices
flutter analyze
flutter test
flutter run --dart-define-from-file=config.local.json
```

Alternatively:

```powershell
flutter run --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

The app shows a setup screen if the client key is missing or invalid. It rejects secret keys and non-anon legacy JWTs. The application uses the existing Supabase URL by default, but it can be overridden with `SUPABASE_URL`.

## 4. macOS / iOS

```bash
python3 tool/setup.py
cp config.example.json config.local.json
# Replace the placeholder with the public client key.
flutter doctor
flutter devices
flutter run --dart-define-from-file=config.local.json
```

Use a real device for camera and GPS tests. Configure signing and the iOS bundle identifier in Xcode as necessary. The geolocator plugin uses foreground/when-in-use location only; for CocoaPods projects, follow the package's iOS setup for the `BYPASS_PERMISSION_LOCATION_ALWAYS=1` preprocessor definition in the existing Podfile post-install hook if required. No background location capability is required. See https://pub.dev/packages/geolocator.

## 5. Architecture

```
lib/
  main.dart
  app/
    app_binding.dart              GetX dependency injection
    session_gate.dart             authentication, role & approval navigation
  core/
    config/                      Supabase and schema constants
    theme/                       green palette, Inter typography, inputs
    services/                    GPS and private image uploads/signing
    utils/                       validation and error handling
    widgets/                     shared form and UI components
  features/
    auth/
      data/                      authentication and owner profile repository
      controllers/               session / shop status view model
      views/                     welcome, login, signup
    shops/
      data/                      models, shop and lookup repository
      views/                     registration and status timeline
    products/
      data/                      models, product repository
      controllers/               catalogue view model and filtered state
      views/                     catalogue and add/edit form
    dashboard/
      views/                     home dashboard, navigation, profile
test/                            validator and model unit tests
tool/setup.py                    macOS/Linux native generation
setup.ps1                        Windows native generation
```

- GetX manages DI and reactive view models. Input controllers belong to their widgets.
- Supabase Auth preserves sessions; the gate reads the server-side profile role and owner-scoped shops.
- Shop categories, product categories and delivery zones are loaded from active database rows, not hardcoded zone names.
- Realtime streams update owner-shop approval and product state, with explicit refresh as a fallback.
- Images use private Storage paths and signed URLs. The app does not make any bucket public.
- Inter regular, bold and italic fonts are bundled locally with their SIL Open Font License, so text does not require runtime font downloads.

## 6. Existing backend contract

| Table | Fields read/written |
|---|---|
| profiles | id, full_name, phone, role |
| shops | id, owner_id, owner_name, shop_name, mobile_number, email, category_id, zone_id, address, image_url, latitude, longitude, approval_status, is_active, created_at |
| shop_categories | id, name, is_active |
| delivery_zones | id, zone_number, name, is_active |
| products | id, shop_id, category_id, name, description, image_url, selling_price, offer_price, unit, quantity, is_available, created_at |
| product_categories | id, name, is_active |

- The existing signup trigger must create `profiles` with the role `shop_owner`, using metadata `full_name` and `phone`.
- Signup uses email and password. If email confirmation is enabled, confirm the link in your inbox and manually return to the app to sign in.
- New registrations insert `approval_status='pending'` and `is_active=false`.
- An admin approves, then activates the shop. Only approved + active shops can manage products.
- Product units: kg, gram, litre, ml, piece, packet, box, dozen.
- Selling price must be positive; offer price is optional and positive and cannot exceed selling price. Quantity is numeric, non-negative, up to 3 decimal places.
- Private bucket `shop-images`: `owner_uuid/shop_uuid/shop_photo.<ext>`.
- Private bucket `product-images`: `owner_uuid/shop_uuid/product_uuid.<ext>`; replacement photos get a new UUID filename.
- Images must be JPEG, PNG or WebP, maximum 5 MB. Database `image_url` stores the object path, not a signed URL.

The owner is not allowed to self-approve or activate the shop, nor assign admin roles. The app never bypasses RLS. The existing database policies must enforce owner identity and active/approved status for all product operations, including DELETE. If a DELETE policy is absent, the app reports the denial; the administrator must decide whether to add one.

## 7. UI and scope

The supplied design reference is included in `docs/ui_reference.webp` for comparison. The reference is implemented using the Vegham green palette, native illustrations, compact forms, two-stage add product flow, approval timeline, dashboard cards, searchable/filterable list, stock switches, edit/delete, and read-only shop profile. Actual product/shop photos come from users and Supabase, not sample screenshots. GPS displays actual captured coordinates rather than a decorative fake map.

Differences from the reference: email login rather than phone/password; signup is followed by the shop details form; no Google sign-in, password reset, order features, notification bell, or live map because these were not part of the agreed backend/assessment scope. Profile changes are handled by the admin until owner update policies are verified. Only one new shop is registered through the app per account; when existing accounts have multiple shops, a selector switches between them.

Photo upload precedes the database write. With the existing upload-only storage rules, a failed insert or image replacement may leave unused objects. Do not broaden Storage permissions without review; the admin can clean those objects up.

## 8. Validation and test plan

The source was inspected, but the Flutter SDK and live authenticated backend were unavailable for compilation and end-to-end tests. Run `flutter analyze` and `flutter test` first. Follow TEST_CHECKLIST.md for the practical assessment workflow. Native OS builds and actual storage/Realtime/RLS behavior still require local testing.
