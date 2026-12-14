import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reworn/main.dart';

void main() {
  testWidgets('ReWorn aplikacija prikaže začetni zaslon',
      (WidgetTester tester) async {
    await tester.pumpWidget(const ReWornApp());

    expect(find.text('ReWorn'), findsOneWidget);
    expect(find.text('Oblačila zate'), findsOneWidget);

    expect(find.text('Domov'), findsOneWidget);
    expect(find.text('Razišči'), findsOneWidget);
    expect(find.text('Sporočila'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
  });

  testWidgets('Navigacija omogoča odpiranje profila',
      (WidgetTester tester) async {
    await tester.pumpWidget(const ReWornApp());

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();

    expect(find.text('Maja Novak'), findsWidgets);
  });
}
