import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../app_state.dart';
import '../services/post_repository.dart';

class CreatePostPage extends StatefulWidget {
  const CreatePostPage({super.key});

  @override
  State<CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends State<CreatePostPage> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _captionCtrl = TextEditingController();
  XFile? _selected;
  Uint8List? _imageBytes;
  bool _isVideo = false;
  bool _posting = false;

  @override
  void dispose() {
    _captionCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final file = await _picker.pickImage(
        source: ImageSource.gallery, imageQuality: 85);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() {
      _selected = file;
      _imageBytes = bytes;
      _isVideo = false;
    });
  }

  Future<void> _pickVideo() async {
    final file = await _picker.pickVideo(source: ImageSource.gallery);
    if (file == null) return;
    setState(() {
      _selected = file;
      _imageBytes = null;
      _isVideo = true;
    });
  }

  Future<void> _post() async {
    if (_selected == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please select a photo or video first')),
      );
      return;
    }
    if (_isVideo) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Video posts to the cloud are not supported yet. Please choose a photo.'),
        ),
      );
      return;
    }
    final user = currentUser.value;
    if (user == null) return;

    Uint8List? bytes = _imageBytes;
    if (bytes == null || bytes.isEmpty) {
      bytes = await _selected!.readAsBytes();
    }

    setState(() => _posting = true);
    try {
      final name = user.displayName.trim().isNotEmpty
          ? user.displayName.trim()
          : (user.username.trim().isNotEmpty ? user.username.trim() : 'User');
      await PostRepository.createPost(
        authorId: user.uid,
        authorName: name,
        authorPhotoUrl: user.photoUrl,
        caption:
            _captionCtrl.text.trim().isEmpty ? '✨' : _captionCtrl.text.trim(),
        imageBytes: bytes,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _posting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not post: $e')),
      );
      return;
    }

    if (!mounted) return;
    setState(() => _posting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('Post shared! 🎉'),
          backgroundColor: Color(0xFFE60023)),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('New Post'),
        actions: [
          TextButton(
            onPressed: _posting ? null : _post,
            child: _posting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Color(0xFFE60023)))
                : const Text('Share',
                    style: TextStyle(
                        color: Color(0xFFE60023),
                        fontWeight: FontWeight.bold,
                        fontSize: 16)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 300,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF2C2C2C)
                      : Colors.grey[100],
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color:
                          isDark ? Colors.white12 : Colors.grey[300]!),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: _buildPreview(isDark),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.photo_library,
                        color: Color(0xFFE60023), size: 18),
                    label: const Text('Photo'),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFE60023)),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickVideo,
                    icon: const Icon(Icons.videocam,
                        color: Color(0xFFE60023), size: 18),
                    label: const Text('Video'),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFE60023)),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _captionCtrl,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: 'Write a caption...',
                filled: true,
                fillColor:
                    isDark ? const Color(0xFF2C2C2C) : Colors.grey[100],
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(
                      color: Color(0xFFE60023), width: 2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _posting ? null : _post,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE60023),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: _posting
                    ? const CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2)
                    : const Text('Share Post',
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreview(bool isDark) {
    if (_selected == null) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.add_photo_alternate,
              size: 64,
              color: isDark ? Colors.white38 : Colors.grey[400]),
          const SizedBox(height: 8),
          Text('Tap to add photo',
              style: TextStyle(
                  color: isDark ? Colors.white54 : Colors.grey[500])),
        ]),
      );
    }

    if (_isVideo) {
      return Container(
        color: Colors.black,
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.videocam, color: Colors.white, size: 60),
            const SizedBox(height: 8),
            Text(_selected!.name,
                style: const TextStyle(color: Colors.white70),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ]),
        ),
      );
    }

    if (_imageBytes != null && _imageBytes!.isNotEmpty) {
      return Image.memory(_imageBytes!,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity);
    }

    if (!kIsWeb) {
      return Image.file(File(_selected!.path),
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity);
    }

    return Container(
      color: Colors.grey[300],
      child: const Center(
          child: Text('Could not load preview.',
              textAlign: TextAlign.center)),
    );
  }
}
