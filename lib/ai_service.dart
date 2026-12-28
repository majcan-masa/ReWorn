import 'dart:convert';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import 'categories.dart';
import 'label_size.dart';

/// Naslov Cloudflare Workerja (koda je v `worker/reworn-ai.js`).
/// Če Worker prestaviš na drug račun, tukaj zamenjaj naslov.
const String aiWorkerUrl = 'https://reworn-ai.ela-plecko.workers.dev';

const List<String> clothingConditions = [
  'Kot novo',
  'Zelo dobro',
  'Dobro',
  'Zadovoljivo',
];

/// Napaka s sporočilom, ki ga lahko pokažemo uporabniku.
class AiException implements Exception {
  final String message;

  const AiException(this.message);

  @override
  String toString() => message;
}

/// Predlog AI. Polje je `null`, kadar ga AI ni prepoznal.
class ClothingSuggestion {
  final String? title;
  final String? category;
  final String? condition;
  final String? description;

  /// Velikost iz obrazca in besedilo, ki v resnici piše na etiketi.
  final String? size;
  final String? sizeText;

  const ClothingSuggestion({
    this.title,
    this.category,
    this.condition,
    this.description,
    this.size,
    this.sizeText,
  });

  /// Sprejme samo kategorije in stanja, ki jih aplikacija pozna.
  factory ClothingSuggestion.fromJson(Map<String, dynamic> json) {
    final categories = categoryGroups.expand((group) => group.categories);
    final category = _match(json['category'], categories);
    final sizeText = json['sizeText'] as String?;

    return ClothingSuggestion(
      title: json['title'] as String?,
      category: category,
      condition: _match(json['condition'], clothingConditions),
      description: json['description'] as String?,
      size: category == null ? null : sizeFromLabel(sizeText, category),
      sizeText: sizeText,
    );
  }

  static String? _match(Object? value, Iterable<String> allowed) {
    final wanted = '$value'.trim().toLowerCase();
    for (final option in allowed) {
      if (option.toLowerCase() == wanted) return option;
    }
    return null;
  }
}

/// AI pomočnik, ki iz fotografij predlaga podatke o oblačilu.
class AiService {
  final FirebaseAuth _auth;
  final http.Client _client;
  final String url;

  AiService({
    FirebaseAuth? auth,
    http.Client? client,
    this.url = aiWorkerUrl,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _client = client ?? http.Client();

  Future<ClothingSuggestion> describe({
    required Uint8List photo,
    Uint8List? label,
  }) async {
    if (url.contains('TVOJ-RACUN')) {
      throw const AiException(
        'AI pomočnik še ni nastavljen. Naslov vpiši v lib/ai_service.dart.',
      );
    }

    final http.Response response;
    try {
      final token = await _auth.currentUser?.getIdToken();
      response = await _client
          .post(
            Uri.parse(url),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'photo': base64Encode(photo),
              if (label != null) 'label': base64Encode(label),
              'categories': [
                for (final group in categoryGroups) ...group.categories,
              ],
              'conditions': clothingConditions,
            }),
          )
          .timeout(const Duration(seconds: 45));
    } catch (_) {
      throw const AiException(
        'AI pomočnik ni dosegljiv. Preveri povezavo in poskusi znova.',
      );
    }

    switch (response.statusCode) {
      case 200:
        break;
      case 401:
        throw const AiException('Za AI pomočnika se znova prijavi.');
      case 503:
        throw const AiException(
          'AI trenutno ni na voljo ali pa je dnevna brezplačna kvota '
          'porabljena. Obrazec lahko izpolniš ročno.',
        );
      default:
        throw const AiException('AI pomočniku ni uspelo. Poskusi znova.');
    }

    final ClothingSuggestion suggestion;
    try {
      suggestion = ClothingSuggestion.fromJson(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    } catch (_) {
      throw const AiException('AI pomočniku ni uspelo. Poskusi znova.');
    }

    if (suggestion.title == null && suggestion.category == null) {
      throw const AiException(
        'Na fotografiji ne prepoznam oblačila. Poskusi z drugo fotografijo.',
      );
    }
    return suggestion;
  }
}
