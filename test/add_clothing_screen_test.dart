import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:reworn/add_clothing_screen.dart';
import 'package:reworn/ai_service.dart';
import 'package:reworn/models.dart';
import 'package:reworn/photo_picker.dart';

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

class _FakePicker implements PhotoPicker {
  @override
  Future<Uint8List?> pick(ImageSource source) async => _png;
}

class _FakeAi implements AiService {
  final ClothingSuggestion? suggestion;
  bool gotLabel = false;

  @override
  final String url = 'https://ai.test';

  _FakeAi(this.suggestion);

  @override
  Future<ClothingSuggestion> describe({
    required Uint8List photo,
    Uint8List? label,
  }) async {
    gotLabel = label != null;
    return suggestion ?? (throw const AiException('AI trenutno ni na voljo.'));
  }
}

void main() {
  const sweater = ClothingSuggestion(
    title: 'Moder pulover',
    category: 'Pulover',
    condition: 'Kot novo',
    description: 'Topel pulover.',
    size: 'L',
    sizeText: 'EUR 40',
  );

  late ClothingItem? published;

  Future<void> open(WidgetTester tester, _FakeAi ai) async {
    published = null;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AddClothingScreen(
            ownerId: 'u1',
            ownerName: 'Ela',
            location: 'Maribor',
            onPublish: (item) async => published = item,
            aiService: ai,
            photoPicker: _FakePicker(),
          ),
        ),
      ),
    );
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> addPhoto(WidgetTester tester, String field) async {
    await tapVisible(tester, find.byKey(Key(field)));
    await tapVisible(tester, find.text('Izberi iz galerije'));
  }

  testWidgets('AI izpolni obrazec, objavi se samo fotografija oblačila', (
    tester,
  ) async {
    final ai = _FakeAi(sweater);
    await open(tester, ai);
    await addPhoto(tester, 'photoField');
    await addPhoto(tester, 'labelField');
    await tapVisible(tester, find.byKey(const Key('aiButton')));

    expect(ai.gotLabel, isTrue);
    expect(find.textContaining('»EUR 40«'), findsOneWidget);

    await tapVisible(tester, find.text('Objavi oblačilo'));

    expect(published!.title, 'Moder pulover');
    expect(published!.category, 'Pulover');
    expect(published!.size, 'L');
    expect(published!.condition, 'Kot novo');
    expect(published!.description, 'Topel pulover.');
    expect(published!.imageBase64, base64Encode(_png));
  });

  testWidgets('AI ne prepiše imena, ki ga je vnesla uporabnica', (
    tester,
  ) async {
    await open(tester, _FakeAi(sweater));
    await addPhoto(tester, 'photoField');
    await tester.enterText(find.byType(TextField).first, 'Babičin pulover');
    await tapVisible(tester, find.byKey(const Key('aiButton')));

    expect(find.text('Babičin pulover'), findsOneWidget);
    expect(find.text('Topel pulover.'), findsOneWidget);
  });

  testWidgets('če AI odpove, obrazec ostane uporaben', (tester) async {
    await open(tester, _FakeAi(null));
    await addPhoto(tester, 'photoField');
    await tapVisible(tester, find.byKey(const Key('aiButton')));

    expect(find.text('AI trenutno ni na voljo.'), findsOneWidget);
    final button = tester.widget<OutlinedButton>(
      find.byKey(const Key('aiButton')),
    );
    expect(button.onPressed, isNotNull);
  });
}
