import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/owner_session.dart';

abstract interface class OwnerSessionStore {
  Future<OwnerSession?> read();
  Future<void> write(OwnerSession session);
  Future<void> clear();
}

class SecureOwnerSessionStore implements OwnerSessionStore {
  SecureOwnerSessionStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _sessionKey = 'dinibee_owner_session_v1';
  final FlutterSecureStorage _storage;

  @override
  Future<OwnerSession?> read() async {
    try {
      final value = await _storage.read(key: _sessionKey);
      if (value == null || value.isEmpty) return null;
      final decoded = jsonDecode(value);
      if (decoded is! Map) return null;
      return OwnerSession.fromStorageJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(OwnerSession session) async {
    try {
      await _storage.write(
        key: _sessionKey,
        value: jsonEncode(session.toStorageJson()),
      );
    } catch (_) {}
  }

  @override
  Future<void> clear() async {
    try {
      await _storage.delete(key: _sessionKey);
    } catch (_) {}
  }
}

class MemoryOwnerSessionStore implements OwnerSessionStore {
  MemoryOwnerSessionStore([this.session]);

  OwnerSession? session;

  @override
  Future<OwnerSession?> read() async => session;

  @override
  Future<void> write(OwnerSession value) async {
    session = value;
  }

  @override
  Future<void> clear() async {
    session = null;
  }
}
