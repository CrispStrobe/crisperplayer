import 'package:crisp_storage/crisp_storage.dart' show SmbBackend;
import 'package:flutter/material.dart';

import '../services/server/remote_client.dart'
    show appDefaultSmbBackend, libsmb2Bundled;
import '../services/server/remote_library_service.dart';
import '../services/server/sftp_reader.dart';

class ServerConnectionDialog extends StatefulWidget {
  final RemoteLibraryService service;
  const ServerConnectionDialog({super.key, required this.service});
  @override
  State<ServerConnectionDialog> createState() => _ServerConnectionDialogState();
}

class _ServerConnectionDialogState extends State<ServerConnectionDialog> {
  final _name = TextEditingController(), _url = TextEditingController();
  final _username = TextEditingController(), _secret = TextEditingController();
  final _twoFactor = TextEditingController();
  bool get _cloud => {'filen', 'internxt'}.contains(_kind);
  String _kind = 'plex';
  String? _error, _hostKey;
  bool _localHttp = false, _connecting = false, _trustHostKey = false;
  bool _requireEncryption = true;
  SmbBackend _smbBackend = appDefaultSmbBackend;
  void _clearTrust() {
    _hostKey = null;
    _trustHostKey = false;
    _error = null;
  }

  Future<void> _connect() async {
    if (_connecting) return;
    if (_kind == 'sftp' && _hostKey != null && !_trustHostKey) {
      setState(() => _error = 'Verify and trust the server key to connect.');
      return;
    }
    setState(() {
      _connecting = true;
      _error = null;
    });
    try {
      await widget.service.connect(
        name: _name.text,
        kind: _kind,
        url: _url.text,
        username: _username.text,
        secret: _secret.text,
        allowLocalHttp: _localHttp,
        requireEncryption: _requireEncryption,
        smbBackend: _kind == 'smb' ? _smbBackend : null,
        hostKey: _trustHostKey ? _hostKey : null,
        twoFactorCode: _twoFactor.text.isEmpty ? null : _twoFactor.text,
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _connecting = false;
        _error = '$error';
        if (error is SftpHostKeyException) {
          _hostKey = error.fingerprint;
          _trustHostKey = false;
        }
      });
    }
  }

  @override
  void dispose() {
    _twoFactor.dispose();
    _name.dispose();
    _url.dispose();
    _username.dispose();
    _secret.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_connecting,
    child: AlertDialog(
      title: const Text('Add server'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _kind,
                decoration: const InputDecoration(labelText: 'Source'),
                items: const [
                  DropdownMenuItem(value: 'plex', child: Text('Plex')),
                  DropdownMenuItem(
                    value: 'audiobookshelf',
                    child: Text('Audiobookshelf'),
                  ),
                  DropdownMenuItem(
                    value: 'subsonic',
                    child: Text('Navidrome / Subsonic'),
                  ),
                  DropdownMenuItem(value: 'jellyfin', child: Text('Jellyfin')),
                  DropdownMenuItem(value: 'filen', child: Text('Filen')),
                  DropdownMenuItem(value: 'internxt', child: Text('Internxt')),
                  DropdownMenuItem(
                    value: 'nextcloud',
                    child: Text('Nextcloud'),
                  ),
                  DropdownMenuItem(
                    value: 'webdav',
                    child: Text('WebDAV / NAS'),
                  ),
                  DropdownMenuItem(value: 'sftp', child: Text('SFTP / NAS')),
                  DropdownMenuItem(value: 'smb', child: Text('SMB / NAS')),
                ],
                onChanged: _connecting
                    ? null
                    : (value) => setState(() {
                        _kind = value!;
                        _clearTrust();
                      }),
              ),
              TextField(
                controller: _name,
                enabled: !_connecting,
                decoration: const InputDecoration(labelText: 'Connection name'),
              ),
              if (!_cloud)
                TextField(
                  controller: _url,
                  enabled: !_connecting,
                  autocorrect: false,
                  onChanged: (_) => setState(_clearTrust),
                  decoration: InputDecoration(
                    labelText: 'Server URL',
                    hintText: _kind == 'smb'
                        ? 'smb://nas.local/Audiobooks/'
                        : _kind == 'sftp'
                        ? 'sftp://nas.local/books/'
                        : 'https://server.example.com/',
                  ),
                ),
              if (_kind != 'plex')
                TextField(
                  controller: _username,
                  enabled: !_connecting,
                  autocorrect: false,
                  decoration: InputDecoration(
                    labelText: _kind == 'smb'
                        ? r'Username (or DOMAIN\user)'
                        : _kind == 'audiobookshelf' || _kind == 'subsonic'
                        ? 'Username (empty when using an API key)'
                        : _cloud
                        ? 'Email'
                        : 'Username',
                  ),
                ),
              TextField(
                controller: _secret,
                enabled: !_connecting,
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: _kind == 'plex'
                      ? 'X-Plex-Token'
                      : _kind == 'audiobookshelf' || _kind == 'subsonic'
                      ? 'Password, or API key'
                      : 'Password / app password',
                ),
              ),
              if (_cloud)
                TextField(
                  controller: _twoFactor,
                  enabled: !_connecting,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Two-factor code (if enabled)',
                  ),
                ),
              if (_kind == 'nextcloud')
                const Text(
                  'Use your Nextcloud account URL and an app password. The WebDAV file endpoint is added automatically.',
                ),
              if (_kind == 'smb' && libsmb2Bundled)
                DropdownButtonFormField<SmbBackend>(
                  key: const Key('smb-backend'),
                  initialValue: _smbBackend,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'SMB transport',
                    helperText:
                        'Auto uses the Rust engine and falls back to libsmb2 only '
                        'if Rust cannot load on this device.',
                    helperMaxLines: 3,
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: SmbBackend.libsmb2,
                      child: Text('libsmb2 (legacy)'),
                    ),
                    DropdownMenuItem(
                      value: SmbBackend.rust,
                      child: Text('Rust only'),
                    ),
                    DropdownMenuItem(
                      value: SmbBackend.auto,
                      child: Text('Auto (Rust, recommended)'),
                    ),
                  ],
                  onChanged: _connecting
                      ? null
                      : (v) => setState(() => _smbBackend = v!),
                ),
              if (_kind == 'smb')
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _requireEncryption,
                  onChanged: _connecting
                      ? null
                      : (v) => setState(() => _requireEncryption = v!),
                  title: const Text('Require SMB3 encryption'),
                  subtitle: const Text(
                    'Turn off only for an older NAS on a trusted network. Connections always require signing.',
                  ),
                ),
              if (_kind == 'audiobookshelf')
                const Text(
                  'Sign in as a normal Audiobookshelf user. Books download '
                  'only if the server allows downloads for this account. '
                  'The password or key stays in this device\'s secure '
                  'storage.',
                ),
              if (_kind == 'jellyfin')
                const Text(
                  'Sign in as a normal Jellyfin user to stream or download '
                  'from its book and music libraries. Downloads follow the '
                  'account\'s download permission. The password stays in '
                  'this device\'s secure storage.',
                ),
              if (_kind == 'subsonic')
                const Text(
                  'Navidrome, Gonic, Airsonic and other Subsonic-compatible '
                  'music servers. Albums download as offline music if the '
                  'account may download. The password is never sent: each '
                  'request carries a salted token.',
                ),
              if (_kind == 'plex' ||
                  _kind == 'subsonic' ||
                  _kind == 'jellyfin' ||
                  _kind == 'webdav' ||
                  _kind == 'nextcloud' ||
                  _kind == 'audiobookshelf')
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _localHttp,
                  onChanged: _connecting
                      ? null
                      : (value) => setState(() => _localHttp = value!),
                  title: const Text('Allow HTTP on the local network'),
                  subtitle: const Text(
                    'For a private IP address or .local hostname. Credentials travel without encryption.',
                  ),
                ),
              if (_kind == 'sftp' && _hostKey != null) ...[
                SelectableText('SSH host key: $_hostKey'),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _trustHostKey,
                  onChanged: _connecting
                      ? null
                      : (v) => setState(() => _trustHostKey = v!),
                  title: const Text('Trust this server key'),
                  subtitle: const Text(
                    'Compare the fingerprint with your NAS or SSH administrator.',
                  ),
                ),
              ],
              if (_kind == 'plex')
                const Text(
                  'Use a Plex music library with one album per audiobook. Enter the server address and your Plex token.',
                ),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (_connecting) const LinearProgressIndicator(),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _connecting ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _connecting ? null : _connect,
          child: const Text('Connect'),
        ),
      ],
    ),
  );
}
