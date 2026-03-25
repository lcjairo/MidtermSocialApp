import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// ─── Auth (Firebase) ─────────────────────────────────────────────────────────

class UserAccount {
  final String uid;
  final String email;
  String displayName;
  String username;
  String? photoUrl;
  Uint8List? profileImageBytes;

  UserAccount({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.username,
    this.photoUrl,
    this.profileImageBytes,
  });

  factory UserAccount.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    return UserAccount(
      uid: doc.id,
      email: d['email'] as String? ?? '',
      displayName: d['displayName'] as String? ?? '',
      username: d['username'] as String? ?? '@user',
      photoUrl: d['photoUrl'] as String?,
    );
  }
}

final ValueNotifier<UserAccount?> currentUser = ValueNotifier<UserAccount?>(null);

/// ─── Stories ────────────────────────────────────────────────────────────────

class StoryItem {
  final String id;
  final String userId;
  final String userName;
  final String avatarAsset;
  final String? avatarUrl;
  final String? imagePath;
  final Uint8List? imageBytes;
  final String? assetImage;
  final String? imageUrl;
  final bool isMe;
  final DateTime createdAt;

  StoryItem({
    required this.id,
    this.userId = '',
    required this.userName,
    required this.avatarAsset,
    this.avatarUrl,
    this.imagePath,
    this.imageBytes,
    this.assetImage,
    this.imageUrl,
    this.isMe = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory StoryItem.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    String? currentUserUid,
  }) {
    final d = doc.data()!;
    final uid = d['userId'] as String? ?? '';
    final ts = d['createdAt'] as Timestamp?;
    return StoryItem(
      id: doc.id,
      userId: uid,
      userName: d['userName'] as String? ?? 'User',
      avatarAsset: 'assets/images/jungwon_avatar.webp',
      avatarUrl: d['userPhotoUrl'] as String?,
      imageUrl: d['imageUrl'] as String?,
      isMe: currentUserUid != null && uid == currentUserUid,
      createdAt: ts?.toDate() ?? DateTime.now(),
    );
  }
}

final ValueNotifier<List<StoryItem>> stories = ValueNotifier<List<StoryItem>>([]);

/// ─── Posts ──────────────────────────────────────────────────────────────────

class CommentItem {
  final String user;
  final String text;
  final String time;
  CommentItem({required this.user, required this.text, required this.time});
}

class PostItem {
  final String id;
  final String userId;
  final String username;
  final String avatarAsset;
  final String? avatarUrl;
  final String? imageAsset;
  final String? imagePath;
  final Uint8List? imageBytes;
  final String? imageUrl;
  final String caption;
  int likes;
  bool isLiked;
  bool isSaved;
  final String timeAgo;
  final List<CommentItem> comments;

  PostItem({
    required this.id,
    required this.userId,
    required this.username,
    required this.avatarAsset,
    this.avatarUrl,
    this.imageAsset,
    this.imagePath,
    this.imageBytes,
    this.imageUrl,
    required this.caption,
    required this.likes,
    this.isLiked = false,
    this.isSaved = false,
    required this.timeAgo,
    List<CommentItem>? comments,
  }) : comments = comments ?? [];

  factory PostItem.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    String? currentUserUid,
  }) {
    final d = doc.data()!;
    final likedBy = List<String>.from(
      (d['likedBy'] as List<dynamic>?)?.map((e) => e as String) ?? [],
    );
    final ts = d['createdAt'] as Timestamp?;
    return PostItem(
      id: doc.id,
      userId: d['authorId'] as String? ?? '',
      username: d['authorName'] as String? ?? 'User',
      avatarAsset: 'assets/images/jungwon_avatar.webp',
      avatarUrl: d['authorPhotoUrl'] as String?,
      imageUrl: d['imageUrl'] as String?,
      caption: d['caption'] as String? ?? '',
      likes: (d['likes'] as num?)?.toInt() ?? 0,
      isLiked: currentUserUid != null && likedBy.contains(currentUserUid),
      isSaved: false,
      timeAgo: formatPostTime(ts),
      comments: commentsFromFirestore(d['comments']),
    );
  }
}

List<CommentItem> commentsFromFirestore(dynamic raw) {
  if (raw is! List) return [];
  return raw.map((e) {
    if (e is Map<String, dynamic>) {
      return CommentItem(
        user: e['user'] as String? ?? '',
        text: e['text'] as String? ?? '',
        time: e['time'] as String? ?? '',
      );
    }
    return CommentItem(user: '', text: '', time: '');
  }).toList();
}

