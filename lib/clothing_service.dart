
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'models.dart';

class ClothingService {
  final FirebaseFirestore _db;

  ClothingService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _clothingCollection =>
      _db.collection('clothingItems');

  Future<void> addClothing(ClothingItem item) async {
    final document = _clothingCollection.doc(item.id);
    final data = item.toMap();

    debugPrint('========== SHRANJEVANJE OBLAČILA ==========');
    debugPrint('Kolekcija: clothingItems');
    debugPrint('ID dokumenta: ${item.id}');
    debugPrint('Podatki: ${data.keys.toList()}');

    try {
      await document.set(data);

      final savedDocument = await document.get(
        const GetOptions(source: Source.server),
      );

      if (!savedDocument.exists) {
        throw Exception('Dokument po shranjevanju ni bil najden v Firestore.');
      }

      debugPrint('USPEH: Oblačilo je shranjeno v Firestore!');
      debugPrint('==========================================');
    } catch (e, stackTrace) {
      debugPrint('NAPAKA PRI SHRANJEVANJU OBLAČILA: $e');
      debugPrint('$stackTrace');
      rethrow;
    }
  }

  Stream<List<ClothingItem>> getClothingItems() {
    return _clothingCollection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return ClothingItem.fromMap(doc.id, doc.data());
      }).toList();
    });
  }

  Future<void> deleteClothing(String id) async {
    await _clothingCollection.doc(id).delete();
  }
}
