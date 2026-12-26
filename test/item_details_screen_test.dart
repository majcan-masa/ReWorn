import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reworn/item_details_screen.dart';
import 'package:reworn/models.dart';

void main() {
  Future<void> open(WidgetTester tester, Map<String, dynamic> data) async {
    // Višji zaslon, da so vsi podatki vidni brez drsenja.
    tester.view.physicalSize = const Size(1200, 3000);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(home: ItemDetailsScreen(item: ClothingItem.fromMap('a', data))),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('prikaže vse podatke oblačila', (tester) async {
    await open(tester, {
      'title': 'Siv pulover',
      'category': 'Pulover',
      'size': 'L',
      'condition': 'Dobro',
      'location': 'Maribor',
      'description': 'Topel in mehak.',
      'ownerName': 'Ela',
      'createdAt': DateTime(2026, 12, 25),
    });

    for (final text in [
      'Siv pulover',
      'Puloverji · Pulover',
      'L',
      'Dobro',
      'Maribor',
      'Topel in mehak.',
      'Ela',
      '25. 12. 2026',
    ]) {
      expect(find.text(text), findsOneWidget);
    }
  });

  testWidgets('starejši zapis brez opisa in datuma se vseeno odpre', (
    tester,
  ) async {
    await open(tester, {'title': 'Stare hlače', 'category': 'Hlače'});

    expect(find.text('Hlače'), findsOneWidget);
    expect(find.text('Oblačilo nima opisa.'), findsOneWidget);
    expect(find.text('Objavljeno'), findsNothing);
  });
}
