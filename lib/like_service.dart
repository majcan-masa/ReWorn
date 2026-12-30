import 'package:cloud_firestore/cloud_firestore.dart';

import 'models.dart';

class LikeService {
  final FirebaseFirestore _db;

  LikeService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _likes =>
      _db.collection('likes');

  CollectionReference<Map<String, dynamic>> get _matches =>
      _db.collection('matches');

  // ID-ji oblačil, ki jih je uporabnik že všečkal.
  Stream<Set<String>> likedItemIds(String uid) {
    return _likes.where('fromUserId', isEqualTo: uid).snapshots().map(
          (snapshot) => snapshot.docs
              .map((doc) => doc.data()['itemId'] as String)
              .toSet(),
        );
  }

  // ID dokumenta je {uid}_{itemId}, zato se isti všeček ne more podvojiti.
  Future<void> saveLike({
    required String uid,
    required ClothingItem item,
  }) async {
    await _likes.doc('${uid}_${item.id}').set({
      'fromUserId': uid,
      'toUserId': item.ownerId,
      'itemId': item.id,
      'itemTitle': item.title,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Kliči po saveLike(). Če je lastnik oblačila že všečkal katero od mojih
  // oblačil, ustvari match. Vrne true samo, če je match nov.
  Future<bool> createMatchIfMutual({
    required String uid,
    required String myName,
    required Set<String> myItemIds,
    required ClothingItem item,
  }) async {
    final likesForMe = await _likes
        .where('fromUserId', isEqualTo: item.ownerId)
        .where('toUserId', isEqualTo: uid)
        .get(const GetOptions(source: Source.server));

    // Všečki za oblačila, ki sem jih medtem izbrisala, ne štejejo.
    final isMutual = likesForMe.docs
        .any((doc) => myItemIds.contains(doc.data()['itemId']));

    if (!isMutual) return false;

    // Urejena ID-ja: par ima vedno isti dokument, ne glede na to, kdo všečka.
    final users = [uid, item.ownerId]..sort();
    final matchRef = _matches.doc(users.join('_'));

    return _db.runTransaction<bool>((transaction) async {
      final existing = await transaction.get(matchRef);
      if (existing.exists) return false;

      transaction.set(matchRef, {
        'users': users,
        'userNames': {
          uid: myName,
          item.ownerId: item.ownerName,
        },
        'createdAt': FieldValue.serverTimestamp(),
      });

      return true;
    });
  }
}