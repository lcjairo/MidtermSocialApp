import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../app_state.dart';
import 'storage_service.dart';

class PostRepository {
  PostRepository._();
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  /// Keeps [target] in sync with latest posts (newest first).
  static void subscribe(ValueNotifier<List<PostItem>> target) {
    _sub?.cancel();
    _sub = _db
        .collection('posts')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .listen(
      (snap) {
        feedPostsError.value = null;
        final uid = FirebaseAuth.instance.currentUser?.uid;
        target.value = snap.docs
            .map((d) => PostItem.fromFirestore(d, currentUserUid: uid))
            .toList();
      },
      onError: (Object e, StackTrace st) {
        // Surface backend/query issues to UI so blank feeds are diagnosable.
        feedPostsError.value = e.toString();
        debugPrint('PostRepository: $e\n$st');
      },
    );
  }

  static Future<void> dispose() async {
    await _sub?.cancel();
    _sub = null;
  }

  static Future<void> createPost({
    required String authorId,
    required String authorName,
    String? authorPhotoUrl,
    required String caption,
    required Uint8List imageBytes,
  }) async {
    // Upload media first, then persist Firestore document with download URL.
    final doc = _db.collection('posts').doc();
    final id = doc.id;
    final url = await StorageService.uploadPostImage(postId: id, bytes: imageBytes);
    await doc.set({
      'authorId': authorId,
      'authorName': authorName,
      'authorPhotoUrl': authorPhotoUrl,
      'caption': caption,
      'imageUrl': url,
      'likes': 0,
      'likedBy': <String>[],
      'comments': <Map<String, dynamic>>[],
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
