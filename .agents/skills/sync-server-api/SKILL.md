---
name: sync-server-api
description: Use when changing the sync wire protocol, the sync API version, pairing invite link fields, or the standalone sync server version. Explains the API line, compatibility rule, mismatch messages, wire behavior and bump steps.
---

# Sync API version

`syncApiVersion` in `packages/mangayomi_sync/lib/src/api_version.dart` (currently
`0.1.0`) is the wire version line every build speaks. It is separate from app
and server release versions:

- An app release (1.2.0, 1.3.0, ...) carries whatever API line its build
  declares. The in-app host updates with the app, so app-host and client always
  match.
- The standalone sync server is downloaded and updated separately. Rule:
  server version `0.y.x` must share major and minor with the API line
  (`0.y.z`). `apps/addons/mangayomi-sync-server/test/api_version_test.dart`
  enforces it. Bumping the API line therefore requires a server version bump in
  the addon `pubspec.yaml`, `serverVersion` in `admin.dart`, and its changelog.
- The two apps' API constants must stay identical; both read the one shared
  constant.

## Compatibility rule

- Same MAJOR.MINOR is compatible; patch differences are fine.
- Different major or minor is incompatible. Pre-1.0, MINOR is the breaking
  unit; after 1.0, MAJOR is.
- Within a line, only additive wire changes: a new row field is dropped by older
  receivers (`validation.dart` keeps only known fields), an unknown request key
  is ignored, and an unknown response key is ignored. Never remove a field or
  change a field's meaning within a line.
- A missing or unparseable version is taken as the baseline, `0.1.0`: builds
  from before versioning speak the 0.1.0 protocol and must keep working.

## Wire behavior (Dart only; Rust transport and FFI bindings are untouched)

- Sync request JSON body carries `apiVersion` (`_syncLoop` in core
  `sync_server.dart` and the connection-status check in
  `sync_connection_status_provider.dart`).
- Version probe: `{"apiVersion": "...", "since": -1}` posted on
  `/api/sync/v1`. `since: -1` is invalid for a real request, so a pre-versioning
  host rejects it with `400 {"error": "since"}` before doing anything, which the
  device reads as the baseline. New hosts answer `200 {"apiVersion": "...",
  "kind": "device" | "server"}` without calling the engine or storing anything.
- Incompatible normal request: host replies `426 {"error": "api_version",
  "apiVersion": "...", "kind": "..."}` before validation and stores nothing.
  The server log names which side is behind.
- Pairing invite link query params: `v=<apiVersion>` and `k=device|server`
  (`k` omitted for unknown). App hosts use `device`, the standalone server uses
  `server`, set in `PairingInvite` construction. Old links without them parse
  to baseline and unknown kind. The joining device checks the invite before
  touching secrets or the network and refuses incompatible invites with the
  matching message.
- `SyncTargetKind` words the message (`server`, `device`, unknown = generic).

## Where checks run and messages shown

- `checkSyncApiVersion(peerVersion)` returns `compatible`,
  `targetNeedsUpdate` (with `requiredVersion = "<ownMajor>.<ownMinor>.x"`) or
  `appNeedsUpdate`; `syncApiHostReply(json, kind: ...)` is the host decision.
- Client: `PeerSyncTransport.checkVersion()` sends the probe through the
  address fallback before any sync; `postSync` maps 426 to
  `SyncApiIncompatible`. `SyncServer.startSync` catches it and shows
  `syncApiMessage(...)` as a toast (silent syncs log it).
- `pairWithHost` returns `PeerPairingOutcome.targetNeedsUpdate` or
  `appNeedsUpdate` plus the check; both apps' `join_host.dart` show
  `syncApiMessage(l10n, apiCheck, invite.targetKind)`.
- English strings (l10n keys in core `app_en.arb`):
  - `sync_api_server_needs_update`: "The sync server needs an update to
    version {version}."
  - `sync_api_device_needs_update`: "That device needs an update to version
    {version}."
  - `sync_api_target_needs_update`: "The sync server or device needs an update
    to version {version}."
  - `sync_api_app_needs_update`: "The target server or device has a higher
    sync version than this app. Update the app to sync."

## Bumping the API line

1. Change `syncApiVersion` in the shared package.
2. Make the protocol change additive for same-line; breaking changes bump the
   minor line.
3. Bump the standalone server version to the same major.minor and update its
   record (`pubspec.yaml`, `serverVersion`, `CHANGELOG.md`).
4. Run `flutter gen-l10n` only if message keys changed.
5. Run the checks in AGENTS.md: `packages/mangayomi_sync` (`dart analyze`,
   `dart test`), core and both apps (`flutter analyze`, `flutter test`), the
   sync server addon (`dart analyze`, `dart test`), and
   `sh packages/mangayomi-core/tool/check_boundary.sh`.

## Tests that cover it

- `packages/mangayomi_sync/test/api_version_test.dart`,
  `pairing_invite_test.dart`.
- `packages/mangayomi-core/test/services/sync/peer_sync_transport_test.dart`,
  `test/services/sync_host/peer_pairing_api_test.dart`.
- `apps/addons/mangayomi-sync-server/test/sync_server_test.dart`,
  `api_version_test.dart`.
