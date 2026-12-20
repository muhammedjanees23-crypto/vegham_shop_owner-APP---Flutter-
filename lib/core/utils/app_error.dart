import 'dart:async';
import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';

class AppException implements Exception {
  const AppException(this.message);
  final String message;
  @override
  String toString() => message;
}

String errorMessage(Object error) {
  if (error is AppException) return error.message;
  if (error is AuthException) return error.message;
  if (error is SocketException || error is TimeoutException) {
    return 'Connection unavailable or timed out. Please try again.';
  }
  if (error is PostgrestException) {
    if (error.code == '42501') return 'Permission denied. Check your approval status and the backend access policies.';
    if (error.code == '23505') return 'This record already exists. Refresh and try again.';
    if (error.code == '23514') return 'One of the values is not allowed by the database.';
    return 'Database request failed: ${error.message}';
  }
  if (error is StorageException) return 'Image storage: ${error.message}';
  return 'Something went wrong. Please try again.';
}
