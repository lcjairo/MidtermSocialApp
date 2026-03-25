import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';

/// Resolves a [Reference] from a Firebase Storage HTTPS download URL.
/// Tries [Reference.refFromURL] first, then parses `/v0/b/{bucket}/o/{path}`.
Reference? storageRefFromDownloadUrl(String url) {
  if (url.isEmpty) return null;
  try {
    return FirebaseStorage.instance.refFromURL(url);
  } catch (_) {
    // refFromURL can fail for unusual encodings or bucket aliases — parse manually.
  }

  final uri = Uri.tryParse(url);
  if (uri == null) return null;
  if (!uri.host.toLowerCase().contains('firebasestorage.googleapis.com')) {
    return null;
  }

  final parts = uri.pathSegments;
  if (parts.length < 5 ||
      parts[0] != 'v0' ||
      parts[1] != 'b' ||
      parts[3] != 'o') {
    return null;
  }

  final bucketId = parts[2];
  final encodedObject = parts.sublist(4).join('/');
  final objectPath = Uri.decodeComponent(encodedObject);

  // Use the bucket id from the URL so we don't depend on
  // `firebase_options.dart` matching the exact bucket string in older URLs.
  try {
    return FirebaseStorage.instanceFor(
      app: Firebase.app(),
      bucket: 'gs://$bucketId',
    ).ref(objectPath);
  } catch (_) {
    // Fallback to the default bucket.
    try {
      return FirebaseStorage.instance.ref(objectPath);
    } catch (_) {
      return null;
    }
  }
}