String formatPostTime(Timestamp? ts) {
  if (ts == null) return 'now';
  final diff = DateTime.now().difference(ts.toDate());
  if (diff.inMinutes < 1) return 'now';
  if (diff.inHours < 1) return '${diff.inMinutes}m';
  if (diff.inHours < 24) return '${diff.inHours}h';
  if (diff.inDays < 7) return '${diff.inDays}d';
  return '${(diff.inDays / 7).floor()}w';
}

final ValueNotifier<List<PostItem>> feedPosts = ValueNotifier<List<PostItem>>([]);

/// Set when the Firestore `posts` subscription fails (rules, index, network).
final ValueNotifier<String?> feedPostsError = ValueNotifier<String?>(null);

/// Set when the Firestore `stories` subscription fails.
final ValueNotifier<String?> storiesLoadError = ValueNotifier<String?>(null);

/// ─── Notifications ──────────────────────────────────────────────────────────

class NotificationItem {
  final String id;
  final String user;
  final String action;
  final String time;
  bool isRead;

  NotificationItem({
    required this.id,
    required this.user,
    required this.action,
    required this.time,
    this.isRead = false,
  });
}

final ValueNotifier<List<NotificationItem>> notifications = ValueNotifier([
  NotificationItem(id: '1', user: 'Yang Jungwon', action: 'liked your post ❤️', time: '2m'),
  NotificationItem(id: '2', user: 'Chiquita', action: 'started following you 🎉', time: '5m'),
  NotificationItem(id: '3', user: 'Heeseung', action: 'commented on your post 💬', time: '12m'),
  NotificationItem(id: '4', user: 'Lisa', action: 'liked your story ⭐', time: '1h'),
  NotificationItem(id: '5', user: 'Jay', action: 'mentioned you in a comment', time: '3h'),
]);

final ValueNotifier<int> unreadNotifications = ValueNotifier<int>(5);

/// ─── Messages ───────────────────────────────────────────────────────────────

class ChatMessage {
  final String text;
  final bool isMe;
  final DateTime time;
  ChatMessage({required this.text, required this.isMe, required this.time});
}

class Conversation {
  final String id;
  final String userName;
  final String avatarAsset;
  final List<ChatMessage> messages;
  bool isOnline;

  Conversation({
    required this.id,
    required this.userName,
    required this.avatarAsset,
    List<ChatMessage>? messages,
    this.isOnline = false,
  }) : messages = messages ?? [];

  String get lastMessage => messages.isEmpty ? 'Say hi! 👋' : messages.last.text;
  String get lastTime {
    if (messages.isEmpty) return '';
    final t = messages.last.time;
    return '${t.hour}:${t.minute.toString().padLeft(2, '0')}';
  }
}

final ValueNotifier<List<Conversation>> conversations = ValueNotifier([
  Conversation(
    id: '1',
    userName: 'Yang Jungwon',
    avatarAsset: 'assets/images/jungwon_avatar.webp',
    isOnline: true,
    messages: [
      ChatMessage(text: 'Hey! Did you see the new comeback? 🎵', isMe: false, time: DateTime.now().subtract(const Duration(minutes: 30))),
      ChatMessage(text: 'Yes!! It was amazing 🔥', isMe: true, time: DateTime.now().subtract(const Duration(minutes: 28))),
      ChatMessage(text: 'Right?! Best one yet 💕', isMe: false, time: DateTime.now().subtract(const Duration(minutes: 25))),
    ],
  ),
  Conversation(
    id: '2',
    userName: 'Chiquita',
    avatarAsset: 'assets/images/jungwon_avatar.webp',
    isOnline: false,
    messages: [
      ChatMessage(text: 'Meow 🐱', isMe: false, time: DateTime.now().subtract(const Duration(hours: 2))),
    ],
  ),
  Conversation(
    id: '3',
    userName: 'Lisa',
    avatarAsset: 'assets/images/jungwon_avatar.webp',
    isOnline: true,
    messages: [
      ChatMessage(text: 'LALISA is everything 👑', isMe: false, time: DateTime.now().subtract(const Duration(hours: 5))),
    ],
  ),
]);

final ValueNotifier<int> unreadMessages = ValueNotifier<int>(3);

/// ─── Followed Users ─────────────────────────────────────────────────────────

final ValueNotifier<Set<String>> followedUsers = ValueNotifier<Set<String>>({});
