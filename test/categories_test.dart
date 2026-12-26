import 'package:flutter_test/flutter_test.dart';
import 'package:reworn/categories.dart';

void main() {
  test('vrsta oblačila spada v pravo skupino', () {
    expect(groupOf('Kavbojke').name, 'Hlače');
    expect(groupOf('Pulover').name, 'Puloverji');
    expect(groupOf('superge').name, 'Obutev');
  });

  test('stari zapisi iz Firestore ostanejo v svoji skupini', () {
    for (final old in ['Majice', 'Hlače', 'Jakne', 'Obleke', 'Dodatki']) {
      expect(groupOf(old).name, old);
    }
  });

  test('neznana ali prazna kategorija spada v Drugo', () {
    expect(groupOf('').name, 'Drugo');
    expect(groupOf('Skafander').name, 'Drugo');
  });

  test('vsaka vrsta oblačila je v seznamu samo enkrat', () {
    final all = [for (final g in categoryGroups) ...g.categories];
    expect(all.toSet().length, all.length);
  });

  test('obutev ima številčne velikosti', () {
    expect(groupOf('Škornji').sizes, contains('38'));
    expect(groupOf('Kavbojke').sizes, contains('M'));
  });
}
