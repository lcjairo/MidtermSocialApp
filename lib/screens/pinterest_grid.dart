import 'package:flutter/material.dart';

import '../app_state.dart';
import '../widgets/firebase_storage_image.dart';

class PinterestGridItem extends StatelessWidget {
  final bool isDark;
  final String imageUrl;
  final String title;
  final String userName;
  final String userAvatar;
  final int likes;
  final int comments;
  final double height;

  const PinterestGridItem({
    super.key,
    required this.isDark,
    required this.imageUrl,
    required this.title,
    required this.userName,
    required this.userAvatar,
    required this.likes,
    required this.comments,
    required this.height,
  });

  bool get _networkImage => imageUrl.startsWith('http');

  @override
  Widget build(BuildContext context) {
    final cardColor = isDark ? const Color(0xFF2C2C2C) : Colors.white;
    final textColor = isDark ? Colors.white : Colors.black87;
    final subtitleColor = isDark ? Colors.white60 : Colors.grey[600];

    final Widget topImage = _networkImage
        ? FirebaseStorageImage(url: imageUrl, fit: BoxFit.cover)
        : Image.asset(imageUrl,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                  color: Colors.grey[300],
                  child: const Center(
                      child: Icon(Icons.image, size: 40, color: Colors.grey)));
            });

    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: topImage),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: textColor),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      CircleAvatar(
                          radius: 12,
                          backgroundColor: Colors.grey[300],
                          child: ClipOval(
                            child: userAvatar.startsWith('http')
                                ? FirebaseStorageImage(
                                    url: userAvatar,
                                    width: 24,
                                    height: 24,
                                    fit: BoxFit.cover,
                                  )
                                : Image.asset(
                                    userAvatar,
                                    width: 24,
                                    height: 24,
                                    fit: BoxFit.cover,
                                  ),
                          )),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Text(userName,
                              style: TextStyle(color: subtitleColor, fontSize: 11),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis)),
                      Icon(Icons.favorite, size: 14, color: subtitleColor),
                      const SizedBox(width: 2),
                      Text('$likes',
                          style: TextStyle(color: subtitleColor, fontSize: 11)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PinterestGrid extends StatelessWidget {
  final bool isDark;
  const PinterestGrid({super.key, required this.isDark});

  static const _heights = [220.0, 180.0, 250.0, 200.0, 230.0, 190.0];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<PostItem>>(
      valueListenable: feedPosts,
      builder: (context, posts, _) {
        if (posts.isEmpty) {
          return Center(
            child: Text(
              'No posts in the grid yet.',
              style: TextStyle(color: isDark ? Colors.white54 : Colors.grey[600]),
            ),
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.all(10),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.7,
          ),
          itemCount: posts.length,
          itemBuilder: (context, index) {
            final p = posts[index];
            final img = (p.imageUrl != null && p.imageUrl!.isNotEmpty)
                ? p.imageUrl!
                : (p.imageAsset ?? p.avatarAsset);
            final avatar = p.avatarUrl ?? p.avatarAsset;
            return PinterestGridItem(
              isDark: isDark,
              imageUrl: img,
              title: p.caption,
              userName: p.username,
              userAvatar: avatar,
              likes: p.likes,
              comments: p.comments.length,
              height: _heights[index % _heights.length],
            );
          },
        );
      },
    );
  }
}
