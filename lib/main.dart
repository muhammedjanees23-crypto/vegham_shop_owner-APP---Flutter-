import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app/app_binding.dart';
import 'app/session_gate.dart';
import 'core/config/supabase_config.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    final license = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(['Inter'], license);
  });
  if (!SupabaseConfig.isConfigured) {
    runApp(
      const SetupApp(
        message:
            'Invalid Supabase configuration. Please contact the administrator.',
      ),
    );
    return;
  }
  try {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.key,
    );
    runApp(const VeghamApp());
  } catch (_) {
    runApp(
      const SetupApp(
        message:
            'Supabase initialization failed. Verify your project URL and publishable key, then restart.',
      ),
    );
  }
}

class VeghamApp extends StatelessWidget {
  const VeghamApp({super.key});
  @override
  Widget build(BuildContext context) => GetMaterialApp(
    title: 'Vegham Delivery',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light(),
    initialBinding: AppBinding(),
    home: const SessionGate(),
  );
}

class SetupApp extends StatelessWidget {
  const SetupApp({super.key, required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true, colorSchemeSeed: AppColors.primary),
    home: Scaffold(
      body: SafeArea(
        child: EmptyState(
          icon: Icons.settings_outlined,
          title: 'Connect Supabase',
          message: message,
        ),
      ),
    ),
  );
}
