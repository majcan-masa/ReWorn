import 'package:cloud_firestore/cloud_firestore.dart';

/// Profil uporabnika, kot je shranjen v Firestore (`users/{uid}`).
class UserProfile {
  final String uid;
  final String username;
  final String name;
  final String location;
  final String? photoBase64;
  final bool locationConsent;
  final GeoPoint? geo;

  const UserProfile({
    required this.uid,
    required this.username,
    this.name = '',
    this.location = '',
    this.photoBase64,
    this.locationConsent = false,
    this.geo,
  });

  factory UserProfile.fromMap(String uid, Map<String, dynamic> data) {
    return UserProfile(
      uid: uid,
      username: data['username'] as String? ?? '',
      name: data['name'] as String? ?? '',
      location: data['location'] as String? ?? '',
      photoBase64: data['photoBase64'] as String?,
      locationConsent: data['locationConsent'] as bool? ?? false,
      geo: data['geo'] as GeoPoint?,
    );
  }

  /// Ime za prikaz: če uporabnik še ni vpisal imena, pokažemo uporabniško ime.
  String get displayName => name.isNotEmpty ? name : username;
}
