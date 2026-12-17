import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reworn/auth_service.dart';
import 'package:reworn/main.dart';
import 'fakes.dart';

void main() {
  late FakeFirebaseFirestore db;
  late MockFirebaseAuth auth;
  final user = MockUser(uid: 'u1', email: 'ela@student.um.si');

  setUp(() async {
    db = FakeFirebaseFirestore();
    auth = MockFirebaseAuth(mockUser: user, signedIn: true);
    await db.collection('users').doc('u1').set({
      'uid': 'u1',
      'username': 'ela',
      'name': 'Ela Plečko',
      'location': 'Maribor',
      'locationConsent': true,
    });
  });

  Widget app() => ReWornApp(
    authService: AuthService(auth: auth, db: db),
    locationProvider: FakeLocationProvider(),
  );

  testWidgets('prijavljena uporabnica vidi navigacijo in svoj profil', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    for (final label in ['Domov', 'Razišči', 'Dodaj', 'Sporočila', 'Profil']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('Ela Plečko'), findsOneWidget);
    expect(find.text('Maribor'), findsOneWidget);
    expect(find.text('Uporaba lokacije je dovoljena'), findsOneWidget);
  });

  testWidgets('navigacija odpre domači zaslon s kraja uporabnice', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Domov'));
    await tester.pumpAndSettle();

    expect(find.text('Oblačila zate'), findsOneWidget);
    expect(find.text('Maribor in okolica'), findsOneWidget);
  });

  testWidgets('urejanje profila shrani podatke v bazo', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Uredi profil'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('editLocation')), 'Ljubljana');
    await tester.tap(find.text('Shrani'));
    await tester.pumpAndSettle();

    final doc = await db.collection('users').doc('u1').get();
    expect(doc.data()!['location'], 'Ljubljana');
    expect(find.text('Ljubljana'), findsOneWidget);
  });

  testWidgets('odjava vrne na prijavni zaslon', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Odjava'));
    await tester.tap(find.text('Odjava'));
    await tester.pumpAndSettle();

    expect(find.text('Dobrodošla nazaj!'), findsOneWidget);
  });
}

