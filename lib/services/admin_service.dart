import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants/app_constants.dart';

/// Performs admin deletion entirely with the Firestore client SDK.
///
/// NOTE: A Flutter client can never delete another user's Firebase *Auth*
/// record (that requires the Admin SDK / a Cloud Function, which requires the
/// paid Blaze plan). Instead, this:
///
///   1. Removes every reference to the target from other users' social
///      subcollections (likes, likedBy, followers, following, friends) and
///      fixes their follower/following counts.
///   2. Deletes the target's 1-on-1 chat threads and all messages.
///   3. Deletes the target's profile document and its subcollections.
///   4. Writes a marker into `deletedUsers/{uid}`. On any future sign-in
///      attempt the app checks that marker, signs the account out, and shows
///      "This account has been deleted" — so from the app's point of view the
///      account is permanently deleted and unusable, at no cost.
class AdminService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection(FirestoreCollections.users);

  CollectionReference<Map<String, dynamic>> get _deletedUsers =>
      _db.collection(FirestoreCollections.deletedUsers);

  CollectionReference<Map<String, dynamic>> get _chats =>
      _db.collection(FirestoreCollections.chats);

  /// The subcollections that live under a user profile document.
  static const _profileSubcollections = [
    FirestoreCollections.likes,
    FirestoreCollections.likedBy,
    FirestoreCollections.followers,
    FirestoreCollections.following,
    FirestoreCollections.friends,
  ];

  /// Permanently deletes a user's Firestore data and marks their auth
  /// account as deleted so they can never sign in again.
  Future<void> deleteUserPermanently({
    required String adminUid,
    required String targetUid,
  }) async {
    // 1. Remove references to the target from all other users' social graphs.
    await _cleanUpSocialReferences(targetUid);

    // 2. Delete their 1-on-1 chats and messages.
    await _deleteUserChats(targetUid);

    // 3. Delete the target's subcollections, then the profile doc itself.
    await _deleteProfileSubcollections(targetUid);
    await _users.doc(targetUid).delete();

    // 4. Write a deleted marker used to block future sign-ins.
    await _deletedUsers.doc(targetUid).set({
      'deletedAt': FieldValue.serverTimestamp(),
      'deletedBy': adminUid,
    });
  }

  /// Scans every user and removes [targetUid] from their social
  /// subcollections, decrementing follower/following counts when needed.
  Future<void> _cleanUpSocialReferences(String targetUid) async {
    final usersSnap = await _users.get();

    for (final userDoc in usersSnap.docs) {
      final userRef = _users.doc(userDoc.id);
      final batch = _db.batch();
      var changed = false;

      for (final sub in _profileSubcollections) {
        final ref = userRef.collection(sub).doc(targetUid);
        final d = await ref.get();
        if (d.exists) {
          batch.delete(ref);
          changed = true;

          // Keep social counts accurate for the survivor's doc.
          if (sub == FirestoreCollections.following) {
            batch.update(userRef, {'followingCount': FieldValue.increment(-1)});
          } else if (sub == FirestoreCollections.followers) {
            batch.update(userRef, {'followersCount': FieldValue.increment(-1)});
          }
        }
      }

      if (changed) {
        await batch.commit();
      }
    }
  }

  /// Deletes every chat where [uid] was a participant, including messages.
  Future<void> _deleteUserChats(String uid) async {
    final chatsSnap = await _chats
        .where('participants', arrayContains: uid)
        .get();

    for (final chatDoc in chatsSnap.docs) {
      final chatRef = _chats.doc(chatDoc.id);
      final messagesSnap = await chatRef
          .collection(FirestoreCollections.messages)
          .get();
      final batch = _db.batch();
      for (final msg in messagesSnap.docs) {
        batch.delete(msg.reference);
      }
      batch.delete(chatRef);
      await batch.commit();
    }
  }

  /// Deletes all documents in each of the target's profile subcollections.
  Future<void> _deleteProfileSubcollections(String uid) async {
    for (final sub in _profileSubcollections) {
      final snap = await _users.doc(uid).collection(sub).get();
      if (snap.docs.isEmpty) continue;
      final batch = _db.batch();
      for (final d in snap.docs) {
        batch.delete(d.reference);
      }
      await batch.commit();
    }
  }
}
