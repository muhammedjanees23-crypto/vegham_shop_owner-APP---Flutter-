import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/config/schema.dart';
import '../../../core/utils/app_error.dart';

class OwnerProfile {
  const OwnerProfile({required this.id, required this.name, required this.phone, required this.role});
  final String id, name, phone, role;
  factory OwnerProfile.fromJson(Map<String, dynamic> row) => OwnerProfile(
    id: row['id'] as String, name: row['full_name'] as String? ?? '',
    phone: row['phone'] as String? ?? '', role: row['role'] as String? ?? '',
  );
}

class AuthRepository {
  AuthRepository(this.client);
  final SupabaseClient client;

  User? get currentUser => client.auth.currentUser;
  Stream<AuthState> get changes => client.auth.onAuthStateChange;
  Future<void> login(String email, String password) async {
    await client.auth.signInWithPassword(email: email.trim(), password: password);
  }
  Future<bool> signup({required String email, required String password, required String name, required String phone}) async {
    final response = await client.auth.signUp(
      email: email.trim(), password: password,
      data: {'full_name': name.trim(), 'phone': phone.trim().replaceAll(' ', '')},
    );
    // Server trigger sets shop_owner; never trust a role from client metadata.
    return response.session != null;
  }
  Future<OwnerProfile> profile(String userId) async {
    final row = await client.from(Schema.profiles).select('id,full_name,phone,role').eq('id', userId).maybeSingle();
    if (row == null) throw const AppException('Your profile was not created. Ask the admin to check the signup trigger, then retry.');
    return OwnerProfile.fromJson(row);
  }
  Future<void> signOut() => client.auth.signOut();
}
