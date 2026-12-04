import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import 'local_state_store.dart';

class LocalPhotoService {
  static Future<String?> pick({
    required ImageSource source,
    required String owner,
    required String category,
    Future<XFile?> Function()? select,
  }) async {
    await LocalStateStore.instance.write('pending_photo', {
      'owner': owner,
      'category': category,
    });
    final file = select != null
        ? await select()
        : await ImagePicker().pickImage(
            source: source,
            maxWidth: 1600,
            maxHeight: 1600,
            imageQuality: 75,
          );
    if (file == null) {
      await LocalStateStore.instance.write('pending_photo', {});
      return null;
    }
    final data = await _read(file);
    await LocalStateStore.instance.write('pending_photo', {});
    return data;
  }

  static Future<String> _read(XFile file) async {
    final bytes = await file.readAsBytes();
    if (bytes.length > 4 * 1024 * 1024) {
      throw const FormatException('Choose an image smaller than 4 MB.');
    }
    final codec = await ui.instantiateImageCodec(bytes);
    codec.dispose();
    return base64Encode(bytes);
  }

  static Future<Map<String, dynamic>?> recover(String owner) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    final pending = LocalStateStore.instance.read('pending_photo');
    if (pending?['owner'] != owner) return null;
    final response = await ImagePicker().retrieveLostData();
    if (response.files?.isNotEmpty != true) return null;
    final data = await _read(response.files!.first);
    await LocalStateStore.instance.write('pending_photo', {});
    return {'category': pending!['category'], 'imageData': data};
  }
}
