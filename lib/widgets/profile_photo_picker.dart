import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/constants/app_colors.dart';
import 'user_avatar.dart';

// Big profile picture with a camera badge. Tap it to add, change or remove
// the picture. Used on the doctor and patient Profile tabs.
class ProfilePhotoPicker extends StatefulWidget {
  final String name;
  final String photo;
  final Future<void> Function(Uint8List bytes) onSave;
  final Future<void> Function() onRemove;

  const ProfilePhotoPicker({
    super.key,
    required this.name,
    required this.photo,
    required this.onSave,
    required this.onRemove,
  });

  @override
  State<ProfilePhotoPicker> createState() => _ProfilePhotoPickerState();
}

class _ProfilePhotoPickerState extends State<ProfilePhotoPicker> {
  static const int _maxBytes = 400 * 1000;

  final _picker = ImagePicker();
  bool _busy = false;

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), backgroundColor: AppColors.red),
    );
  }

  Future<void> _pick(ImageSource source) async {
    // The picture is shrunk to 400 x 400 so it stays small
    final file = await _picker.pickImage(
      source: source,
      maxWidth: 400,
      maxHeight: 400,
      imageQuality: 70,
    );
    if (file == null) return;

    final bytes = await file.readAsBytes();
    if (bytes.length > _maxBytes) {
      _message('That picture is too large. Please choose another one.');
      return;
    }

    setState(() => _busy = true);
    try {
      await widget.onSave(bytes);
    } catch (_) {
      _message('Could not save the picture. Please try again.');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _remove() async {
    setState(() => _busy = true);
    try {
      await widget.onRemove();
    } catch (_) {
      _message('Could not remove the picture. Please try again.');
    }
    if (mounted) setState(() => _busy = false);
  }

  void _openSheet() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        Widget action(
            IconData icon,
            String label,
            VoidCallback onTap, {
              Color color = AppColors.indigo,
            }) {
          return ListTile(
            leading: Icon(icon, color: color),
            title: Text(label),
            onTap: () {
              Navigator.pop(ctx);
              onTap();
            },
          );
        }

        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              action(
                Icons.photo_camera_outlined,
                'Take a photo',
                    () => _pick(ImageSource.camera),
              ),
              action(
                Icons.photo_library_outlined,
                'Choose from gallery',
                    () => _pick(ImageSource.gallery),
              ),
              if (widget.photo.isNotEmpty)
                action(
                  Icons.delete_outline,
                  'Remove picture',
                  _remove,
                  color: AppColors.red,
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: _busy ? null : _openSheet,
          child: Stack(
            alignment: Alignment.center,
            children: [
              UserAvatar(name: widget.name, photo: widget.photo, radius: 52),
              if (_busy) const CircularProgressIndicator(),
              const Positioned(
                right: 0,
                bottom: 0,
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: AppColors.red,
                  child: Icon(
                    Icons.camera_alt,
                    size: 16,
                    color: AppColors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          widget.photo.isEmpty
              ? 'Add a profile picture (optional)'
              : 'Tap to change your picture',
          style: const TextStyle(fontSize: 12, color: AppColors.greyText),
        ),
      ],
    );
  }
}