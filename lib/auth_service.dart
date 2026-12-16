import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'user_profile.dart';

class UsernameTakenException implements Exception {}

class LocationConsentRequiredException implements Exception {}

/// Vsa komunikacija s Firebase Auth in Firestore za uporabnike.
///
/// Firebase instanci lahko podamo v konstruktorju, zato lahko v testih
/// uporabimo lažni (mock) Firebase brez interneta.
class AuthService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  AuthService({FirebaseAuth? auth, FirebaseFirestore? db})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _usernames =>
      _db.collection('usernames');

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  /// Spremlja profil uporabnika v živo (null, dokler dokument ne obstaja).
  Stream<UserProfile?> profileStream(String uid) =>
      _users.doc(uid).snapshots().map((doc) {
        final data = doc.data();
        return data == null ? null : UserProfile.fromMap(uid, data);
      });

  // Registracija novega uporabnika
  Future<User?> register({
    required String email,
    required String password,
    required String username,
    required bool locationConsent,
    required String city,
    double? latitude,
    double? longitude,
    String? photoBase64,
  }) async {
    // Brez privolitve za uporabo lokacije registracija ni mogoča
    if (!locationConsent) throw LocationConsentRequiredException();

    // Dokument z ID-jem = uporabniško ime zagotavlja unikatnost
    final nameRef = _usernames.doc(username);

    // Preverimo PRED ustvarjanjem računa
    if ((await nameRef.get()).exists) throw UsernameTakenException();

    final result = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = result.user;
    if (user == null) return null;

    try {
      // Transakcija: če dva hkrati izbereta isto ime, uspe samo eden
      await _db.runTransaction((tx) async {
        if ((await tx.get(nameRef)).exists) throw UsernameTakenException();

        tx.set(nameRef, {'uid': user.uid});
        tx.set(_users.doc(user.uid), {
          'uid': user.uid,
          'name': '',
          'username': username,
          'location': city.trim(),
          'photoBase64': photoBase64,
          'locationConsent': true,
          'locationConsentAt': FieldValue.serverTimestamp(),
          'locationSource': latitude != null && longitude != null
              ? 'gps'
              : 'manual',
          'geo': latitude != null && longitude != null
              ? GeoPoint(latitude, longitude)
              : null,
          'createdAt': FieldValue.serverTimestamp(),
        });
      });
    } catch (e) {
      // Ne pustimo računa brez profila
      await user.delete();
      rethrow;
    }

    return user;
  }

  // Prijava obstoječega uporabnika
  Future<User?> login({required String email, required String password}) async {
    final result = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return result.user;
  }

  // Odjava uporabnika
  Future<void> logout() => _auth.signOut();

  // --- UREJANJE PROFILA ---

  Future<void> updateProfile(
    String uid, {
    required String name,
    required String location,
  }) => _users.doc(uid).update({
    'name': name.trim(),
    'location': location.trim(),
  });

  Future<void> updatePhoto(String uid, String? photoBase64) =>
      _users.doc(uid).update({'photoBase64': photoBase64});
}
