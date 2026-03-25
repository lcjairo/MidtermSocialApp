import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../app_state.dart';
import '../services/user_profile_cache.dart';
import '../widgets/firebase_storage_image.dart';

class FeedPostCard extends StatefulWidget {
  final PostItem post;
  final bool isDark;

  const FeedPostCard({super.key, required this.post, required this.isDark});

  @override
  State<FeedPostCard> createState() => _FeedPostCardState();
}

class _FeedPostCardState extends State<FeedPostCard> {
  bool _showHeart = false;
  bool _showComments = false;
  final TextEditingController _commentCtrl = TextEditingController();
  bool _likeBusy = false;
  bool _commentBusy = false;
  String? _resolvedName;
  String? _resolvedPhotoUrl;

  @override
  void initState() {
    super.initState();
    _loadAuthorProfile();
  }

  Future<void> _loadAuthorProfile() async {
    final uid = widget.post.userId;
    if (uid.isEmpty) return;
    final profile = await UserProfileCache.get(uid);
    if (!mounted) return;
    setState(() {
      _resolvedName = UserProfileCache.pickDisplayLabel(profile);
      _resolvedPhotoUrl = UserProfileCache.pickPhotoUrl(profile);
    });
  }

  @override
  void didUpdateWidget(FeedPostCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.post.userId != widget.post.userId ||
        oldWidget.post.id != widget.post.id) {
      _resolvedName = null;
      _resolvedPhotoUrl = null;
      _loadAuthorProfile();
    }
  }

  String get _displayName =>
      (_resolvedName != null && _resolvedName!.trim().isNotEmpty)
          ? _resolvedName!
          : widget.post.username;

  String? get _avatarUrl {
    final fromPost = widget.post.avatarUrl;
    if (fromPost != null && fromPost.isNotEmpty) return fromPost;
    if (_resolvedPhotoUrl != null && _resolvedPhotoUrl!.isNotEmpty) {
      return _resolvedPhotoUrl;
    }
    return null;
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _toggleLike() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    setState(() => _likeBusy = true);
    try {
      final ref = FirebaseFirestore.instance.collection('posts').doc(widget.post.id);
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final snap = await tx.get(ref);
        if (!snap.exists) return;
        final data = snap.data()!;
        final likedBy = List<String>.from(
          (data['likedBy'] as List<dynamic>?)?.map((e) => e as String) ?? [],
        );
        final liked = likedBy.contains(uid);
        if (liked) {
          likedBy.remove(uid);
          tx.update(ref, {
            'likes': FieldValue.increment(-1),
            'likedBy': likedBy,
          });
        } else {
          likedBy.add(uid);
          tx.update(ref, {
            'likes': FieldValue.increment(1),
            'likedBy': likedBy,
          });
        }
      });
      if (mounted) {
        setState(() {
          _showHeart = true;
        });
        Future.delayed(const Duration(milliseconds: 800), () {
          if (mounted) setState(() => _showHeart = false);
        });
      }
    } finally {
      if (mounted) setState(() => _likeBusy = false);
    }
  }

  Future<void> _addComment() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty) return;
    final me = currentUser.value?.displayName ?? 'You';
    setState(() => _commentBusy = true);
    try {
      await FirebaseFirestore.instance.collection('posts').doc(widget.post.id).update({
        'comments': FieldValue.arrayUnion([
          {
            'id': DateTime.now().millisecondsSinceEpoch.toString(),
            'user': me,
            'text': text,
            'time': 'now',
          },
        ]),
      });
      _commentCtrl.clear();
    } finally {
      if (mounted) setState(() => _commentBusy = false);
    }
  }

  Widget _authorAvatar() {
    final url = _avatarUrl;
    if (url != null && url.isNotEmpty) {
      return CircleAvatar(
        radius: 18,
        child: ClipOval(
          child: FirebaseStorageImage(
            url: url,
            width: 36,
            height: 36,
            fit: BoxFit.cover,
          ),
        ),
      );
    }
    return CircleAvatar(
      radius: 18,
      backgroundColor: Colors.grey[400],
      child: Text(
        _displayName.isNotEmpty ? _displayName[0].toUpperCase() : '?',
        style: const TextStyle(
            color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.post;
    final isDark = widget.isDark;
    final bgColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black87;
    final subColor = isDark ? Colors.white60 : const Color(0xFF757575);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      elevation: 2,
      color: bgColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                _authorAvatar(),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_displayName,
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: textColor)),
                      Text(p.timeAgo,
                          style: TextStyle(color: subColor, fontSize: 12)),
                    ],
                  ),
                ),
                IconButton(
                    icon: Icon(Icons.more_horiz, color: textColor),
                    onPressed: () {}),
              ],
            ),
          ),
          GestureDetector(
            onDoubleTap: _likeBusy ? null : () => _toggleLike(),
            child: Stack(
              alignment: Alignment.center,
              children: [
                AspectRatio(aspectRatio: 1, child: _buildImage(p)),
                if (_showHeart)
                  const Icon(Icons.favorite, color: Colors.white, size: 90)
                      .animate()
                      .scale(
                          begin: const Offset(0, 0),
                          end: const Offset(1, 1),
                          duration: 200.ms)
                      .then()
                      .fadeOut(duration: 400.ms),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                GestureDetector(
                  onTap: _likeBusy ? null : _toggleLike,
                  child: Icon(
                    p.isLiked ? Icons.favorite : Icons.favorite_border,
                    size: 28,
                    color: p.isLiked ? const Color(0xFFE60023) : textColor,
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  icon: Icon(Icons.chat_bubble_outline,
                      size: 26, color: textColor),
                  onPressed: () =>
                      setState(() => _showComments = !_showComments),
                ),
                IconButton(
                    icon: Icon(Icons.send_outlined, size: 26, color: textColor),
                    onPressed: () {}),
                const Spacer(),
                GestureDetector(
                  onTap: () => setState(() => p.isSaved = !p.isSaved),
                  child: Icon(
                    p.isSaved ? Icons.bookmark : Icons.bookmark_border,
                    size: 26,
                    color:
                        p.isSaved ? const Color(0xFFE60023) : textColor,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text('${p.likes} likes',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: textColor)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: RichText(
              maxLines: _showComments ? null : 3,
              overflow: _showComments
                  ? TextOverflow.visible
                  : TextOverflow.ellipsis,
              text: TextSpan(
                  style: TextStyle(color: textColor, fontSize: 13),
                  children: [
                    TextSpan(
                        text: '$_displayName ',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, color: textColor)),
                    TextSpan(text: p.caption),
                  ]),
            ),
          ),
          if (!_showComments && p.comments.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GestureDetector(
                onTap: () => setState(() => _showComments = true),
                child: Text(
                    'View all ${p.comments.length} comments',
                    style: TextStyle(color: subColor, fontSize: 13)),
              ),
            ),
          if (_showComments) _buildComments(textColor, subColor),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget _buildImage(PostItem p) {
    if (p.imageUrl != null && p.imageUrl!.isNotEmpty) {
      return FirebaseStorageImage(
        url: p.imageUrl!,
        fit: BoxFit.cover,
      );
    }
    if (p.imageBytes != null && p.imageBytes!.isNotEmpty) {
      return Image.memory(p.imageBytes!,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _placeholder());
    }
    if (!kIsWeb && p.imagePath != null && p.imagePath!.isNotEmpty) {
      return Image.file(File(p.imagePath!),
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _placeholder());
    }
    if (p.imageAsset != null && p.imageAsset!.isNotEmpty) {
      return Image.asset(p.imageAsset!,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _placeholder());
    }
    return _placeholder();
  }

  Widget _placeholder() => Container(
      color: Colors.grey[300],
      child: const Center(
          child: Icon(Icons.image, size: 50, color: Colors.grey)));

  Widget _buildComments(Color textColor, Color subColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          ...widget.post.comments.map((c) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                          radius: 14,
                          backgroundColor: Colors.grey[300],
                          child: Text(
                              c.user.isNotEmpty
                                  ? c.user[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(fontSize: 10))),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              RichText(
                                  text: TextSpan(
                                      style: TextStyle(
                                          color: textColor, fontSize: 13),
                                      children: [
                                    TextSpan(
                                        text: '${c.user} ',
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: textColor)),
                                    TextSpan(text: c.text),
                                  ])),
                              Text(c.time,
                                  style: TextStyle(
                                      color: subColor, fontSize: 11)),
                            ])),
                    ]),
              )),
          Row(children: [
            const CircleAvatar(
                radius: 14,
                backgroundColor: Color(0xFFE60023),
                child:
                    Icon(Icons.person, size: 14, color: Colors.white)),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _commentCtrl,
                enabled: !_commentBusy,
                decoration: InputDecoration(
                  hintText: 'Add a comment...',
                  border: InputBorder.none,
                  hintStyle: TextStyle(color: subColor),
                  isDense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(vertical: 8),
                ),
                onSubmitted: (_) => _addComment(),
              ),
            ),
            IconButton(
                icon: _commentBusy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.send,
                        size: 20, color: Color(0xFFE60023)),
                onPressed: _commentBusy ? null : _addComment),
          ]),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
