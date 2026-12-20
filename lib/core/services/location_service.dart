import 'package:geolocator/geolocator.dart';
import '../utils/app_error.dart';
import 'package:geocoding/geocoding.dart';

class LocationService {
  Future<Position> currentPosition() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const AppException('Turn on location services, then try again.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const AppException('Location permission is blocked. Enable it in app settings.');
    }
    if (permission != LocationPermission.whileInUse && permission != LocationPermission.always) {
      throw const AppException('Allow location access to capture your shop GPS.');
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 25)),
    );
  }

  Future<String?> getAddress(Position position) async {
  final placemarks = await Geocoding().placemarkFromCoordinates(
  position.latitude,
  position.longitude,
);
  if (placemarks.isEmpty) return null;

  final place = placemarks.first;

  final address = <String?>[
    place.street,
    place.subLocality,
    place.locality,
    place.subAdministrativeArea,
    place.administrativeArea,
    place.postalCode,
    place.country,
  ]
      .whereType<String>()
      .map((value) => value.trim())
      .where((value) => value.isNotEmpty)
      .toSet()
      .join(', ');

  return address.isEmpty ? null : address;
}
}
