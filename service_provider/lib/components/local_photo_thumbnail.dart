import 'dart:convert';

import 'package:flutter/material.dart';

class LocalPhotoThumbnail extends StatelessWidget {
  final String value;
  const LocalPhotoThumbnail({super.key, required this.value});
  @override
  Widget build(BuildContext context) {
    if (!value.startsWith('data:image/')) {
      return const Center(child: Icon(Icons.image_outlined));
    }
    final bytes = base64Decode(value.substring(value.indexOf(',') + 1));
    return GestureDetector(
      onTap: () => showDialog(
        context: context,
        builder: (ctx) => Dialog(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: InteractiveViewer(
                  child: Image.memory(bytes, fit: BoxFit.contain),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
      child: Image.memory(
        bytes,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
      ),
    );
  }
}
