import 'package:crisperplayer/services/server/remote_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => libsmb2Bundled = true);

  RemoteConnection smb(SmbBackend? backend) => RemoteConnection(
    id: 'nas',
    name: 'NAS',
    kind: 'smb',
    url: 'smb://nas/books',
    username: 'reader',
    secret: 'smb-password',
    smbBackend: backend,
  );

  test('builds with libsmb2 keep the saved SMB engine', () {
    libsmb2Bundled = true;
    expect(smb(null).smbBackend, appDefaultSmbBackend);
    expect(smb(SmbBackend.libsmb2).smbBackend, SmbBackend.libsmb2);
    expect(smb(SmbBackend.auto).smbBackend, SmbBackend.auto);
  });

  test('builds without libsmb2 (iOS, macOS) always use the Rust engine', () {
    libsmb2Bundled = false;
    for (final saved in [null, ...SmbBackend.values]) {
      expect(smb(saved).smbBackend, SmbBackend.rust, reason: '$saved');
    }
    // A profile restored from another device keeps no libsmb2 choice either.
    final restored = RemoteConnection.fromJson(
      smb(SmbBackend.libsmb2).toJson(credentials: true),
    );
    expect(restored.smbBackend, SmbBackend.rust);
  });

  test('other connection kinds get no SMB engine', () {
    libsmb2Bundled = false;
    final dav = RemoteConnection(
      id: 'dav',
      name: 'DAV',
      kind: 'webdav',
      url: 'https://dav.example/books',
      secret: 'pw',
    );
    expect(dav.smbBackend, isNull);
  });
}
