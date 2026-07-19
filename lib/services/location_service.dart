import 'package:geolocator/geolocator.dart';

class LocationService {
  /// Returns current position. Throws user-friendly messages on failure.
  Future<Position> getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('GPS is off. Turn on location in quick settings.');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception(
          'Location permission denied.\n\n'
          'How to fix:\n'
          '1. Open Settings → Apps → Attendance AI → Permissions\n'
          '2. Tap "Location" → "Allow only while using the app"\n'
          '3. Come back and try again'
        );
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception(
        'Location permission permanently denied.\n\n'
        'How to fix:\n'
        '1. Open Settings → Apps → Attendance AI → Permissions\n'
        '2. Tap "Location" → "Allow only while using the app"\n'
        '3. Come back and try again'
      );
    }

    try {
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
    } catch (e) {
      throw Exception('Could not get location. Make sure GPS is on and try again.');
    }
  }

  static double calculateDistance(
    double lat1, double lng1,
    double lat2, double lng2,
  ) {
    return Geolocator.distanceBetween(lat1, lng1, lat2, lng2);
  }

  static bool isWithinRadius({
    required double studentLat,
    required double studentLng,
    required double professorLat,
    required double professorLng,
    double radiusMeters = 100,
  }) {
    final distance = calculateDistance(
      studentLat, studentLng,
      professorLat, professorLng,
    );
    return distance <= radiusMeters;
  }
}
