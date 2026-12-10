import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';

// Round profile picture. Shows the first letter of the name when the
// person has not added a picture.
class UserAvatar extends StatefulWidget {
  final String name;
  final String photo; // picture as base64 text, '' = no picture
  final double radius;
  final Color backgroundColor;
  final Color textColor;

  const UserAvatar({
    super.key,
    required this.name,
    this.photo = '',
    this.radius = 22,
    this.backgroundColor = AppColors.indigo,
    this.textColor = AppColors.white,
  });

  @override
  State<UserAvatar> createState() => _UserAvatarState();
}

class _UserAvatarState extends State<UserAvatar> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _decode();
  }

  @override
  void didUpdateWidget(UserAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.photo != widget.photo) _decode();
  }

  // Decode once, not on every rebuild (stops the picture from flickering)
  void _decode() {
    if (widget.photo.isEmpty) {
      _bytes = null;
      return;
    }
    try {
      _bytes = base64Decode(widget.photo);
    } catch (_) {
      _bytes = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.name.trim();
    final initial = name.isEmpty ? '?' : name[0].toUpperCase();
    final bytes = _bytes;

    return CircleAvatar(
      radius: widget.radius,
      backgroundColor: widget.backgroundColor,
      backgroundImage: bytes == null ? null : MemoryImage(bytes),
      child: bytes == null
          ? Text(
        initial,
        style: TextStyle(
          color: widget.textColor,
          fontWeight: FontWeight.bold,
          fontSize: widget.radius * 0.8,
        ),
      )
          : null,
    );
  }
}