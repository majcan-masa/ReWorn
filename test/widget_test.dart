import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reworn/auth_service.dart';
import 'package:reworn/clothing_service.dart';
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
    clothingService: ClothingService(db: db),
  );

  Future<void> openTab(WidgetTester tester, String label) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  Future<void> addItem(String id, String title, String category) =>
      db.collection('clothingItems').doc(id).set({
        'title': title,
        'category': category,
        'size': 'M',
        'condition': 'Kot novo',
        'location': 'Celje',
        'description': 'Skoraj nenošeno.',
        'ownerName': 'Maša',
        'ownerId': 'u2',
        'createdAt': DateTime(2026, 12, 20),
      });

  testWidgets('prijavljena uporabnica vidi navigacijo in svoj profil', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    for (final label in ['Domov', 'Razišči', 'Dodaj', 'Sporočila', 'Profil']) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.text('Ela Plečko'), findsOneWidget);
    expect(find.text('Maribor'), findsOneWidget);
    expect(find.text('Uporaba lokacije je dovoljena'), findsOneWidget);
  });

  testWidgets('navigacija odpre domači zaslon s kraja uporabnice', (
    tester,
  ) async {
    await addItem('a', 'Modre kavbojke', 'Kavbojke');
    await openTab(tester, 'Domov');

    expect(find.text('Oblačila zate'), findsOneWidget);
    expect(find.text('Maribor'), findsOneWidget);
  });

  testWidgets('urejanje profila shrani podatke v bazo', (tester) async {
    await openTab(tester, 'Profil');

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
    await openTab(tester, 'Profil');

    await tester.ensureVisible(find.text('Odjava'));
    await tester.tap(find.text('Odjava'));
    await tester.pumpAndSettle();

    expect(find.text('Dobrodošla nazaj!'), findsOneWidget);
  });

  testWidgets('filter skupine pokaže vrste oblačil in stare zapise', (
    tester,
  ) async {
    await addItem('a', 'Modre kavbojke', 'Kavbojke');
    await addItem('b', 'Stare hlače', 'Hlače');
    await addItem('c', 'Siv pulover', 'Pulover');
    await openTab(tester, 'Domov');
    expect(find.text('1 / 3'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Hlače'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 2'), findsOneWidget);
  });

  testWidgets('iz prazne skupine se lahko vrneš na vsa oblačila', (
    tester,
  ) async {
    await addItem('a', 'Modre kavbojke', 'Kavbojke');
    await openTab(tester, 'Domov');

    await tester.tap(find.widgetWithText(ChoiceChip, 'Majice'));
    await tester.pumpAndSettle();
    expect(find.text('Trenutno ni oblačil za prikaz.'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Vse'));
    await tester.pumpAndSettle();
    expect(find.text('Modre kavbojke'), findsOneWidget);
  });

  testWidgets('objava shrani izbrano kategorijo in velikost', (tester) async {
    await openTab(tester, 'Dodaj');

    Future<void> tapVisible(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tester.enterText(find.byType(TextField).first, 'Bele superge');
    await tester.pumpAndSettle();

    // Brez kategorije objava ni mogoča.
    await tapVisible(find.text('Objavi oblačilo'));
    expect(find.text('Izberi kategorijo oblačila.'), findsOneWidget);
    expect((await db.collection('clothingItems').get()).docs, isEmpty);
    await tester.pumpAndSettle(const Duration(seconds: 5));

    await tapVisible(find.byKey(const Key('categoryField')));
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('category-Superge')),
      150,
      scrollable: find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(Scrollable),
      ),
    );
    await tapVisible(find.byKey(const ValueKey('category-Superge')));
    expect(find.text('Superge'), findsOneWidget);
    expect(find.text('35'), findsOneWidget);

    await tapVisible(find.text('Objavi oblačilo'));

    final docs = (await db.collection('clothingItems').get()).docs;
    expect(docs.single.data()['category'], 'Superge');
    expect(docs.single.data()['size'], '35');
    expect(docs.single.data()['ownerId'], 'u1');
  });

  for (final tab in ['Domov', 'Razišči']) {
    testWidgets('tap na oblačilo odpre podrobnosti ($tab)', (tester) async {
      await addItem('a', 'Modre kavbojke', 'Kavbojke');
      await openTab(tester, tab);

      await tester.tap(find.text('Modre kavbojke'));
      await tester.pumpAndSettle();

      expect(find.text('Podrobnosti'), findsOneWidget);
      expect(find.text('Hlače · Kavbojke'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Podrobnosti'), findsNothing);
    });
  }
}
