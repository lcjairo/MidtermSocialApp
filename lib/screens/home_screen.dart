import 'package:flutter/material.dart';
import 'stories.dart';
import 'pinterest_grid.dart';
import 'feed_post.dart';
import 'create_post_page.dart';
import '../app_state.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _showGrid = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF121212) : Colors.white;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        elevation: 0,
        title: const Text(
          'K-Files',
          style: TextStyle(
            color: Color(0xFFE60023),
            fontWeight: FontWeight.bold,
            fontSize: 26,
            letterSpacing: -0.5,
          ),
        ),
        actions: [
          // ── Post button ──
          TextButton.icon(
            onPressed: () {
              Navigator.of(context, rootNavigator: true).push(
                MaterialPageRoute(builder: (_) => const CreatePostPage()),
              );
            },
            icon: const Icon(Icons.add_box_outlined, color: Color(0xFFE60023), size: 20),
            label: const Text('Post', style: TextStyle(color: Color(0xFFE60023), fontWeight: FontWeight.bold)),
          ),
          // ── Notification heart ──
          ValueListenableBuilder<int>(
            valueListenable: unreadNotifications,
            builder: (context, count, _) => Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  icon: Icon(Icons.favorite_border, color: isDark ? Colors.white : Colors.black),
                  onPressed: () {
                    unreadNotifications.value = 0;
                    Navigator.of(context, rootNavigator: true).push(
                      MaterialPageRoute(builder: (_) => const NotificationsPage()),
                    );
                  },
                ),
                if (count > 0)
                  Positioned(
                    right: 6,
                    top: 6,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(color: Color(0xFFE60023), shape: BoxShape.circle),
                      child: Text('$count', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                    ),
                  ),
              ],
            ),
          ),
          // ── Chat bubble ──
          ValueListenableBuilder<int>(
            valueListenable: unreadMessages,
            builder: (context, count, _) => Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  icon: Icon(Icons.chat_bubble_outline, color: isDark ? Colors.white : Colors.black),
                  onPressed: () {
                    Navigator.of(context, rootNavigator: true).push(
                      MaterialPageRoute(builder: (_) => const MessagesPage()),
                    );
                  },
                ),
                if (count > 0)
                  Positioned(
                    right: 6,
                    top: 6,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(color: Color(0xFFE60023), shape: BoxShape.circle),
                      child: Text('$count', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          StoriesSection(isDark: isDark),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _toggleBtn(
                  selected: !_showGrid,
                  icon: Icons.view_agenda,
                  label: 'Feed',
                  isDark: isDark,
                  onTap: () => setState(() => _showGrid = false),
                ),
                const SizedBox(width: 12),
                _toggleBtn(
                  selected: _showGrid,
                  icon: Icons.grid_view,
                  label: 'Grid',
                  isDark: isDark,
                  onTap: () => setState(() => _showGrid = true),
                ),
              ],
            ),
          ),
          Expanded(
            child: _showGrid
                ? PinterestGrid(isDark: isDark)
                : ValueListenableBuilder<String?>(
                    valueListenable: feedPostsError,
                    builder: (context, err, __) {
                      return ValueListenableBuilder<List<PostItem>>(
                        valueListenable: feedPosts,
                        builder: (context, posts, _) {
                          if (err != null && err.isNotEmpty) {
                            return SingleChildScrollView(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.cloud_off,
                                      size: 48, color: isDark ? Colors.white54 : Colors.grey),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Could not load posts',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: isDark ? Colors.white : Colors.black87,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Deploy Firestore rules that allow read on `posts`, and add any index the Firebase console links from the error.\n\n$err',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isDark ? Colors.white54 : Colors.grey[700],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }
                          if (posts.isEmpty) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(
                                  'No posts yet.\nCreate a post or ask friends to share — everyone\'s posts appear here.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: isDark ? Colors.white54 : Colors.grey[600],
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                            );
                          }
                          return RefreshIndicator(
                            onRefresh: () async =>
                                await Future.delayed(const Duration(seconds: 1)),
                            color: const Color(0xFFE60023),
                            child: ListView.builder(
                              itemCount: posts.length,
                              itemBuilder: (context, i) =>
                                  FeedPostCard(post: posts[i], isDark: isDark),
                            ),
                          );
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _toggleBtn({
    required bool selected,
    required IconData icon,
    required String label,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFE60023) : (isDark ? const Color(0xFF2C2C2C) : Colors.grey[100]),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: selected ? Colors.white : (isDark ? Colors.white70 : Colors.grey[600])),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(color: selected ? Colors.white : (isDark ? Colors.white70 : Colors.grey[600]), fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

// ─── Notifications Page ────────────────────────────────────────────────────────

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Activity')),
      body: ValueListenableBuilder<List<NotificationItem>>(
        valueListenable: notifications,
        builder: (context, items, _) => ListView.separated(
          itemCount: items.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, i) {
            final notif = items[i];
            return ListTile(
              onTap: () {
                final updated = [...notifications.value];
                updated[i] = NotificationItem(
                  id: notif.id,
                  user: notif.user,
                  action: notif.action,
                  time: notif.time,
                  isRead: true,
                );
                notifications.value = updated;
              },
              leading: CircleAvatar(
                backgroundColor: const Color(0xFFE60023).withOpacity(0.1),
                child: Text(notif.user[0], style: const TextStyle(color: Color(0xFFE60023), fontWeight: FontWeight.bold)),
              ),
              title: RichText(
                text: TextSpan(
                  style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 14),
                  children: [
                    TextSpan(text: notif.user, style: const TextStyle(fontWeight: FontWeight.bold)),
                    TextSpan(text: ' ${notif.action}'),
                  ],
                ),
              ),
              subtitle: Text(notif.time, style: TextStyle(color: Colors.grey[500], fontSize: 12)),
              trailing: !notif.isRead
                  ? Container(width: 8, height: 8, decoration: const BoxDecoration(color: Color(0xFFE60023), shape: BoxShape.circle))
                  : null,
            );
          },
        ),
      ),
    );
  }
}

