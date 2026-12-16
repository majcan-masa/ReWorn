import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Registracija novega uporabnika
  Future<User?> register({
    required String email,
    required String password,
  }) async {
    try {
      final result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      return result.user;
    } on FirebaseAuthException catch (e) {
      print('Napaka pri registraciji: ${e.message}');
      rethrow;
    }
  }

  // Prijava obstoječega uporabnika
  Future<User?> login({
    required String email,
    required String password,
  }) async {
    try {
      final result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      return result.user;
    } on FirebaseAuthException catch (e) {
      print('Napaka pri prijavi: ${e.message}');
      rethrow;
    }
  }
  
  // Odjava uporabnika
  Future<void> logout() async {
    await _auth.signOut();
  }
}
