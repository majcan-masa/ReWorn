import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reworn/auth_service.dart';

void main() {
  late FakeFirebaseFirestore db;
  late MockFirebaseAuth auth;
  late AuthService service;

  setUp(() {
    db = FakeFirebaseFirestore();
    auth = MockFirebaseAuth();
    service = AuthService(auth: auth, db: db);
  });

  Future<void> registerEla({
    String username = 'ela',
    bool consent = true,
    double? lat = 46.56,
    double? lng = 15.65,
  }) => service.register(
    email: '$username@student.um.si',
    password: 'Geslo123',
    username: username,
    locationConsent: consent,
    city: 'Maribor',
    latitude: lat,
    longitude: lng,
  );

  test('registracija ustvari profil s privolitvijo in lokacijo', () async {
    await registerEla();

    final uid = auth.currentUser!.uid;
    final profile = (await db.collection('users').doc(uid).get()).data()!;
    expect(profile['username'], 'ela');
    expect(profile['location'], 'Maribor');
    expect(profile['locationConsent'], isTrue);
    expect(profile['locationSource'], 'gps');
    expect(profile['geo'], const GeoPoint(46.56, 15.65));

    final name = await db.collection('usernames').doc('ela').get();
    expect(name.data()!['uid'], uid);
  });

  test('brez GPS se kraj shrani kot ročno vpisan', () async {
    await registerEla(lat: null, lng: null);

    final uid = auth.currentUser!.uid;
    final profile = (await db.collection('users').doc(uid).get()).data()!;
    expect(profile['locationSource'], 'manual');
    expect(profile['geo'], isNull);
  });

  test(
    'registracija brez privolitve vrže napako in ne ustvari računa',
    () async {
      await expectLater(
        registerEla(consent: false),
        throwsA(isA<LocationConsentRequiredException>()),
      );
      expect(auth.currentUser, isNull);
      expect((await db.collection('users').get()).docs, isEmpty);
    },
  );

  test('zasedeno uporabniško ime vrže UsernameTakenException', () async {
    await db.collection('usernames').doc('ela').set({'uid': 'nekdo'});

    await expectLater(registerEla(), throwsA(isA<UsernameTakenException>()));
  });

  test('profileStream pretvori dokument v UserProfile', () async {
    await db.collection('users').doc('u1').set({
      'username': 'ela',
      'name': '',
      'location': 'Maribor',
      'locationConsent': true,
      'geo': const GeoPoint(46.56, 15.65),
    });

    final profile = await service.profileStream('u1').first;
    expect(profile!.username, 'ela');
    expect(profile.displayName, 'ela');
    expect(profile.location, 'Maribor');
    expect(profile.locationConsent, isTrue);
    expect(profile.geo, const GeoPoint(46.56, 15.65));
  });

  test('profileStream vrne null, če profila še ni', () async {
    expect(await service.profileStream('ni-ga').first, isNull);
  });

  test('urejanje profila shrani ime in kraj', () async {
    await registerEla();
    final uid = auth.currentUser!.uid;

    await service.updateProfile(uid, name: ' Ela P. ', location: 'Ljubljana');

    final profile = await service.profileStream(uid).first;
    expect(profile!.name, 'Ela P.');
    expect(profile.location, 'Ljubljana');
    expect(profile.displayName, 'Ela P.');
  });

  test('prijava in odjava', () async {
    await service.login(email: 'ela@student.um.si', password: 'Geslo123');
    expect(auth.currentUser, isNotNull);

    await service.logout();
    expect(auth.currentUser, isNull);
  });
}