// ─── Messages Page ─────────────────────────────────────────────────────────────

class MessagesPage extends StatelessWidget {
  const MessagesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages'),
      ),
      body: ValueListenableBuilder<List<Conversation>>(
        valueListenable: conversations,
        builder: (context, convos, _) => ListView.separated(
          itemCount: convos.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, i) {
            final convo = convos[i];
            return ListTile(
              onTap: () {
                // Mark messages read
                unreadMessages.value = 0;
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => ChatPage(conversation: convo)),
                );
              },
              leading: Stack(
                children: [
                  CircleAvatar(radius: 26, backgroundImage: AssetImage(convo.avatarAsset)),
                  if (convo.isOnline)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                          border: Border.all(color: isDark ? const Color(0xFF121212) : Colors.white, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
              title: Text(convo.userName, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(convo.lastMessage, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: Colors.grey[500])),
              trailing: Text(convo.lastTime, style: TextStyle(color: Colors.grey[400], fontSize: 12)),
            );
          },
        ),
      ),
    );
  }
}

// ─── Chat Page ─────────────────────────────────────────────────────────────────

class ChatPage extends StatefulWidget {
  final Conversation conversation;
  const ChatPage({super.key, required this.conversation});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _ctrl = TextEditingController();
  final ScrollController _scroll = ScrollController();

  @override
  void dispose() {
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send() {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;

    final msg = ChatMessage(text: text, isMe: true, time: DateTime.now());
    widget.conversation.messages.add(msg);

    // Update notifier
    conversations.value = [...conversations.value];
    _ctrl.clear();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });

    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final convo = widget.conversation;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Stack(
              children: [
                CircleAvatar(radius: 18, backgroundImage: AssetImage(convo.avatarAsset)),
                if (convo.isOnline)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(convo.userName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                if (convo.isOnline)
                  const Text('Online', style: TextStyle(fontSize: 11, color: Colors.green)),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.all(12),
              itemCount: convo.messages.length,
              itemBuilder: (context, i) {
                final msg = convo.messages[i];
                return _buildBubble(msg, isDark);
              },
            ),
          ),
          // Input bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 8, offset: const Offset(0, -2))],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      decoration: InputDecoration(
                        hintText: 'Message...',
                        filled: true,
                        fillColor: isDark ? const Color(0xFF2C2C2C) : Colors.grey[100],
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      ),
                      onSubmitted: (_) => _send(),
                      textInputAction: TextInputAction.send,
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _send,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: const BoxDecoration(
                        color: Color(0xFFE60023),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.send, color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBubble(ChatMessage msg, bool isDark) {
    final isMe = msg.isMe;
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.72),
        decoration: BoxDecoration(
          color: isMe
              ? const Color(0xFFE60023)
              : (isDark ? const Color(0xFF2C2C2C) : Colors.grey[200]),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isMe ? 18 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 18),
          ),
        ),
        child: Text(
          msg.text,
          style: TextStyle(
            color: isMe ? Colors.white : (isDark ? Colors.white : Colors.black87),
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}
