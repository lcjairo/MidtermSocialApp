import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../app_state.dart';
import '../services/user_profile_cache.dart';
import '../widgets/firebase_storage_image.dart';
import 'create_story_page.dart';

class StoriesSection extends StatelessWidget {
  final bool isDark;
  const StoriesSection({super.key, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: storiesLoadError,
      builder: (context, storyErr, __) {
        return ValueListenableBuilder<List<StoryItem>>(
          valueListenable: stories,
          builder: (context, storyList, _) {
            if (storyErr != null && storyErr.isNotEmpty) {
              return Container(
                height: 130,
                padding: const EdgeInsets.all(12),
                color: isDark ? const Color(0xFF121212) : Colors.white,
                alignment: Alignment.center,
                child: Text(
                  'Stories unavailable (Firestore). Check rules / index.\n$storyErr',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.white54 : Colors.grey[700],
                  ),
                ),
              );
            }
            return Container(
              height: 130,
              padding: const EdgeInsets.symmetric(vertical: 8),
              color: isDark ? const Color(0xFF121212) : Colors.white,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                itemCount: storyList.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) return _buildAddStoryTile(context);
                  final story = storyList[index - 1];
                  return StoryRingTile(
                    story: story,
                    storyIndex: index - 1,
                    storyList: storyList,
                    isDark: isDark,
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAddStoryTile(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute(builder: (_) => const CreateStoryPage()),
      ),
      child: Container(
        width: 80,
        margin: const EdgeInsets.symmetric(horizontal: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          color: const Color(0xFFE60023),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: const Icon(Icons.add, color: Color(0xFFE60023), size: 20),
            ),
            const SizedBox(height: 6),
            const Text(
              'Your\nStory',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

}

class StoryRingTile extends StatefulWidget {
  final StoryItem story;
  final int storyIndex;
  final List<StoryItem> storyList;
  final bool isDark;

  const StoryRingTile({
    super.key,
    required this.story,
    required this.storyIndex,
    required this.storyList,
    required this.isDark,
  });

  @override
  State<StoryRingTile> createState() => _StoryRingTileState();
}

class _StoryRingTileState extends State<StoryRingTile> {
  String? _resolvedName;
  String? _resolvedPhoto;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final uid = widget.story.userId;
    if (uid.isEmpty) return;
    final p = await UserProfileCache.get(uid);
    if (!mounted) return;
    setState(() {
      _resolvedName = UserProfileCache.pickDisplayLabel(p);
      _resolvedPhoto = UserProfileCache.pickPhotoUrl(p);
    });
  }

  @override
  void didUpdateWidget(StoryRingTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.story.userId != widget.story.userId ||
        oldWidget.story.id != widget.story.id) {
      _resolvedName = null;
      _resolvedPhoto = null;
      _loadProfile();
    }
  }

  String get _displayName {
    final r = _resolvedName;
    if (r != null && r.trim().isNotEmpty) return r;
    return widget.story.userName;
  }

  String? get _avatarUrl {
    final a = widget.story.avatarUrl;
    if (a != null && a.isNotEmpty) return a;
    final r = _resolvedPhoto;
    if (r != null && r.isNotEmpty) return r;
    return null;
  }

  Widget _background() {
    final story = widget.story;
    if (story.imageUrl != null && story.imageUrl!.isNotEmpty) {
      return FirebaseStorageImage(url: story.imageUrl!, fit: BoxFit.cover);
    }
    if (story.imageBytes != null && story.imageBytes!.isNotEmpty) {
      return Image.memory(story.imageBytes!, fit: BoxFit.cover);
    }
    if (!kIsWeb &&
        story.imagePath != null &&
        story.imagePath!.isNotEmpty) {
      return Image.file(File(story.imagePath!), fit: BoxFit.cover);
    }
    if (story.assetImage != null && story.assetImage!.isNotEmpty) {
      return Image.asset(story.assetImage!, fit: BoxFit.cover);
    }
    return Container(color: Colors.grey[400]);
  }

  bool get _hasImage {
    final story = widget.story;
    return (story.imageUrl != null && story.imageUrl!.isNotEmpty) ||
        (story.imageBytes != null && story.imageBytes!.isNotEmpty) ||
        (!kIsWeb &&
            story.imagePath != null &&
            story.imagePath!.isNotEmpty) ||
        (story.assetImage != null && story.assetImage!.isNotEmpty);
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.story;
    final isDark = widget.isDark;
    final hasImage = _hasImage;

    return GestureDetector(
      onTap: () {
        if (!hasImage) return;
        Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute(
            builder: (_) => StoryViewerPage(
              stories: widget.storyList,
              initialIndex: widget.storyIndex,
              isDark: isDark,
            ),
          ),
        );
      },
      child: Container(
        width: 80,
        height: 118,
        margin: const EdgeInsets.symmetric(horizontal: 5),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _background(),
              if (hasImage)
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.black.withOpacity(0.55),
                        ],
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: 6,
                left: 6,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: story.isMe ? Colors.white : const Color(0xFFE60023),
                      width: 2,
                    ),
                  ),
                  child: CircleAvatar(
                    radius: 12,
                    backgroundColor: Colors.grey,
                    child: ClipOval(
                      child: _avatarUrl != null && _avatarUrl!.isNotEmpty
                          ? FirebaseStorageImage(
                              url: _avatarUrl!,
                              width: 24,
                              height: 24,
                              fit: BoxFit.cover,
                            )
                          : Image.asset(
                              story.avatarAsset,
                              width: 24,
                              height: 24,
                              fit: BoxFit.cover,
                            ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 6,
                left: 4,
                right: 4,
                child: Text(
                  _displayName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: hasImage
                        ? Colors.white
                        : (isDark ? Colors.white70 : Colors.black87),
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                    shadows: hasImage
                        ? const [Shadow(blurRadius: 4, color: Colors.black)]
                        : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Story Viewer ─────────────────────────────────────────────────────────────

class _StoryViewerAuthorRow extends StatefulWidget {
  final StoryItem story;

  const _StoryViewerAuthorRow({super.key, required this.story});

  @override
  State<_StoryViewerAuthorRow> createState() => _StoryViewerAuthorRowState();
}

class _StoryViewerAuthorRowState extends State<_StoryViewerAuthorRow> {
  String? _resolvedName;
  String? _resolvedPhoto;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(_StoryViewerAuthorRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.story.userId != widget.story.userId ||
        oldWidget.story.id != widget.story.id) {
      _resolvedName = null;
      _resolvedPhoto = null;
      _load();
    }
  }

  Future<void> _load() async {
    final uid = widget.story.userId;
    if (uid.isEmpty) return;
    final p = await UserProfileCache.get(uid);
    if (!mounted) return;
    setState(() {
      _resolvedName = UserProfileCache.pickDisplayLabel(p);
      _resolvedPhoto = UserProfileCache.pickPhotoUrl(p);
    });
  }

  String get _name {
    if (_resolvedName != null && _resolvedName!.trim().isNotEmpty) {
      return _resolvedName!;
    }
    return widget.story.userName;
  }

  String? get _avatarUrl {
    final fromStory = widget.story.avatarUrl;
    if (fromStory != null && fromStory.isNotEmpty) return fromStory;
    if (_resolvedPhoto != null && _resolvedPhoto!.isNotEmpty) {
      return _resolvedPhoto;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final story = widget.story;
    final url = _avatarUrl;
    return Row(children: [
      CircleAvatar(
        radius: 18,
        backgroundColor: Colors.grey[800],
        child: ClipOval(
          child: url != null && url.isNotEmpty
              ? FirebaseStorageImage(
                  url: url,
                  width: 36,
                  height: 36,
                  fit: BoxFit.cover,
                )
              : Image.asset(
                  story.avatarAsset,
                  width: 36,
                  height: 36,
                  fit: BoxFit.cover,
                ),
        ),
      ),
      const SizedBox(width: 8),
      Text(
        _name,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 15,
          fontWeight: FontWeight.bold,
          shadows: [Shadow(blurRadius: 6, color: Colors.black)],
        ),
      ),
    ]);
  }
}

class StoryViewerPage extends StatefulWidget {
  final List<StoryItem> stories;
  final int initialIndex;
  final bool isDark;

  const StoryViewerPage({
    super.key,
    required this.stories,
    required this.initialIndex,
    required this.isDark,
  });

  @override
  State<StoryViewerPage> createState() => _StoryViewerPageState();
}

class _StoryViewerPageState extends State<StoryViewerPage>
    with SingleTickerProviderStateMixin {
  late final PageController _pageCtrl;
  late AnimationController _progressCtrl;
  int _current = 0;

  @override
  void initState() {
    super.initState();
    _current = widget.initialIndex;
    _pageCtrl = PageController(initialPage: widget.initialIndex);
    _progressCtrl =
        AnimationController(vsync: this, duration: const Duration(seconds: 5))
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed) _nextStory();
          })
          ..forward();
  }

  void _nextStory() {
    if (_current < widget.stories.length - 1) {
      _pageCtrl.nextPage(
          duration: const Duration(milliseconds: 300), curve: Curves.easeIn);
    } else {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    _progressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            PageView.builder(
              controller: _pageCtrl,
              itemCount: widget.stories.length,
              onPageChanged: (i) {
                setState(() => _current = i);
                _progressCtrl.reset();
                _progressCtrl.forward();
              },
              itemBuilder: (context, index) {
                final story = widget.stories[index];
                Widget img;

                if (story.imageUrl != null && story.imageUrl!.isNotEmpty) {
                  img = Positioned.fill(
                    child: FirebaseStorageImage(
                      url: story.imageUrl!,
                      fit: BoxFit.contain,
                    ),
                  );
                } else if (story.imageBytes != null &&
                    story.imageBytes!.isNotEmpty) {
                  img = Image.memory(
                    story.imageBytes!,
                    fit: BoxFit.contain,
                    width: double.infinity,
                    height: double.infinity,
                  );
                } else if (!kIsWeb &&
                    story.imagePath != null &&
                    story.imagePath!.isNotEmpty) {
                  img = Image.file(
                    File(story.imagePath!),
                    fit: BoxFit.contain,
                    width: double.infinity,
                    height: double.infinity,
                  );
                } else if (story.assetImage != null &&
                    story.assetImage!.isNotEmpty) {
                  img = Image.asset(
                    story.assetImage!,
                    fit: BoxFit.contain,
                    width: double.infinity,
                    height: double.infinity,
                  );
                } else {
                  img = const Center(
                    child: Icon(Icons.broken_image,
                        color: Colors.white54, size: 60),
                  );
                }

                return GestureDetector(
                  onTapUp: (d) {
                    final half = MediaQuery.of(context).size.width / 2;
                    if (d.globalPosition.dx < half) {
                      if (_current > 0) {
                        _pageCtrl.previousPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeIn);
                      }
                    } else {
                      _nextStory();
                    }
                  },
                  child: Stack(fit: StackFit.expand, children: [
                    img,
                    Positioned(
                      bottom: 24,
                      left: 16,
                      child: _StoryViewerAuthorRow(
                        key: ValueKey(story.id),
                        story: story,
                      ),
                    ),
                  ]),
                );
              },
            ),

            // Progress bar
            Positioned(
              top: 8,
              left: 8,
              right: 8,
              child: Row(
                children: List.generate(widget.stories.length, (i) {
                  return Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      height: 3,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                      child: i < _current
                          ? Container(
                              decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(2)))
                          : i == _current
                              ? AnimatedBuilder(
                                  animation: _progressCtrl,
                                  builder: (_, __) => FractionallySizedBox(
                                    alignment: Alignment.centerLeft,
                                    widthFactor: _progressCtrl.value,
                                    child: Container(
                                        decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(2))),
                                  ),
                                )
                              : const SizedBox(),
                    ),
                  );
                }),
              ),
            ),

            // Close
            Positioned(
              top: 20,
              right: 4,
              child: IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, color: Colors.white, size: 26),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
