import 'package:cloud_firestore/cloud_firestore.dart';

/// Caches Firestore `users/{uid}` so feed can show names/photos for other users.
class UserProfileCache {
  UserProfileCache._();
  static final Map<String, Map<String, dynamic>?> _cache = {};

  static Future<Map<String, dynamic>?> get(String uid) async {
    if (uid.isEmpty) return null;
    if (_cache.containsKey(uid)) return _cache[uid];
    try {
      final doc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final data = doc.exists ? doc.data() : null;
      _cache[uid] = data;
      return data;
    } catch (_) {
      // Do not cache failures — transient errors would stick forever.
      return null;
    }
  }

  /// Prefer [displayName], then [username] (e.g. @handle).
  static String? pickDisplayLabel(Map<String, dynamic>? p) {
    if (p == null) return null;
    final dn = (p['displayName'] as String?)?.trim();
    if (dn != null && dn.isNotEmpty) return dn;
    final un = (p['username'] as String?)?.trim();
    if (un != null && un.isNotEmpty) return un;
    return null;
  }

  static String? pickPhotoUrl(Map<String, dynamic>? p) {
    if (p == null) return null;
    final u = (p['photoUrl'] as String?)?.trim();
    if (u != null && u.isNotEmpty) return u;
    return null;
  }

  static void clear() => _cache.clear();
}
