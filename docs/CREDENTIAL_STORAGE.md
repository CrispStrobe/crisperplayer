# Credential storage

Server passwords, the folder-sync passphrase and other account material never
use the macOS login keychain. The app resolves one explicit backend at startup
and does not fall back to another store when it is missing, locked or
unavailable.

| Mode | Storage | Restart behavior |
| --- | --- | --- |
| System secure storage (default) | macOS data-protection keychain; iOS Keychain; Android Keystore; Windows DPAPI; Linux Secret Service | OS-managed, subject to its unlock policy |
| Selected keychain file (macOS) | Only the chosen `.keychain-db`, through `kSecMatchSearchList`/`kSecUseKeychain` | The file must remain accessible and unlocked |
| This session only | In-memory map | Credentials are discarded on exit |

Choose the mode under **Settings → Credentials → Credential storage**. The
change applies on the next start because services resolve their backend once.
Changing stores does not copy or delete the previous store's credentials;
reconnect the affected servers after restarting. The folder-sync passphrase
must be entered again in the destination store as well.

## Why the login keychain is excluded

`flutter_secure_storage` defaults to the data-protection keychain on macOS
(`MacOsOptions(usesDataProtectionKeychain: true)`). Earlier CrisperPlayer code
explicitly passed `false`, which selects the file-based login keychain and can
show an OS authorization prompt for the user's login credentials. That option
must not be reintroduced.

The system mode uses the data-protection keychain only. A build without the
required entitlement fails explicitly instead of asking for login-keychain
access. Local development and release builds select a dedicated keychain file.

## Local signed builds

`scripts/macos_local.py` signs with the `brickwright-build` keychain and sets
`CRISPERPLAYER_MACOS_KEYCHAIN` to that file for both the build and the launched
process. The environment/compiled value takes precedence over the saved
setting, so an ordinary local run cannot silently switch back to the system
store. Use:

```sh
python3 scripts/macos_local.py run
```

The native channel is implemented in `macos/Runner/MainFlutterWindow.swift` and
`macos/Runner/NamedKeychainStore.swift`. It opens only the selected file and
does not migrate items, search other keychains or change system defaults.

## Relationship to CrispCloud

CrispCloud implements the same separation in `SecureStorage` with a platform
backend, a scoped macOS custom keychain, an encrypted file vault and a
session-only backend. CrisperPlayer currently implements the platform, custom
keychain and session-only choices. An encrypted master-password vault and App
Lock are not included yet; they can be added behind the same
`CredentialStorageBackend` boundary without changing callers.
