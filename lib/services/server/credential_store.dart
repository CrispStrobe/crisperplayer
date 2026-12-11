import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../settings_service.dart';

/// Persistence choices for server and sync credentials.
///
/// No backend silently falls back to another one. In particular, the macOS
/// system backend uses the data-protection keychain and never the file-based
/// login keychain.
enum CredentialStorageMode {
  /// OS credential storage: macOS data-protection keychain, iOS Keychain,
  /// Android Keystore, Windows DPAPI and Linux Secret Service.
  system,

  /// An explicitly selected macOS keychain file. Existing credentials in the
  /// user's login keychain are neither read nor migrated.
  keychain,

  /// Credentials live only for this process and disappear on restart.
  session;

  static CredentialStorageMode parse(String? value) {
    for (final mode in values) {
      if (mode.name == value) return mode;
    }
    return CredentialStorageMode.system;
  }
}

/// Storage backend shared by the server-connection and folder-progress keys.
abstract interface class CredentialStorageBackend {
  String get description;
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// OS-managed storage. macOS uses `kSecUseDataProtectionKeychain`, so a
/// missing entitlement is an error instead of a prompt for the login keychain.
class SystemCredentialStorage implements CredentialStorageBackend {
  SystemCredentialStorage({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            mOptions: MacOsOptions(usesDataProtectionKeychain: true),
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );

  final FlutterSecureStorage _storage;

  @override
  String get description => Platform.isMacOS
      ? 'macOS data-protection keychain'
      : 'platform secure storage';

  /// A data-protection keychain without the matching entitlement must fail
  /// with an actionable message. It must never try the login keychain instead.
  Future<T> _guard<T>(Future<T> Function() operation) async {
    try {
      return await operation();
    } on PlatformException catch (error) {
      if (error.code.contains('-34018') ||
          error.message?.contains('-34018') == true) {
        throw StateError(
          'This build cannot use the macOS data-protection keychain '
          '(-34018). Choose a dedicated keychain file or session-only '
          'storage in Settings → Credentials.',
        );
      }
      rethrow;
    }
  }

  @override
  Future<String?> read(String key) => _guard(() => _storage.read(key: key));

  @override
  Future<void> write(String key, String value) =>
      _guard(() => _storage.write(key: key, value: value));

  @override
  Future<void> delete(String key) => _guard(() => _storage.delete(key: key));
}

/// Explicit macOS keychain file. Every operation names the selected file;
/// failures never redirect to the login keychain or another default store.
class NamedKeychainStorage implements CredentialStorageBackend {
  static const channelName = 'com.crispstrobe.crisperplayer/local-keychain';
  static const _defaultChannel = MethodChannel(channelName);

  NamedKeychainStorage({required this.path, MethodChannel? channel})
    : _channel = channel ?? _defaultChannel;

  final String path;
  final MethodChannel _channel;

  @override
  String get description =>
      path.trim().isEmpty ? 'No keychain file selected' : path;

  void _check() {
    if (path.trim().isEmpty) {
      throw StateError('Choose a macOS keychain file in Settings.');
    }
  }

  @override
  Future<String?> read(String key) {
    _check();
    return _channel.invokeMethod<String>('read', {
      'keychain': path,
      'key': key,
    });
  }

  @override
  Future<void> write(String key, String value) {
    _check();
    return _channel.invokeMethod<void>('write', {
      'keychain': path,
      'key': key,
      'value': value,
    });
  }

  @override
  Future<void> delete(String key) {
    _check();
    return _channel.invokeMethod<void>('delete', {
      'keychain': path,
      'key': key,
    });
  }
}

/// Session-only storage for an explicit choice or a test harness.
class MemoryCredentialStorage implements CredentialStorageBackend {
  final Map<String, String> _values = {};

  @override
  String get description => 'This session only';

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }
}

/// Resolves the configured backend. The environment/compiled keychain path
/// wins for local signed builds; otherwise the saved setting applies.
class CredentialStorageConfig {
  static const environmentKey = 'CRISPERPLAYER_MACOS_KEYCHAIN';
  static const compiledKeychain = String.fromEnvironment(environmentKey);

  static String? environmentKeychain() {
    if (!Platform.isMacOS) return null;
    final value = Platform.environment[environmentKey] ?? compiledKeychain;
    return value.trim().isEmpty ? null : value.trim();
  }

  static CredentialStorageBackend fromSettings(SettingsService settings) =>
      backendFor(
        mode: CredentialStorageMode.parse(settings.credentialStorageMode),
        keychainPath: settings.credentialKeychainPath,
      );

  static CredentialStorageBackend backendFor({
    required CredentialStorageMode mode,
    String? keychainPath,
    String? environmentKeychain,
  }) {
    final explicitPath = (environmentKeychain ?? environmentKeychainPath())
        ?.trim();
    if (explicitPath != null && explicitPath.isNotEmpty) {
      return NamedKeychainStorage(path: explicitPath);
    }
    return switch (mode) {
      CredentialStorageMode.system => SystemCredentialStorage(),
      CredentialStorageMode.keychain => NamedKeychainStorage(
        path: keychainPath?.trim() ?? '',
      ),
      CredentialStorageMode.session => MemoryCredentialStorage(),
    };
  }

  static String? environmentKeychainPath() => environmentKeychain();
}

abstract interface class ServerCredentialStore {
  Future<String?> read();
  Future<void> write(String value);
  Future<void> delete();
}

/// One credential key on a shared backend. Constructing the store does not
/// touch the OS store; a missing or locked store fails on first use.
class KeychainCredentialStore implements ServerCredentialStore {
  final String key;
  final CredentialStorageBackend backend;

  KeychainCredentialStore({
    this.key = 'crisperplayer.remote.connections',
    String? macosKeychain,
    CredentialStorageBackend? backend,
  }) : backend =
           backend ??
           CredentialStorageConfig.backendFor(
             mode: macosKeychain == null
                 ? CredentialStorageMode.system
                 : CredentialStorageMode.keychain,
             keychainPath: macosKeychain,
             environmentKeychain: macosKeychain == null
                 ? CredentialStorageConfig.environmentKeychain()
                 : '',
           );

  @override
  Future<String?> read() => backend.read(key);

  @override
  Future<void> write(String value) => backend.write(key, value);

  @override
  Future<void> delete() => backend.delete(key);
}
