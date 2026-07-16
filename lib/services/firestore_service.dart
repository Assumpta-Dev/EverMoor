import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../core/constants/app_constants.dart';
import '../models/app_user.dart';
import '../models/chat_message.dart';
import '../models/chat_thread.dart';
import '../models/discover_filters.dart';

/// Every read/write to Firestore lives here so screens never talk to
/// `FirebaseFirestore.instance` directly. Data model (see README section
/// in the chat reply for the full explanation):
///
/// users/{uid}                     -> profile fields (AppUser)
/// users/{uid}/likes/{otherUid}    -> exists if {uid} liked {otherUid}
/// users/{uid}/followers/{otherUid}-> exists if {otherUid} follows {uid}
/// users/{uid}/following/{otherUid}-> exists if {uid} follows {otherUid}
/// users/{uid}/friends/{otherUid}  -> exists once both users follow each other
/// chats/{chatId}                  -> participants[], lastMessage, lastMessageAt
/// chats/{chatId}/messages/{id}    -> senderId, text, sentAt, read
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection(FirestoreCollections.users);

  CollectionReference<Map<String, dynamic>> get _chats =>
      _db.collection(FirestoreCollections.chats);

  // ---------------------------------------------------------------------
  // PROFILES (home feed / discover, view profile, edit profile)
  // ---------------------------------------------------------------------

  /// Live feed of every profile except the current user's — this is what
  /// replaces the home-page carousel: a scrollable feed of member cards.
  Stream<List<AppUser>> watchDiscoverFeed(String myUid) {
    return _users.orderBy('createdAt', descending: true).snapshots().map(
          (snap) => snap.docs
              .where((d) => d.id != myUid)
              .map(AppUser.fromDoc)
              .toList(),
        );
  }

  Stream<List<AppUser>> watchFilteredFeed(String myUid, DiscoverFilters filters) {
    Query<Map<String, dynamic>> q = _users;
    if (filters.gender != null) q = q.where('sex', isEqualTo: filters.gender);
    if (filters.country != null) q = q.where('country', isEqualTo: filters.country);
    // Only add orderBy when no equality filters to avoid needing composite index
    if (!filters.isActive) q = q.orderBy('createdAt', descending: true);
    return q.snapshots().map(
      (snap) => snap.docs
          .where((d) => d.id != myUid)
          .map(AppUser.fromDoc)
          .toList(),
    );
  }

  Stream<AppUser?> watchUser(String uid) {
    return _users.doc(uid).snapshots().map((doc) {
      return doc.exists ? AppUser.fromDoc(doc) : null;
    }).handleError((e, st) {
      debugPrint('watchUser ERROR: $e');
    });
  }

  Future<AppUser?> getUser(String uid) async {
    final doc = await _users.doc(uid).get();
    return doc.exists ? AppUser.fromDoc(doc) : null;
  }

  Future<void> updateProfile(String uid, Map<String, dynamic> fields) {
    return _users.doc(uid).update(fields);
  }

  // ---------------------------------------------------------------------
  // LIKES ("like their profile")
  // ---------------------------------------------------------------------

  Stream<bool> watchHasLiked(String myUid, String otherUid) {
    return _users
        .doc(myUid)
        .collection(FirestoreCollections.likes)
        .doc(otherUid)
        .snapshots()
        .map((d) => d.exists);
  }

  Future<void> toggleLike(String myUid, String otherUid) async {
    final likeRef = _users
        .doc(myUid)
        .collection(FirestoreCollections.likes)
        .doc(otherUid);
    final likedByRef = _users
        .doc(otherUid)
        .collection(FirestoreCollections.likedBy)
        .doc(myUid);
    final theirDocRef = _users.doc(otherUid);

    final existing = await likeRef.get();
    final batch = _db.batch();

    if (existing.exists) {
      batch.delete(likeRef);
      batch.delete(likedByRef);
      batch.update(theirDocRef, {'likesCount': FieldValue.increment(-1)});
    } else {
      batch.set(likeRef, {'likedAt': FieldValue.serverTimestamp()});
      batch.set(likedByRef, {'likedAt': FieldValue.serverTimestamp()});
      batch.update(theirDocRef, {'likesCount': FieldValue.increment(1)});
    }
    await batch.commit();
  }

  // ---------------------------------------------------------------------
  // FOLLOW / FRIENDS ("add / follow them")
  // ---------------------------------------------------------------------

  Stream<bool> watchIsFollowing(String myUid, String otherUid) {
    return _users
        .doc(myUid)
        .collection(FirestoreCollections.following)
        .doc(otherUid)
        .snapshots()
        .map((d) => d.exists);
  }

  /// Following someone writes both sides of the edge (my `following` +
  /// their `followers`). If they already follow me back, we also write a
  /// `friends` entry on both users, since EverMoor's "Add Friend" really
  /// means "become mutual followers".
  Future<void> toggleFollow(String myUid, String otherUid) async {
    final myFollowingRef = _users.doc(myUid).collection(FirestoreCollections.following).doc(otherUid);
    final theirFollowersRef = _users.doc(otherUid).collection(FirestoreCollections.followers).doc(myUid);
    final myFriendRef = _users.doc(myUid).collection(FirestoreCollections.friends).doc(otherUid);
    final theirFriendRef = _users.doc(otherUid).collection(FirestoreCollections.friends).doc(myUid);

    final existing = await myFollowingRef.get();
    final batch = _db.batch();

    if (existing.exists) {
      // Unfollow
      batch.delete(myFollowingRef);
      batch.delete(theirFollowersRef);
      batch.delete(myFriendRef);
      batch.delete(theirFriendRef);
      batch.update(_users.doc(myUid), {'followingCount': FieldValue.increment(-1)});
      batch.update(_users.doc(otherUid), {'followersCount': FieldValue.increment(-1)});
      await batch.commit();
      return;
    }

    // Follow
    batch.set(myFollowingRef, {'followedAt': FieldValue.serverTimestamp()});
    batch.set(theirFollowersRef, {'followedAt': FieldValue.serverTimestamp()});
    batch.update(_users.doc(myUid), {'followingCount': FieldValue.increment(1)});
    batch.update(_users.doc(otherUid), {'followersCount': FieldValue.increment(1)});

    // Check mutual follow — if they already follow me, make friends
    final theyFollowMe = await _users.doc(otherUid).collection(FirestoreCollections.following).doc(myUid).get();
    if (theyFollowMe.exists) {
      batch.set(myFriendRef, {'since': FieldValue.serverTimestamp()});
      batch.set(theirFriendRef, {'since': FieldValue.serverTimestamp()});
    }

    await batch.commit();
  }

  /// Friends = people I follow (my `following` subcollection).
  Stream<List<AppUser>> watchFriends(String myUid) {
    return _users
        .doc(myUid)
        .collection(FirestoreCollections.following)
        .snapshots()
        .asyncMap((snap) async {
      final uids = snap.docs.map((d) => d.id).toList();
      if (uids.isEmpty) return <AppUser>[];
      final futures = uids.map((id) => getUser(id));
      final users = await Future.wait(futures);
      return users.whereType<AppUser>().toList();
    });
  }

  /// Mark likes notifications as seen (stores current server timestamp).
  Future<void> markLikesSeen(String myUid) {
    return _users.doc(myUid).update({'lastSeenLikesAt': FieldValue.serverTimestamp()});
  }

  /// Mark followers notifications as seen.
  Future<void> markFollowersSeen(String myUid) {
    return _users.doc(myUid).update({'lastSeenFollowersAt': FieldValue.serverTimestamp()});
  }

  Stream<List<AppUser>> watchLikedBy(String myUid, {DateTime? seenBefore}) {
    var q = _users.doc(myUid).collection(FirestoreCollections.likedBy)
        .orderBy('likedAt', descending: true);
    if (seenBefore != null) {
      q = q.where('likedAt', isGreaterThan: Timestamp.fromDate(seenBefore));
    }
    return q.snapshots().asyncMap((snap) async {
      final uids = snap.docs.map((d) => d.id).toList();
      if (uids.isEmpty) return <AppUser>[];
      final users = await Future.wait(uids.map(getUser));
      return users.whereType<AppUser>().toList();
    });
  }

  Stream<List<AppUser>> watchFollowers(String myUid, {DateTime? seenBefore}) {
    var q = _users.doc(myUid).collection(FirestoreCollections.followers)
        .orderBy('followedAt', descending: true);
    if (seenBefore != null) {
      q = q.where('followedAt', isGreaterThan: Timestamp.fromDate(seenBefore));
    }
    return q.snapshots().asyncMap((snap) async {
      final uids = snap.docs.map((d) => d.id).toList();
      if (uids.isEmpty) return <AppUser>[];
      final users = await Future.wait(uids.map(getUser));
      return users.whereType<AppUser>().toList();
    });
  }

  /// Total unread count across all my chats.
  Stream<int> watchUnreadChatsCount(String myUid) {
    return _chats
        .where('participants', arrayContains: myUid)
        .snapshots()
        .map((snap) {
      int total = 0;
      for (final doc in snap.docs) {
        final data = doc.data();
        if (data['lastSenderId'] != myUid) {
          total += (data['unreadCount'] as int? ?? 0);
        }
      }
      return total;
    });
  }

  // ---------------------------------------------------------------------
  // CHAT / MESSAGES
  // ---------------------------------------------------------------------

  /// Deterministic chat id so two users always land on the same thread,
  /// no matter who opens the chat first.
  String chatIdFor(String uidA, String uidB) {
    final ids = [uidA, uidB]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  Stream<List<ChatThread>> watchMyChats(String myUid) {
    return _chats
        .where('participants', arrayContains: myUid)
        .orderBy('lastMessageAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(ChatThread.fromDoc).toList());
  }

  Stream<List<ChatMessage>> watchMessages(String chatId) {
    return _chats
        .doc(chatId)
        .collection(FirestoreCollections.messages)
        .orderBy('sentAt', descending: false)
        .snapshots()
        .map((snap) => snap.docs.map(ChatMessage.fromDoc).toList());
  }

  Future<void> sendMessage({
    required String myUid,
    required String otherUid,
    required String text,
    String mediaUrl = '',
    String mediaType = '',
  }) async {
    final hasMedia = mediaUrl.isNotEmpty;
    if (text.trim().isEmpty && !hasMedia) return;
    final chatId = chatIdFor(myUid, otherUid);
    final chatRef = _chats.doc(chatId);
    final preview = text.trim().isNotEmpty ? text.trim() : '📎 $mediaType';

    await chatRef.set({
      'participants': [myUid, otherUid],
      'lastMessage': preview,
      'lastSenderId': myUid,
      'lastMessageAt': FieldValue.serverTimestamp(),
      'unreadCount': FieldValue.increment(1),
    }, SetOptions(merge: true));

    await chatRef.collection(FirestoreCollections.messages).add({
      'senderId': myUid,
      'text': text.trim(),
      'sentAt': FieldValue.serverTimestamp(),
      'read': false,
      if (hasMedia) 'mediaUrl': mediaUrl,
      if (hasMedia) 'mediaType': mediaType,
    });
  }

  Future<void> editMessage(String chatId, String messageId, String newText) {
    return _chats
        .doc(chatId)
        .collection(FirestoreCollections.messages)
        .doc(messageId)
        .update({'text': newText.trim(), 'edited': true});
  }

  /// Sender: deletes for everyone (hard delete).
  /// Receiver: hides only for themselves by adding uid to deletedFor array.
  Future<void> deleteMessage(String chatId, String messageId, {required bool forEveryone, required String myUid}) async {
    final ref = _chats.doc(chatId).collection(FirestoreCollections.messages).doc(messageId);
    if (forEveryone) {
      await ref.delete();
    } else {
      await ref.update({'deletedFor': FieldValue.arrayUnion([myUid])});
    }
  }

  /// Call this when the recipient opens the chat — resets unread count
  /// and marks all unread messages from the other user as read.
  Future<void> markChatAsRead(String myUid, String otherUid) async {
    final chatId = chatIdFor(myUid, otherUid);
    final chatRef = _chats.doc(chatId);
    final doc = await chatRef.get();
    if (!doc.exists) return;
    final data = doc.data()!;
    if (data['lastSenderId'] != myUid) {
      await chatRef.update({'unreadCount': 0});
    }
    // Mark individual messages sent by the other user as read
    final unread = await chatRef
        .collection(FirestoreCollections.messages)
        .where('senderId', isEqualTo: otherUid)
        .where('read', isEqualTo: false)
        .get();
    if (unread.docs.isEmpty) return;
    final batch = _db.batch();
    for (final d in unread.docs) {
      batch.update(d.reference, {'read': true});
    }
    await batch.commit();
  }
}