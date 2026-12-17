import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reworn/auth_screen.dart';
import 'package:reworn/auth_service.dart';
import 'package:reworn/location_service.dart';

import 'fakes.dart';

void main() {
  late FakeFirebaseFirestore db;
  late MockFirebaseAuth auth;

  setUp(() {
    db = FakeFirebaseFirestore();
    auth = MockFirebaseAuth();
  });

  Widget app(LocationProvider location) => MaterialApp(
    home: AuthScreen(
      authService: AuthService(auth: auth, db: db),
      locationProvider: location,
    ),
  );

  Future<void> openRegistration(WidgetTester tester) async {
    await tester.tap(find.text('Še nimaš računa? Registriraj se'));
    await tester.pumpAndSettle();
  }

  Future<void> fillForm(WidgetTester tester) async {
    await tester.enterText(find.byKey(const Key('usernameField')), 'Ela');
    await tester.enterText(
      find.byKey(const Key('emailField')),
      'ela@student.um.si',
    );
    await tester.enterText(find.byKey(const Key('passwordField')), 'Geslo123');
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.ensureVisible(find.byKey(const Key('submitButton')));
    await tester.tap(find.byKey(const Key('submitButton')));
    await tester.pumpAndSettle();
  }

  testWidgets('začetni zaslon je prijava', (tester) async {
    await tester.pumpWidget(app(FakeLocationProvider()));

    expect(find.text('Dobrodošla nazaj!'), findsOneWidget);
    expect(find.text('Prijava'), findsOneWidget);
    expect(find.byKey(const Key('locationConsent')), findsNothing);
  });

  testWidgets('registracija prikaže privolitev za lokacijo', (tester) async {
    await tester.pumpWidget(app(FakeLocationProvider()));
    await openRegistration(tester);

    expect(find.text('Ustvari svoj ReWorn račun'), findsOneWidget);
    expect(find.text('Strinjam se z uporabo moje lokacije'), findsOneWidget);
  });

  testWidgets('brez privolitve registracija ni mogoča', (tester) async {
    await tester.pumpWidget(app(FakeLocationProvider()));
    await openRegistration(tester);
    await fillForm(tester);
    await submit(tester);

    expect(
      find.text('Za registracijo se moraš strinjati z uporabo lokacije.'),
      findsOneWidget,
    );
    expect(auth.currentUser, isNull);
  });

  testWidgets('privolitev izpolni kraj in registracija uspe', (tester) async {
    final location = FakeLocationProvider();
    await tester.pumpWidget(app(location));
    await openRegistration(tester);
    await fillForm(tester);

    await tester.ensureVisible(find.byKey(const Key('locationConsent')));
    await tester.tap(find.byKey(const Key('locationConsent')));
    await tester.pumpAndSettle();

    expect(location.calls, 1);
    expect(find.text('Maribor'), findsOneWidget);

    await submit(tester);

    final uid = auth.currentUser!.uid;
    final profile = (await db.collection('users').doc(uid).get()).data()!;
    expect(profile['username'], 'ela');
    expect(profile['location'], 'Maribor');
    expect(profile['locationConsent'], isTrue);
  });

  testWidgets('zavrnjeno dovoljenje: uporabnik vpiše kraj ročno', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        FakeLocationProvider(
          const LocationResult(status: LocationStatus.denied),
        ),
      ),
    );
    await openRegistration(tester);
    await fillForm(tester);

    await tester.ensureVisible(find.byKey(const Key('locationConsent')));
    await tester.tap(find.byKey(const Key('locationConsent')));
    await tester.pumpAndSettle();
    expect(
      find.text('Dostop do lokacije ni dovoljen. Vpiši kraj ročno.'),
      findsOneWidget,
    );

    await tester.enterText(find.byKey(const Key('cityField')), 'Celje');
    await submit(tester);

    final uid = auth.currentUser!.uid;
    final profile = (await db.collection('users').doc(uid).get()).data()!;
    expect(profile['location'], 'Celje');
    expect(profile['locationSource'], 'manual');
  });
}
