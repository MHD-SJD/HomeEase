import 'dart:convert';
import 'dart:io' show File;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

ImageProvider<Object>? profileAvatarImageProvider(String? source) {
  final value = source?.trim() ?? '';
  if (value.isEmpty) return null;

  if (value.startsWith('data:image/')) {
    final separator = value.indexOf(',');
    if (separator < 0 || !value.substring(0, separator).endsWith(';base64')) {
      return null;
    }
    try {
      return MemoryImage(base64Decode(value.substring(separator + 1)));
    } on FormatException {
      return null;
    }
  }

  final uri = Uri.tryParse(value);
  if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
    return NetworkImage(value);
  }

  if (!kIsWeb) {
    final file = File(value);
    if (file.existsSync()) return FileImage(file);
  }
  return null;
}

String? profileImageMimeType(String fileName, String? mimeType) {
  const supportedTypes = {'image/jpeg', 'image/png', 'image/webp'};
  final normalizedMimeType = mimeType?.toLowerCase();
  if (normalizedMimeType != null && normalizedMimeType.startsWith('image/')) {
    return supportedTypes.contains(normalizedMimeType)
        ? normalizedMimeType
        : null;
  }

  final extension = fileName.split('.').last.toLowerCase();
  return switch (extension) {
    'jpg' || 'jpeg' => 'image/jpeg',
    'png' => 'image/png',
    'webp' => 'image/webp',
    _ => null,
  };
}

class ProfileAvatarImage extends StatelessWidget {
  const ProfileAvatarImage({
    required this.source,
    required this.size,
    required this.placeholderIcon,
    this.placeholderColor = Colors.white,
    this.placeholderIconSize,
    super.key,
  });

  final String source;
  final double size;
  final IconData placeholderIcon;
  final Color placeholderColor;
  final double? placeholderIconSize;

  @override
  Widget build(BuildContext context) {
    final imageProvider = profileAvatarImageProvider(source);
    if (imageProvider == null) {
      return Icon(
        placeholderIcon,
        color: placeholderColor,
        size: placeholderIconSize ?? size * 0.55,
      );
    }

    return Image(
      image: imageProvider,
      width: size,
      height: size,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        debugPrint('[ProfileAvatarImage] Could not render avatar: $error');
        return Icon(
          placeholderIcon,
          color: placeholderColor,
          size: placeholderIconSize ?? size * 0.55,
        );
      },
    );
  }
}
