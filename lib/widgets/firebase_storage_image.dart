import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint, kDebugMode, kIsWeb;
import 'package:flutter/material.dart';

import '../services/storage_ref_from_url.dart';

/// True for typical Firebase Storage HTTPS download URLs.
bool isFirebaseStorageDownloadUrl(String url) {
  final u = url.toLowerCase();
  return u.contains('firebasestorage.googleapis.com') ||
      (u.contains('googleapis.com') && u.contains('firebasestorage'));
}

/// For Firebase Storage HTTPS URLs, loading bytes with the SDK avoids broken
/// images (e.g. web CORS, or flaky [Image.network] on some devices).
class FirebaseStorageImage extends StatefulWidget {
  final String url;
  final BoxFit fit;
  final double? width;
  final double? height;

  const FirebaseStorageImage({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
  });

  @override
  State<FirebaseStorageImage> createState() => _FirebaseStorageImageState();
}

class _FirebaseStorageImageState extends State<FirebaseStorageImage> {
  Uint8List? _bytes;
  bool _sdkLoading = false;
  String? _sdkErrorText;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb && isFirebaseStorageDownloadUrl(widget.url)) {
      _sdkLoading = true;
    }
    _maybeLoadWithSdk();
  }

  @override
  void didUpdateWidget(FirebaseStorageImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.url != widget.url) {
      _bytes = null;
      _sdkLoading = !kIsWeb && isFirebaseStorageDownloadUrl(widget.url);
      _maybeLoadWithSdk();
    }
  }

  Future<void> _maybeLoadWithSdk() async {
    final url = widget.url;
    if (url.isEmpty) return;

    // Flutter web firebase_storage getData() can throw JS cast errors.
    // So we only use SDK-byte loading on mobile, and Image.network on web.
    if (kIsWeb || !isFirebaseStorageDownloadUrl(url)) {
      return;
    }

    setState(() {
      _sdkLoading = true;
      _bytes = null;
      _sdkErrorText = null;
    });

    try {
      final ref = storageRefFromDownloadUrl(url);
      if (ref == null) {
        if (kDebugMode) {
          debugPrint('FirebaseStorageImage: could not parse Storage URL');
        }
        if (!mounted) return;
        setState(() => _sdkLoading = false);
        return;
      }
      // No max-size limit: some images can be larger than a small default.
      final data = await ref.getData();
      if (!mounted) return;
      if (data == null || data.isEmpty) {
        if (kDebugMode) {
          debugPrint('FirebaseStorageImage: getData returned empty');
        }
        setState(() => _sdkLoading = false);
        return;
      }
      setState(() {
        _bytes = data;
        _sdkLoading = false;
      });
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('FirebaseStorageImage: $e\n$st');
      }
      if (!mounted) return;
      setState(() {
        _sdkLoading = false;
        _sdkErrorText = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.url;
    if (url.isEmpty) {
      return _placeholder();
    }

    if (_bytes != null) {
      // Fast path when SDK download succeeds.
      return Image.memory(
        _bytes!,
        fit: widget.fit,
        width: widget.width,
        height: widget.height,
        gaplessPlayback: true,
      );
    }

    if (isFirebaseStorageDownloadUrl(url)) {
      if (_sdkLoading) {
        return SizedBox(
          width: widget.width,
          height: widget.height,
          child: const Center(
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Color(0xFFE60023),
            ),
          ),
        );
      }
      // SDK failed — fall through to Image.network as a second attempt.
    }

    return Image.network(
      url,
      fit: widget.fit,
      width: widget.width,
      height: widget.height,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Center(
          child: CircularProgressIndicator(
            color: const Color(0xFFE60023),
            value: progress.expectedTotalBytes != null
                ? progress.cumulativeBytesLoaded / progress.expectedTotalBytes!
                : null,
          ),
        );
      },
      errorBuilder: (context, error, stack) {
        final errText = error?.toString();
        if (kDebugMode) {
          // Keeps diagnosis simple for CORS/permission/not-found issues.
          debugPrint('FirebaseStorageImage network error for URL: $url\nerror=$errText\n$stack');
        }
        return _placeholder(
          (errText != null && errText.isNotEmpty) ? errText : _sdkErrorText,
        );
      },
    );
  }

  Widget _placeholder([String? errorText]) => Tooltip(
        message: errorText == null || errorText.isEmpty
            ? 'Image failed to load from Firebase Storage.'
            : 'Image failed: $errorText',
        child: Container(
          color: Colors.grey[300],
          child: Center(
            child: const Icon(Icons.image_not_supported,
                size: 48, color: Colors.grey),
          ),
        ),
      );
}
