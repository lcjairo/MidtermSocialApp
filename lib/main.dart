import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app_state.dart';
import 'firebase_options.dart';
import 'screens/auth_page.dart';
import 'screens/create_pin_page.dart';
import 'screens/create_post_page.dart';
import 'screens/create_story_page.dart';
import 'screens/home_screen.dart';
import 'screens/profile_page.dart';
import 'screens/search_page.dart';
import 'services/auth_service.dart';
import 'services/post_repository.dart';
import 'services/story_repository.dart';

/// App entrypoint:
/// 1) Initialize Firebase
/// 2) Start realtime Firestore listeners for posts/stories
/// 3) Keep [currentUser] synced with auth state
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  PostRepository.subscribe(feedPosts);
  StoryRepository.subscribe(stories);
  FirebaseAuth.instance.authStateChanges().listen((_) {
    AuthService.loadCurrentAccount().then((acc) => currentUser.value = acc);
  });
  runApp(const KFilesApp());
}

class KFilesApp extends StatefulWidget {
  const KFilesApp({super.key});
  @override
  State<KFilesApp> createState() => _KFilesAppState();
}

class _KFilesAppState extends State<KFilesApp> {
  ThemeMode _themeMode = ThemeMode.light;
  void _toggleTheme(ThemeMode mode) => setState(() => _themeMode = mode);

  @override
  Widget build(BuildContext context) {
    // Root auth gate: signed-out users see AuthPage, signed-in users see app.
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'K-Files',
      themeMode: _themeMode,
      theme: _lightTheme,
      darkTheme: _darkTheme,
      home: ValueListenableBuilder<UserAccount?>(
        valueListenable: currentUser,
        builder: (context, user, _) {
          if (user == null) return const AuthPage();
          return MainNavPage(toggleTheme: _toggleTheme, currentTheme: _themeMode);
        },
      ),
    );
  }

  static final ThemeData _lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    primaryColor: const Color(0xFFE60023),
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      elevation: 0,
      iconTheme: IconThemeData(color: Colors.black),
      titleTextStyle: TextStyle(color: Colors.black, fontSize: 20, fontWeight: FontWeight.bold),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );

  static final ThemeData _darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    primaryColor: const Color(0xFFE60023),
    scaffoldBackgroundColor: const Color(0xFF121212),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFF1E1E1E),
      elevation: 0,
      iconTheme: IconThemeData(color: Colors.white),
      titleTextStyle: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
    ),
    cardTheme: CardThemeData(
      color: const Color(0xFF1E1E1E),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}

// ─── Main Navigation ──────────────────────────────────────────────────────────

class MainNavPage extends StatefulWidget {
  final Function(ThemeMode) toggleTheme;
  final ThemeMode currentTheme;
  const MainNavPage({super.key, required this.toggleTheme, required this.currentTheme});

  @override
  State<MainNavPage> createState() => _MainNavPageState();
}

class _MainNavPageState extends State<MainNavPage> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;

    final pages = <Widget>[
      const HomeScreen(),
      const SearchPage(),
      const ProfilePage(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: bgColor,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, -2))],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _navItem(0, Icons.home_outlined, Icons.home),
                _navItem(1, Icons.search_outlined, Icons.search),
                _centerBtn(),
                _navItem(2, Icons.person_outline, Icons.person),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.small(
        onPressed: () => widget.toggleTheme(
          widget.currentTheme == ThemeMode.light ? ThemeMode.dark : ThemeMode.light,
        ),
        backgroundColor: const Color(0xFFE60023),
        child: Icon(isDark ? Icons.light_mode : Icons.dark_mode, color: Colors.white),
      ),
    );
  }

  Widget _navItem(int idx, IconData icon, IconData activeIcon) {
    final sel = _index == idx;
    return InkWell(
      onTap: () => setState(() => _index = idx),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: sel ? const Color(0xFFE60023).withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          sel ? activeIcon : icon,
          color: sel ? const Color(0xFFE60023) : Colors.grey[600],
          size: 26,
        ),
      ),
    );
  }

  Widget _centerBtn() {
    return GestureDetector(
      onTap: _showCreateSheet,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFE60023),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [BoxShadow(color: const Color(0xFFE60023).withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: const Icon(Icons.add, color: Colors.white, size: 28),
      ),
    );
  }

  void _showCreateSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Create', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.post_add, color: Color(0xFFE60023)),
              title: const Text('New Post'),
              subtitle: const Text('Share a photo, video, or caption'),
              onTap: () {
                Navigator.pop(sheetCtx);
                Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(builder: (_) => const CreatePostPage()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.auto_stories, color: Color(0xFFE60023)),
              title: const Text('Create Story'),
              subtitle: const Text('Share a moment with your followers'),
              onTap: () {
                Navigator.pop(sheetCtx);
                Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(builder: (_) => const CreateStoryPage()));
              },
            ),
            ListTile(
              leading: const Icon(Icons.push_pin_outlined, color: Color(0xFFE60023)),
              title: const Text('Create Pin'),
              onTap: () {
                Navigator.pop(sheetCtx);
                Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(builder: (_) => const CreatePinPage()));
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
