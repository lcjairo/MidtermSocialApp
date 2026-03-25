import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../app_state.dart';
import '../services/auth_service.dart';
import '../services/storage_service.dart';
import '../widgets/firebase_storage_image.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<UserAccount?>(
      valueListenable: currentUser,
      builder: (context, user, _) {
        if (user == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return _buildProfile(context, user);
      },
    );
  }

  Widget _buildProfile(BuildContext context, UserAccount user) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final subText = isDark ? Colors.white54 : Colors.grey[600]!;
    final divColor = isDark ? Colors.white12 : Colors.grey[200]!;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text('Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Color(0xFFE60023)),
            tooltip: 'Logout',
            onPressed: () => _confirmLogout(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ── Header card ──────────────────────────────────────────────
            Container(
              width: double.infinity,
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
              child: Column(
                children: [
                  Stack(
                    children: [
                      GestureDetector(
                        onTap: () => _pickProfilePhoto(user),
                        child: _profileAvatar(user),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: GestureDetector(
                          onTap: () => _pickProfilePhoto(user),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: Color(0xFFE60023),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.camera_alt,
                                color: Colors.white, size: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    user.displayName,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(user.username, style: TextStyle(color: subText, fontSize: 14)),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.email_outlined, size: 14, color: subText),
                      const SizedBox(width: 4),
                      Text(user.email, style: TextStyle(color: subText, fontSize: 13)),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            // ── Stats row ────────────────────────────────────────────────
            Container(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Row(
                children: [
                  ValueListenableBuilder<Set<String>>(
                    valueListenable: followedUsers,
                    builder: (_, set, __) => _statCell('${set.length}', 'Following', divColor, false),
                  ),
                  _statCell('128', 'Followers', divColor, true),
                  ValueListenableBuilder<List<PostItem>>(
                    valueListenable: feedPosts,
                    builder: (_, posts, __) {
                      final mine = posts.where((p) => p.username == user.displayName).length;
                      return _statCell('$mine', 'Posts', divColor, true);
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            // ── Edit Profile button ───────────────────────────────────────
            Container(
              color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton.icon(
                  onPressed: () => _openEditProfile(context, user),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit Profile', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFE60023),
                    side: const BorderSide(color: Color(0xFFE60023)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 10),

            // ── Account Settings ─────────────────────────────────────────
            _sectionCard(
              isDark: isDark,
              title: 'Account Settings',
              children: [
                _settingTile(
                  icon: Icons.person_outline,
                  label: 'Edit Profile',
                  sub: 'Change name, username',
                  onTap: () => _openEditProfile(context, user),
                ),
                Divider(height: 1, color: divColor),
                _settingTile(
                  icon: Icons.lock_outline,
                  label: 'Change Password',
                  sub: 'Update your password',
                  onTap: () => _openChangePassword(context),
                ),
                Divider(height: 1, color: divColor),
                _settingTile(
                  icon: Icons.notifications_outlined,
                  label: 'Notifications',
                  sub: 'Manage push notifications',
                  onTap: () => _showComingSoon(context, 'Notification settings'),
                ),
                Divider(height: 1, color: divColor),
                _settingTile(
                  icon: Icons.privacy_tip_outlined,
                  label: 'Privacy',
                  sub: 'Account privacy & security',
                  onTap: () => _showComingSoon(context, 'Privacy settings'),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // ── More ─────────────────────────────────────────────────────
            _sectionCard(
              isDark: isDark,
              title: 'More',
              children: [
                _settingTile(
                  icon: Icons.help_outline,
                  label: 'Help & Support',
                  onTap: () => _showComingSoon(context, 'Help'),
                ),
                Divider(height: 1, color: divColor),
                _settingTile(
                  icon: Icons.info_outline,
                  label: 'About K-Files',
                  onTap: () => showAboutDialog(
                    context: context,
                    applicationName: 'K-Files',
                    applicationVersion: '1.0.0',
                    applicationLegalese: '© 2025 K-Files',
                  ),
                ),
                Divider(height: 1, color: divColor),
                _settingTile(
                  icon: Icons.logout,
                  label: 'Logout',
                  labelColor: const Color(0xFFE60023),
                  onTap: () => _confirmLogout(context),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // ── My Posts grid ─────────────────────────────────────────────
            ValueListenableBuilder<List<PostItem>>(
              valueListenable: feedPosts,
              builder: (context, posts, _) {
                final mine = posts.where((p) => p.username == user.displayName).toList();
                if (mine.isEmpty) return const SizedBox(height: 20);
                return Container(
                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                        child: Text('My Posts',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: isDark ? Colors.white : Colors.black87,
                            )),
                      ),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3, mainAxisSpacing: 4, crossAxisSpacing: 4,
                        ),
                        itemCount: mine.length,
                        itemBuilder: (context, i) {
                          final p = mine[i];
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: _postThumbnail(p),
                          );
                        },
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  Widget _statCell(String count, String label, Color divColor, bool leftBorder) {
    return Expanded(
      child: Container(
        decoration: BoxDecoration(
          border: leftBorder ? Border(left: BorderSide(color: divColor)) : null,
        ),
        child: Column(
          children: [
            Text(count, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _sectionCard({required bool isDark, required String title, required List<Widget> children}) {
    return Container(
      color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.grey[500],
                letterSpacing: 0.5,
              ),
            ),
          ),
          ...children,
        ],
      ),
    );
  }

  Widget _settingTile({
    required IconData icon,
    required String label,
    String? sub,
    Color? labelColor,
    required VoidCallback onTap,
  }) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFFE60023).withOpacity(0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: labelColor ?? const Color(0xFFE60023), size: 20),
      ),
      title: Text(label, style: TextStyle(fontWeight: FontWeight.w500, color: labelColor)),
      subtitle: sub != null ? Text(sub, style: TextStyle(fontSize: 12, color: Colors.grey[500])) : null,
      trailing: const Icon(Icons.chevron_right, color: Colors.grey),
    );
  }

  Widget _profileAvatar(UserAccount user) {
    if (user.photoUrl != null && user.photoUrl!.isNotEmpty) {
      return CircleAvatar(
        radius: 50,
        backgroundColor: const Color(0xFFE60023),
        child: ClipOval(
          child: FirebaseStorageImage(
            url: user.photoUrl!,
            width: 100,
            height: 100,
            fit: BoxFit.cover,
          ),
        ),
      );
    }
    if (user.profileImageBytes != null && user.profileImageBytes!.isNotEmpty) {
      return CircleAvatar(
        radius: 50,
        backgroundColor: const Color(0xFFE60023),
        backgroundImage: MemoryImage(user.profileImageBytes!),
      );
    }
    return CircleAvatar(
      radius: 50,
      backgroundColor: const Color(0xFFE60023),
      child: Text(
        user.displayName.isNotEmpty ? user.displayName[0].toUpperCase() : '?',
        style: const TextStyle(
            fontSize: 42, color: Colors.white, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _postThumbnail(PostItem p) {
    if (p.imageUrl != null && p.imageUrl!.isNotEmpty) {
      return FirebaseStorageImage(url: p.imageUrl!, fit: BoxFit.cover);
    }
    if (p.imageBytes != null && p.imageBytes!.isNotEmpty) {
      return Image.memory(p.imageBytes!, fit: BoxFit.cover);
    }
    if (!kIsWeb && p.imagePath != null && p.imagePath!.isNotEmpty) {
      return Image.file(File(p.imagePath!), fit: BoxFit.cover);
    }
    if (p.imageAsset != null && p.imageAsset!.isNotEmpty) {
      return Image.asset(p.imageAsset!, fit: BoxFit.cover);
    }
    return Container(
      color: const Color(0xFFE60023).withOpacity(0.2),
      child: const Center(child: Icon(Icons.image, color: Color(0xFFE60023))),
    );
  }

  Future<void> _pickProfilePhoto(UserAccount user) async {
    final picker = ImagePicker();
    final x = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (x == null) return;
    final bytes = await x.readAsBytes();
    try {
      final url =
          await StorageService.uploadProfilePhoto(uid: user.uid, bytes: bytes);
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({'photoUrl': url});
      user.photoUrl = url;
      user.profileImageBytes = null;
      currentUser.notifyListeners();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update photo: $e')),
      );
    }
  }

  Future<void> _openEditProfile(BuildContext context, UserAccount user) async {
    final result = await Navigator.of(context, rootNavigator: true)
        .push<EditProfileResult>(
      MaterialPageRoute(
        builder: (_) => EditProfilePage(
          initialName: user.displayName,
          initialUsername: user.username,
          profileImageBytes: user.profileImageBytes,
          photoUrl: user.photoUrl,
        ),
      ),
    );
    if (result == null) return;
    final err = await AuthService.updateProfile(
      displayName: result.name,
      username: result.username,
    );
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    user.displayName = result.name;
    user.username = result.username;
    currentUser.notifyListeners();
  }

  void _openChangePassword(BuildContext context) {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(builder: (_) => const ChangePasswordPage()),
    );
  }

  void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature coming soon!'), behavior: SnackBarBehavior.floating),
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await AuthService.signOut();
            },
            child: const Text('Logout', style: TextStyle(color: Color(0xFFE60023))),
          ),
        ],
      ),
    );
  }
}

// ─── Edit Profile ─────────────────────────────────────────────────────────────

class EditProfileResult {
  final String name;
  final String username;
  EditProfileResult({required this.name, required this.username});
}

class EditProfilePage extends StatefulWidget {
  final String initialName;
  final String initialUsername;
  final Uint8List? profileImageBytes;
  final String? photoUrl;
  const EditProfilePage({
    super.key,
    required this.initialName,
    required this.initialUsername,
    this.profileImageBytes,
    this.photoUrl,
  });
  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _usernameCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName);
    _usernameCtrl = TextEditingController(
      text: widget.initialUsername.startsWith('@')
          ? widget.initialUsername.substring(1)
          : widget.initialUsername,
    );
  }

  @override
  void dispose() { _nameCtrl.dispose(); _usernameCtrl.dispose(); super.dispose(); }

  Widget _editAvatar() {
    if (widget.photoUrl != null && widget.photoUrl!.isNotEmpty) {
      return CircleAvatar(
        radius: 44,
        backgroundColor: const Color(0xFFE60023),
        child: ClipOval(
          child: FirebaseStorageImage(
            url: widget.photoUrl!,
            width: 88,
            height: 88,
            fit: BoxFit.cover,
          ),
        ),
      );
    }
    if (widget.profileImageBytes != null && widget.profileImageBytes!.isNotEmpty) {
      return CircleAvatar(
        radius: 44,
        backgroundColor: const Color(0xFFE60023),
        backgroundImage: MemoryImage(widget.profileImageBytes!),
      );
    }
    return const CircleAvatar(
      radius: 44,
      backgroundColor: Color(0xFFE60023),
      child: Icon(Icons.person, size: 44, color: Colors.white),
    );
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    final raw = _usernameCtrl.text.trim();
    if (name.isEmpty || raw.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please fill in all fields')));
      return;
    }
    final username = raw.startsWith('@') ? raw : '@$raw';
    Navigator.pop(context, EditProfileResult(name: name, username: username));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        actions: [TextButton(onPressed: _save, child: const Text('Save', style: TextStyle(color: Color(0xFFE60023), fontWeight: FontWeight.bold)))],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            _editAvatar(),
            const SizedBox(height: 24),
            _field(_nameCtrl, 'Display Name', Icons.badge_outlined, isDark),
            const SizedBox(height: 14),
            _field(_usernameCtrl, 'Username', Icons.alternate_email, isDark,
                hint: 'without @'),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE60023),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Save Changes', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String label, IconData icon, bool isDark, {String? hint}) {
    return TextField(
      controller: ctrl,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: const Color(0xFFE60023)),
        filled: true,
        fillColor: isDark ? const Color(0xFF2C2C2C) : Colors.grey[100],
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE60023), width: 2),
        ),
      ),
    );
  }
}

// ─── Change Password ──────────────────────────────────────────────────────────

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});
  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  @override
  void dispose() { _currentCtrl.dispose(); _newCtrl.dispose(); _confirmCtrl.dispose(); super.dispose(); }

  Future<void> _save() async {
    final current = _currentCtrl.text;
    final newPass = _newCtrl.text;
    final confirm = _confirmCtrl.text;
    if (currentUser.value == null) return;
    if (newPass.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password must be at least 6 characters')));
      return;
    }
    if (newPass != confirm) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Passwords do not match')));
      return;
    }
    final err = await AuthService.updatePassword(
      currentPassword: current,
      newPassword: newPass,
    );
    if (!mounted) return;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Password changed successfully ✅'), backgroundColor: Color(0xFFE60023)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('Change Password')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 8),
            _passField(_currentCtrl, 'Current Password', _obscureCurrent, () => setState(() => _obscureCurrent = !_obscureCurrent), isDark),
            const SizedBox(height: 14),
            _passField(_newCtrl, 'New Password', _obscureNew, () => setState(() => _obscureNew = !_obscureNew), isDark),
            const SizedBox(height: 14),
            _passField(_confirmCtrl, 'Confirm New Password', _obscureConfirm, () => setState(() => _obscureConfirm = !_obscureConfirm), isDark),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE60023),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Update Password', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _passField(TextEditingController ctrl, String label, bool obscure, VoidCallback toggle, bool isDark) {
    return TextField(
      controller: ctrl,
      obscureText: obscure,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFFE60023)),
        suffixIcon: IconButton(
          icon: Icon(obscure ? Icons.visibility_off : Icons.visibility, size: 20),
          onPressed: toggle,
        ),
        filled: true,
        fillColor: isDark ? const Color(0xFF2C2C2C) : Colors.grey[100],
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE60023), width: 2),
        ),
      ),
    );
  }
}
