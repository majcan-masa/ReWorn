import 'package:reworn/location_service.dart';

/// Lažna lokacija za teste (brez GPS in dovoljenj).
class FakeLocationProvider implements LocationProvider {
  final LocationResult result;
  int calls = 0;

  FakeLocationProvider([
    this.result = const LocationResult(
      status: LocationStatus.ok,
      city: 'Maribor',
      latitude: 46.56,
      longitude: 15.65,
    ),
  ]);

  @override
  Future<LocationResult> getCurrentLocation() async {
    calls++;
    return result;
  }
}