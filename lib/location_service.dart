import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

enum LocationStatus { ok, serviceDisabled, denied, deniedForever, error }

class LocationResult {
  final LocationStatus status;
  final String city;
  final double? latitude;
  final double? longitude;

  const LocationResult({
    required this.status,
    this.city = '',
    this.latitude,
    this.longitude,
  });

  bool get isOk => status == LocationStatus.ok;

  /// Sporočilo za uporabnika, ko lokacije ni bilo mogoče pridobiti.
  String get message => switch (status) {
    LocationStatus.ok => '',
    LocationStatus.serviceDisabled =>
      'Lokacijske storitve so izklopljene. Vklopi jih ali vpiši kraj ročno.',
    LocationStatus.denied =>
      'Dostop do lokacije ni dovoljen. Vpiši kraj ročno.',
    LocationStatus.deniedForever =>
      'Dostop do lokacije je trajno zavrnjen. Dovoli ga v nastavitvah '
          'telefona ali vpiši kraj ročno.',
    LocationStatus.error =>
      'Lokacije ni bilo mogoče pridobiti. Vpiši kraj ročno.',
  };
}

/// Vmesnik, da lahko v testih uporabimo lažno lokacijo.
abstract class LocationProvider {
  Future<LocationResult> getCurrentLocation();
}

/// Pridobi približno lokacijo naprave (brezplačno, brez Google Maps API).
class DeviceLocationProvider implements LocationProvider {
  @override
  Future<LocationResult> getCurrentLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationResult(status: LocationStatus.serviceDisabled);
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        return const LocationResult(status: LocationStatus.denied);
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationResult(status: LocationStatus.deniedForever);
      }

      // Za iskanje oblačil v bližini zadošča približna lokacija
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 15),
        ),
      );

      var city = '';
      try {
        final places = await Geocoding().placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );
        if (places.isNotEmpty) {
          final p = places.first;
          city = (p.locality?.isNotEmpty ?? false)
              ? p.locality!
              : (p.subAdministrativeArea ?? '');
        }
      } catch (_) {
        // Ime kraja ni nujno; uporabnik ga lahko vpiše sam
      }

      return LocationResult(
        status: LocationStatus.ok,
        city: city,
        latitude: roundCoordinate(position.latitude),
        longitude: roundCoordinate(position.longitude),
      );
    } catch (_) {
      return const LocationResult(status: LocationStatus.error);
    }
  }
}

/// Koordinate zaokrožimo na 2 decimalki (približno 1 km), da v bazi
/// ne hranimo natančnega naslova uporabnika.
double roundCoordinate(double value) => (value * 100).roundToDouble() / 100;