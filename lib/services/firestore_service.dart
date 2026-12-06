import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../core/constants/app_constants.dart';
import '../models/app_user.dart';
import '../models/chat_message.dart';
import '../models/chat_thread.dart';
import '../models/discover_filters.dart';

/// Whether a [user] should be considered "inactive" based on their last
/// login and the configured [AppConfig.inactiveAfterDays] threshold.
bool isUserInactive(AppUser user) {
  // Explicitly deactivated accounts are always inactive.
  if (!user.isActive) {
    return true;
  }
  final last = user.lastLoginAt;
  if (last == null) {
    return true; // never logged in — treat as inactive
  }
  final cutoff = DateTime.now().subtract(
    Duration(days: AppConfig.inactiveAfterDays),
  );
  return last.isBefore(cutoff);
}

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
    return _users
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .where((d) => d.id != myUid)
              .map(AppUser.fromDoc)
              .where((u) => !u.isAdmin)
              .toList(),
        );
  }

  Stream<List<AppUser>> watchFilteredFeed(
    String myUid,
    DiscoverFilters filters,
  ) {
    Query<Map<String, dynamic>> q = _users;
    if (filters.gender != null) {
      q = q.where('sex', isEqualTo: filters.gender);
    }
    if (filters.country != null) {
      q = q.where('country', isEqualTo: filters.country);
    }
    // VIP-only filters applied client-side to avoid composite index requirements
    if (!filters.isActive) {
      q = q.orderBy('createdAt', descending: true);
    }
    return q.snapshots().map((snap) {
      final now = DateTime.now();
      var users = snap.docs
          .where((d) => d.id != myUid)
          .map(AppUser.fromDoc)
          .where((u) => !u.isAdmin)
          .toList();

      // VIP client-side filters
      if (filters.onlineNow) {
        users = users
            .where((u) =>
                u.isAvailableToChat &&
                (u.availableUntil == null ||
                    u.availableUntil!.isAfter(now)))
            .toList();
      }
      if (filters.verifiedOnly) {
        users = users.where((u) => u.isVipActive).toList();
      }
      if (filters.interestTag != null) {
        users = users
            .where((u) => u.interestTags.contains(filters.interestTag))
            .toList();
      }

      // Boosted users float to top
      users.sort((a, b) {
        final aBoosted = a.isBoostedNow ? 0 : 1;
        final bBoosted = b.isBoostedNow ? 0 : 1;
        return aBoosted.compareTo(bBoosted);
      });
      return users;
    });
  }

  /// Toggle the "Available to Chat" status for 1 hour.
  Future<void> toggleAvailableToChat(String uid, bool current) async {
    if (current) {
      await _users.doc(uid).update({
        'isAvailableToChat': false,
        'availableUntil': null,
      });
    } else {
      await _users.doc(uid).update({
        'isAvailableToChat': true,
        'availableUntil': Timestamp.fromDate(
          DateTime.now().add(const Duration(hours: 1)),
        ),
      });
    }
  }

  /// Update interest tags for a user.
  Future<void> updateInterestTags(String uid, List<String> tags) {
    return _users.doc(uid).update({'interestTags': tags});
  }

  /// Stream of who viewed my profile (stored in likedBy as a proxy — real
  /// visitor tracking would need a separate subcollection).
  Stream<List<AppUser>> watchWhoViewedMe(String myUid) {
    return _users
        .doc(myUid)
        .collection(FirestoreCollections.likedBy)
        .orderBy('likedAt', descending: true)
        .limit(20)
        .snapshots()
        .asyncMap((snap) async {
          final uids = snap.docs.map((d) => d.id).toList();
          if (uids.isEmpty) return <AppUser>[];
          final users = await Future.wait(uids.map(getUser));
          return users.whereType<AppUser>().toList();
        });
  }

  Stream<AppUser?> watchUser(String uid) {
    return _users
        .doc(uid)
        .snapshots()
        .map((doc) {
          return doc.exists ? AppUser.fromDoc(doc) : null;
        })
        .handleError((e, st) {
          debugPrint('watchUser ERROR: $e');
        });
  }

  Future<AppUser?> getUser(String uid) async {
    final doc = await _users.doc(uid).get();
    return doc.exists ? AppUser.fromDoc(doc) : null;
  }

  /// Live stream of every user profile — used by the admin dashboard.
  /// Admin accounts are excluded from the list so the dashboard only
  /// manages regular users.
  Stream<List<AppUser>> watchAllUsers() {
    return _users
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map(AppUser.fromDoc).where((u) => !u.isAdmin).toList(),
        );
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
    final myFollowingRef = _users
        .doc(myUid)
        .collection(FirestoreCollections.following)
        .doc(otherUid);
    final theirFollowersRef = _users
        .doc(otherUid)
        .collection(FirestoreCollections.followers)
        .doc(myUid);
    final myFriendRef = _users
        .doc(myUid)
        .collection(FirestoreCollections.friends)
        .doc(otherUid);
    final theirFriendRef = _users
        .doc(otherUid)
        .collection(FirestoreCollections.friends)
        .doc(myUid);

    final existing = await myFollowingRef.get();
    final batch = _db.batch();

    if (existing.exists) {
      // Unfollow
      batch.delete(myFollowingRef);
      batch.delete(theirFollowersRef);
      batch.delete(myFriendRef);
      batch.delete(theirFriendRef);
      batch.update(_users.doc(myUid), {
        'followingCount': FieldValue.increment(-1),
      });
      batch.update(_users.doc(otherUid), {
        'followersCount': FieldValue.increment(-1),
      });
      await batch.commit();
      return;
    }

    // Follow
    batch.set(myFollowingRef, {'followedAt': FieldValue.serverTimestamp()});
    batch.set(theirFollowersRef, {'followedAt': FieldValue.serverTimestamp()});
    batch.update(_users.doc(myUid), {
      'followingCount': FieldValue.increment(1),
    });
    batch.update(_users.doc(otherUid), {
      'followersCount': FieldValue.increment(1),
    });

    // Check mutual follow — if they already follow me, make friends
    final theyFollowMe = await _users
        .doc(otherUid)
        .collection(FirestoreCollections.following)
        .doc(myUid)
        .get();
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
    return _users.doc(myUid).update({
      'lastSeenLikesAt': FieldValue.serverTimestamp(),
    });
  }

  /// Mark followers notifications as seen.
  Future<void> markFollowersSeen(String myUid) {
    return _users.doc(myUid).update({
      'lastSeenFollowersAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<AppUser>> watchLikedBy(String myUid, {DateTime? seenBefore}) {
    var q = _users
        .doc(myUid)
        .collection(FirestoreCollections.likedBy)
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
    var q = _users
        .doc(myUid)
        .collection(FirestoreCollections.followers)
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
    return _chats.where('participants', arrayContains: myUid).snapshots().map((
      snap,
    ) {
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
    String replyToId = '',
    String replyToText = '',
    String replyToSender = '',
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
      if (replyToId.isNotEmpty) 'replyToId': replyToId,
      if (replyToId.isNotEmpty) 'replyToText': replyToText,
      if (replyToId.isNotEmpty) 'replyToSender': replyToSender,
    });
  }

  Future<void> editMessage(
    String chatId,
    String messageId,
    String newText,
  ) async {
    final trimmed = newText.trim();
    final msgRef = _chats
        .doc(chatId)
        .collection(FirestoreCollections.messages)
        .doc(messageId);
    await msgRef.update({'text': trimmed, 'edited': true});

    // If the edited message is the latest message, update the thread preview too.
    final chatDoc = await _chats.doc(chatId).get();
    if (!chatDoc.exists) return;
    final chatData = chatDoc.data()!;
    final lastMsgSnap = await _chats
        .doc(chatId)
        .collection(FirestoreCollections.messages)
        .orderBy('sentAt', descending: true)
        .limit(1)
        .get();
    if (lastMsgSnap.docs.isEmpty) return;
    final lastMsg = lastMsgSnap.docs.first;
    if (lastMsg.id == messageId) {
      final hasMedia = (lastMsg.data()['mediaUrl'] ?? '').toString().isNotEmpty;
      final preview = hasMedia
          ? '📎 ${lastMsg.data()['mediaType'] ?? ''}'
          : trimmed;
      await _chats.doc(chatId).update({
        'lastMessage': preview,
        'lastSenderId':
            chatData['lastSenderId'] ?? lastMsg.data()['senderId'] ?? '',
      });
    }
  }

  /// Sender: deletes for everyone (hard delete).
  /// Receiver: hides only for themselves by adding uid to deletedFor array.
  Future<void> deleteMessage(
    String chatId,
    String messageId, {
    required bool forEveryone,
    required String myUid,
  }) async {
    final ref = _chats
        .doc(chatId)
        .collection(FirestoreCollections.messages)
        .doc(messageId);
    if (forEveryone) {
      await ref.delete();
    } else {
      await ref.update({
        'deletedFor': FieldValue.arrayUnion([myUid]),
      });
    }
  }

  /// Marks all unread messages sent by [otherUid] as read, and resets unread count.
  Future<void> markChatAsRead(String myUid, String otherUid) async {
    final chatId = chatIdFor(myUid, otherUid);
    final chatRef = _chats.doc(chatId);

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
    // Reset unread count at the same time
    batch.update(chatRef, {'unreadCount': 0});
    await batch.commit();
  }
}
