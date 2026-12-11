import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../services/server/credential_store.dart';
import '../services/settings_service.dart';

/// Lets the owner choose where server passwords and the folder-sync passphrase
/// live. The choice applies on the next start because services resolve their
/// backend once during startup.
Future<void> showCredentialStorageSheet(
  BuildContext context,
  SettingsService settings,
) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  builder: (_) => _CredentialStorageSheet(settings: settings),
);

class _CredentialStorageSheet extends StatefulWidget {
  final SettingsService settings;
  const _CredentialStorageSheet({required this.settings});

  @override
  State<_CredentialStorageSheet> createState() =>
      _CredentialStorageSheetState();
}

class _CredentialStorageSheetState extends State<_CredentialStorageSheet> {
  late CredentialStorageMode _mode;
  late final TextEditingController _path;
  String? _error;

  bool get _isMacOS => !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

  String? get _environmentOverride =>
      CredentialStorageConfig.environmentKeychain();

  @override
  void initState() {
    super.initState();
    _mode = CredentialStorageMode.parse(widget.settings.credentialStorageMode);
    _path = TextEditingController(text: widget.settings.credentialKeychainPath);
  }

  @override
  void dispose() {
    _path.dispose();
    super.dispose();
  }

  Future<void> _choose() async {
    final picked = await FilePicker.pickFile();
    final path = picked?.path;
    if (path == null || !mounted) return;
    setState(() {
      _path.text = path;
      _mode = CredentialStorageMode.keychain;
      _error = null;
    });
  }

  void _save() {
    if (_mode == CredentialStorageMode.keychain) {
      if (!_isMacOS) {
        setState(() => _error = 'Keychain files are available on macOS only.');
        return;
      }
      if (_path.text.trim().isEmpty) {
        setState(() => _error = 'Choose a keychain file first.');
        return;
      }
    }
    final messenger = ScaffoldMessenger.of(context);
    widget.settings.credentialStorageMode = _mode.name;
    widget.settings.credentialKeychainPath = _path.text;
    Navigator.pop(context);
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Credential storage changes apply after restart.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final override = _environmentOverride;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Credential storage',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Server passwords and the folder-sync passphrase use this '
                'store. Changing it does not copy existing credentials.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              RadioGroup<CredentialStorageMode>(
                groupValue: _mode,
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _mode = value;
                      _error = null;
                    });
                  }
                },
                child: Column(
                  children: [
                    const RadioListTile<CredentialStorageMode>(
                      contentPadding: EdgeInsets.zero,
                      value: CredentialStorageMode.system,
                      title: Text('System secure storage'),
                      subtitle: Text(
                        'macOS data-protection keychain, iOS Keychain, Android '
                        'Keystore, Windows DPAPI or Linux Secret Service. '
                        'Never the macOS login keychain.',
                      ),
                    ),
                    if (_isMacOS)
                      const RadioListTile<CredentialStorageMode>(
                        contentPadding: EdgeInsets.zero,
                        value: CredentialStorageMode.keychain,
                        title: Text('Selected keychain file'),
                        subtitle: Text(
                          'Use a dedicated keychain such as brickwright-build. '
                          'No fallback to another keychain.',
                        ),
                      ),
                    const RadioListTile<CredentialStorageMode>(
                      contentPadding: EdgeInsets.zero,
                      value: CredentialStorageMode.session,
                      title: Text('This session only'),
                      subtitle: Text(
                        'Nothing survives restart. Reconnect servers each time.',
                      ),
                    ),
                  ],
                ),
              ),
              if (_mode == CredentialStorageMode.keychain) ...[
                const SizedBox(height: 8),
                TextField(
                  key: const ValueKey('credential-keychain-path'),
                  controller: _path,
                  decoration: const InputDecoration(
                    labelText: 'Keychain file',
                    hintText:
                        '/Users/name/Library/Keychains/example.keychain-db',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _choose,
                  icon: const Icon(Icons.folder_open),
                  label: const Text('Choose keychain file'),
                ),
              ],
              if (override != null) ...[
                const SizedBox(height: 12),
                Card(
                  color: theme.colorScheme.secondaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      'This build sets CRISPERPLAYER_MACOS_KEYCHAIN. '
                      'It uses $override regardless of the saved choice.',
                      style: TextStyle(
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const Spacer(),
                  FilledButton(onPressed: _save, child: const Text('Save')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
