import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reworn/ai_service.dart';

void main() {
  final photo = Uint8List.fromList([1, 2, 3]);
  final label = Uint8List.fromList([4, 5, 6]);

  AiService service(MockClientHandler handler, {String? url}) => AiService(
    auth: MockFirebaseAuth(mockUser: MockUser(uid: 'u1'), signedIn: true),
    client: MockClient(handler),
    url: url ?? 'https://ai.test',
  );

  http.Response reply(Map<String, dynamic> data, [int status = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(data)), status);

  Matcher failsWith(String text) => throwsA(
    isA<AiException>().having((e) => e.message, 'message', contains(text)),
  );

  test('pošlje fotografiji z žetonom in prebere predlog', () async {
    late http.Request sent;
    final suggestion = await service((request) async {
      sent = request;
      return reply({
        'title': 'Moder pleten pulover',
        'category': 'pulover',
        'condition': 'Zelo dobro',
        'description': 'Topel pulover z dolgimi rokavi.',
        'sizeText': 'EUR 38',
      });
    }).describe(photo: photo, label: label);

    final body = jsonDecode(sent.body) as Map<String, dynamic>;
    expect(sent.headers['Authorization'], startsWith('Bearer '));
    expect(body['photo'], base64Encode(photo));
    expect(body['label'], base64Encode(label));
    expect(body['categories'], contains('Kavbojke'));

    expect(suggestion.title, 'Moder pleten pulover');
    expect(suggestion.category, 'Pulover');
    expect(suggestion.condition, 'Zelo dobro');
    expect(suggestion.size, 'M');
    expect(suggestion.sizeText, 'EUR 38');
  });

  test('neznano kategorijo in stanje zavrže', () async {
    final suggestion = await service(
      (_) async => reply({
        'title': 'Nekaj',
        'category': 'Skafander',
        'condition': 'Uničeno',
        'sizeText': 'M',
      }),
    ).describe(photo: photo);

    expect(suggestion.category, isNull);
    expect(suggestion.condition, isNull);
    expect(suggestion.size, isNull);
  });

  test('napake pove v razumljivi obliki', () async {
    await expectLater(
      service((_) async => reply({}, 503)).describe(photo: photo),
      failsWith('kvota'),
    );
    await expectLater(
      service((_) async => reply({}, 401)).describe(photo: photo),
      failsWith('prijavi'),
    );
    await expectLater(
      service((_) async => reply({'title': null})).describe(photo: photo),
      failsWith('ne prepoznam oblačila'),
    );
    await expectLater(
      service((_) => throw http.ClientException('x')).describe(photo: photo),
      failsWith('ni dosegljiv'),
    );
    await expectLater(
      service((_) async => reply({}), url: aiWorkerUrl).describe(photo: photo),
      failsWith(aiWorkerUrl.contains('TVOJ-RACUN') ? 'nastavljen' : ''),
    );
  });
}
