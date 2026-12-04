import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:sembast/sembast.dart';

import 'storage/database_stub.dart'
    if (dart.library.io) 'storage/database_io.dart'
    if (dart.library.js_interop) 'storage/database_web.dart';

List<Map<String, dynamic>> jsonRows(Object? value) => value is List
    ? value.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : [];

/// Offline frontend state, stored in IndexedDB on web and a local device file.
class LocalStateStore {
  static final instance = LocalStateStore();
  final error = ValueNotifier<String?>(null);
  final _records = stringMapStoreFactory.store('state');
  Database? _db;
  final Map<String, Map<String, dynamic>> _cache = {};
  final Map<String, Map<String, dynamic>> _dirty = {};
  Future<void> _pending = Future.value();
  bool get isReady => _db != null;

  Future<void> initialize({Database? database}) async {
    try {
      _db = database ?? await openProviderDatabase();
      final records = await _records.find(_db!);
      for (final record in records) {
        _cache[record.key] = record.value;
      }
    } catch (_) {
      _db = null;
      error.value = 'Local data could not be opened. Restart the app to retry; changes cannot be saved yet.';
    }
  }

  Map<String, dynamic>? read(String key) => _cache[key];

  Future<void> write(String key, Map<String, dynamic> value) {
    if (_db == null) {
      return Future.value(); // Unit tests do not initialize storage.
    }
    final copy = jsonDecode(jsonEncode(value)) as Map<String, dynamic>;
    _cache[key] = copy;
    _dirty[key] = copy;
    _pending = _pending.then((_) async {
      try {
        for (final entry in Map.of(_dirty).entries) {
          await _records.record(entry.key).put(_db!, entry.value);
          if (identical(_dirty[entry.key], entry.value)) {
            _dirty.remove(entry.key);
          }
        }
        error.value = null;
      } catch (_) {
        error.value = 'Changes could not be saved on this device. Free storage and retry.';
      }
    });
    return _pending;
  }

  Future<void> flush() => _pending;
}
