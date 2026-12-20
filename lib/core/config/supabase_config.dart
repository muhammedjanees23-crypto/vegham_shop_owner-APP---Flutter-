class SupabaseConfig {
  static const String url = 'https://rxywzibfwpxdwyhasbdd.supabase.co';

  static const String publishableKey =
      'sb_publishable_1759K20zY81xevApae4q7Q_pyo1E9rW';

  static const String key = publishableKey;

  static bool get isConfigured => publishableKey.startsWith('sb_publishable_');
}
