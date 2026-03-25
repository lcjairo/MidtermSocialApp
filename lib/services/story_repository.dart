import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../app_state.dart';
import 'storage_service.dart';

class StoryRepository {
  StoryRepository._();
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;

  /// Keeps [target] synced with active stories from last 24 hours.
  static void subscribe(ValueNotifier<List<StoryItem>> target) {
    _sub?.cancel();
    _sub = _db
        .collection('stories')
        .orderBy('createdAt', descending: true)
        .limit(40)
        .snapshots()
        .listen(
      (snap) {
        storiesLoadError.value = null;
        final uid = FirebaseAuth.instance.currentUser?.uid;
        final cutoff = DateTime.now().subtract(const Duration(hours: 24));
        final list = snap.docs
            .map((d) => StoryItem.fromFirestore(d, currentUserUid: uid))
            .where((s) => s.createdAt.isAfter(cutoff))
            .toList();
        target.value = list;
      },
      onError: (Object e, StackTrace st) {
        // Expose stream errors so UI can explain missing stories.
        storiesLoadError.value = e.toString();
        debugPrint('StoryRepository: $e\n$st');
      },
    );
  }

  static Future<void> dispose() async {
    await _sub?.cancel();
    _sub = null;
  }

  static Future<void> createStory({
    required String userId,
    required String userName,
    String? userPhotoUrl,
    required Uint8List imageBytes,
  }) async {
    // Same pattern as posts: upload to Storage, save URL in Firestore.
    final doc = _db.collection('stories').doc();
    final id = doc.id;
    final url = await StorageService.uploadStoryImage(storyId: id, bytes: imageBytes);
    await doc.set({
      'userId': userId,
      'userName': userName,
      'userPhotoUrl': userPhotoUrl,
      'imageUrl': url,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
