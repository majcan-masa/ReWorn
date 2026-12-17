import 'package:flutter_test/flutter_test.dart';
import 'package:reworn/location_service.dart';
import 'package:reworn/validators.dart';

void main() {
  group('Uporabniško ime', () {
    test('veljavno ime', () {
      expect(validateUsername('maja_n'), isNull);
      expect(validateUsername('ana.k99'), isNull);
    });

    test('prekratko, s številko na začetku ali s šumnikom ni veljavno', () {
      expect(validateUsername('ab'), isNotNull);
      expect(validateUsername('1maja'), isNotNull);
      expect(validateUsername('žana'), isNotNull);
    });

    test('ime pretvorimo v male črke', () {
      expect(normalizeUsername('  Maja '), 'maja');
    });
  });

  group('Geslo', () {
    test('močno geslo je veljavno', () {
      expect(validatePassword('Geslo123'), isNull);
    });

    test('šibka gesla vrnejo napako', () {
      expect(validatePassword('Kratk1'), contains('8 znakov'));
      expect(validatePassword('geslo1234'), contains('veliko'));
      expect(validatePassword('GESLO1234'), contains('malo'));
      expect(validatePassword('GesloBrez'), contains('številko'));
    });
  });

  group('E-pošta', () {
    test('e-pošta', () {
      expect(validateEmail('ela@student.um.si'), isNull);
      expect(validateEmail('ni-email'), isNotNull);
      expect(validateEmail(''), isNotNull);
    });
  });

  group('Obrazec za registracijo', () {
    String? register({bool consent = true, String city = 'Maribor'}) =>
        validateAuthForm(
          isLogin: false,
          email: 'ela@student.um.si',
          password: 'Geslo123',
          username: 'ela',
          locationConsent: consent,
          city: city,
        );

    test('brez privolitve za lokacijo registracija ni mogoča', () {
      expect(register(consent: false), contains('lokacije'));
    });

    test('kraj je obvezen', () {
      expect(register(city: ' '), contains('kraj'));
    });

    test('pravilno izpolnjen obrazec', () {
      expect(register(), isNull);
    });

    test('pri prijavi preverimo le prazna polja', () {
      expect(
        validateAuthForm(isLogin: true, email: 'a@b.si', password: 'x'),
        isNull,
      );
      expect(
        validateAuthForm(isLogin: true, email: '', password: 'x'),
        isNotNull,
      );
    });
  });

  test('koordinate zaokrožimo na približno 1 km', () {
    expect(roundCoordinate(46.554649), 46.55);
    expect(roundCoordinate(15.645881), 15.65);
  });
}
