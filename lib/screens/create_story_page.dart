import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../app_state.dart';
import '../services/story_repository.dart';

class CreateStoryPage extends StatefulWidget {
  const CreateStoryPage({super.key});

  @override
  State<CreateStoryPage> createState() => _CreateStoryPageState();
}

class _CreateStoryPageState extends State<CreateStoryPage> {
  final ImagePicker _picker = ImagePicker();
  XFile? _selected;
  Uint8List? _imageBytes;
  bool _isVideo = false;
  bool _posting = false;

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

  Future<void> _postStory() async {
    if (_selected == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an image or video first')),
      );
      return;
    }
    if (_isVideo) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Video stories to the cloud are not supported yet. Please choose a photo.'),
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
      await StoryRepository.createStory(
        userId: user.uid,
        userName: name,
        userPhotoUrl: user.photoUrl,
        imageBytes: bytes,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _posting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not post story: $e')),
      );
      return;
    }

    if (!mounted) return;
    setState(() => _posting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('Story posted! ✨'),
          backgroundColor: Color(0xFFE60023)),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Story'),
        actions: [
          if (_selected != null)
            TextButton(
              onPressed: _posting ? null : () => _postStory(),
              child: _posting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Color(0xFFE60023)))
                  : const Text('Post',
                      style: TextStyle(
                          color: Color(0xFFE60023),
                          fontWeight: FontWeight.bold,
                          fontSize: 16)),
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: _buildPreview(isDark),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.image_outlined,
                        color: Color(0xFFE60023)),
                    label: const Text('Image'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      side: const BorderSide(color: Color(0xFFE60023)),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickVideo,
                    icon: const Icon(Icons.videocam_outlined,
                        color: Color(0xFFE60023)),
                    label: const Text('Video'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      side: const BorderSide(color: Color(0xFFE60023)),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _posting ? null : _postStory,
                icon: const Icon(Icons.send),
                label: const Text('Post Story',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE60023),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreview(bool isDark) {
    if (_selected == null) {
      return Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF2C2C2C) : Colors.grey[100],
          borderRadius: BorderRadius.circular(20),
          border:
              Border.all(color: isDark ? Colors.white12 : Colors.grey[300]!),
        ),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.add_photo_alternate_outlined,
                size: 64,
                color: isDark ? Colors.white38 : Colors.grey[400]),
            const SizedBox(height: 10),
            Text('Select a photo or video',
                style: TextStyle(
                    color: isDark ? Colors.white54 : Colors.grey[500])),
          ]),
        ),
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
      return Image.memory(_imageBytes!, fit: BoxFit.contain);
    }

    if (!kIsWeb) {
      return Image.file(File(_selected!.path), fit: BoxFit.contain);
    }

    return Container(
      color: Colors.grey[300],
      child: const Center(
          child: Text('Could not load preview.', textAlign: TextAlign.center)),
    );
  }
}
