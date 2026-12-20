import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../utils/app_error.dart';

class PickedPhoto {
  const PickedPhoto(this.bytes, this.extension, this.mime);
  final Uint8List bytes;
  final String extension;
  final String mime;
  static Future<PickedPhoto> fromFile(XFile file) async {
    if (await file.length() > 5 * 1024 * 1024) {
      throw const AppException('Choose a photo smaller than 5 MB.');
    }
    final bytes = await file.readAsBytes();
    if (bytes.length >= 3 && bytes[0] == 255 && bytes[1] == 216 && bytes[2] == 255) {
      return PickedPhoto(bytes, 'jpg', 'image/jpeg');
    }
    if (bytes.length >= 8 && bytes[0] == 137 && bytes[1] == 80 && bytes[2] == 78 && bytes[3] == 71) {
      return PickedPhoto(bytes, 'png', 'image/png');
    }
    if (bytes.length >= 12 && String.fromCharCodes(bytes.take(4)) == 'RIFF' &&
        String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP') {
      return PickedPhoto(bytes, 'webp', 'image/webp');
    }
    throw const AppException('Choose a JPEG, PNG or WebP image.');
  }
}

class StorageService {
  StorageService(this.client);
  final SupabaseClient client;

  Future<String> upload(String bucket, String stem, PickedPhoto photo) async {
    final path = '$stem.${photo.extension}';
    await client.storage.from(bucket).uploadBinary(path, photo.bytes,
      fileOptions: FileOptions(contentType: photo.mime, upsert: false));
    return path;
  }

  // Existing database stores private bucket object paths, not expiring URLs.
  Future<String> signedUrl(String bucket, String path) async {
    final uri = Uri.tryParse(path);
    if (uri != null && uri.hasScheme) {
      throw const AppException('Stored image is not a private object path.');
    }
    return client.storage.from(bucket).createSignedUrl(path, 900);
  }
}
