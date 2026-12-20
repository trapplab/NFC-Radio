# Nearby Share ("Local Connect") – Implementation Plan

> **Status: phases 1 and 2 implemented.** Deviations from the plan below:
> - LAN discovery uses a small UDP query/answer protocol (multicast `224.0.0.169` + broadcast, port
>   41717, `lib/share/discovery/lan_discovery.dart`) instead of mDNS/`bonsoir` – no extra dependency,
>   works on Linux too.
> - The TLS certificate is built with `pointycastle` (EC P-256, `lib/share/share_identity.dart`)
>   and stored in its own Hive box `nearby_share` (not `settings`, so it never ends up in a backup).
> - Verification code: 6 digits; the sender commits to its nonce before it learns the receiver's
>   nonce. The receiver accepts at most one connection per second and hides itself after 10
>   connections that closed before an offer reached the user, so the code cannot be brute-forced.
> - The identity box is excluded from Android Auto Backup and device transfer
>   (`res/xml/backup_rules.xml`, `res/xml/data_extraction_rules.xml`).
> - Received ZIPs must contain uncompressed entries only and may not extract to more than their
>   own size (`importBackup(maxExtractedBytes: ...)`); frames are limited to 256 KB.
> - The "Send" entry is in the drawer and in the folder actions; single songs are picked in the send
>   screen's folder tree (no extra entry in the song dialog).
> - Not yet done: tests on real devices (phase 0 spike), release/version bump, store metadata.

Share folders or single songs (audio files, sub-folders, connected NFC tags and all folder settings)
with another NFC Radio device nearby, similar to AirDrop / Quick Share:

1. The receiver makes itself **visible** ("Receive" screen).
2. The sender **selects folders and/or single songs**, **scans** for nearby devices and picks one.
3. The receiver sees an **offer** (sender name, content, size, tag count), chooses where flat content
   goes (new folder or **merge into an existing folder**) and must **accept or decline**.
4. On accept, data is transferred over **the same Wi-Fi** or, without a shared network, over
   **Wi-Fi Direct**, with progress on both sides, and is then imported into the receiver's library.

### Decisions (confirmed)

| Topic | Decision |
|---|---|
| Connectivity | Two transports: **same Wi-Fi (LAN)** and **Wi-Fi Direct** (no router needed). Hotspot and Bluetooth are out of scope |
| Premium | **Not a premium feature** – sending and receiving are free in all flavors. On Google Play the existing **free folder/song limits** (`FreeLimits`: 2 folders, 6 songs per folder) apply to what a free user *receives* |
| NFC tag conflicts | Receiver **keeps its own tag connection**; the sender's connection is **discarded** if the tag is already used on the receiving device (song/folder is still imported, just without tag) |
| Shared data | Audio files, sub-folders, **connected NFC tags** (folder + song level) and **all folder/song settings**. **No app-wide settings** (theme, sleep timer, lockscreen, kiosk, …) and no tutorial flags |
| Merge | Flat shares (single songs, or one folder without sub-folders) can be added to an **existing folder** on the receiver |
| Google Play Services | Not used (F-Droid compliant) – only Dart sockets and plain Android `WifiP2pManager` |

#### What exactly is transferred

| Model | Shared | Reset / not shared |
|---|---|---|
| `Folder` (`lib/storage/folder.dart`) | `name`, `songIds` order, `parentFolderId` (sub-folder tree), `connectedNfcUuid`, `nfcTagModeName` (+ legacy `nfcSkipsToNext`), `isShuffleEnabled`, `isLoopPlaylistEnabled` | `id`/`position` remapped on import; `isExpanded` → `false`; playback state `lastPlayedSongIndex`, `lastPlayedPositionMs` → `null` |
| `Song` (`lib/storage/song.dart`) | `title`, audio file, `connectedNfcUuid`, `isLoopEnabled`, `rememberPosition` | `savedPositionMs` → `null`; `id`/`filePath` set by import |
| `NFCMusicMapping` | rebuilt from songs on import (existing behaviour) | – |
| Settings / tutorial / premium boxes | – | never shared |

When merging into an existing folder, the **target folder keeps all its own settings and its tag**;
the sender's folder-level data (name, tag, tag mode, shuffle, loop) is discarded, only the songs
(with their song-level settings and tags, subject to the tag rule) are added.

---

## 1. Architecture overview

```
┌───────────── Dart (lib/share/) ───────────────┐
│ NearbyShareService (ChangeNotifier)           │
│   ├─ BackupService (ZIP build / import/merge) │
│   ├─ ShareSession (framed protocol over TLS)  │
│   ├─ DeviceRegistry (merges discovery results)│
│   └─ links: LanLink | WifiDirectLink          │
└───────────────────────────────────────────────┘
┌──────── Kotlin (android/.../nearby/) ─────────┐
│ NearbyPlugin   (method + event channel)       │
│ WifiDirect     (group, service discovery,     │
│                 connect, teardown)            │
└───────────────────────────────────────────────┘
```

Both transports end up as a **plain TCP connection to an IP address**, so the same TLS-encrypted,
framed protocol runs over both and Dart owns all networking. The native part only creates the
Wi-Fi Direct link and reports peers; no data passes through Kotlin.

### 1.1 Discovery and connection

| | Same Wi-Fi (LAN) | Wi-Fi Direct |
|---|---|---|
| Discovery | mDNS / DNS-SD `_nfcradio._tcp` via `bonsoir` | Wi-Fi P2P DNS-SD service discovery (`WifiP2pDnsSdServiceInfo`, `discoverServices`) |
| Advertised data (TXT) | `v`, `id`, `alias`, `fp`, `app`, `port` | same + `net` (group name) and `pass` (group passphrase) |
| Receiver side | `SecureServerSocket` on a random port, mDNS registration | Creates a P2P group as group owner with random name/passphrase (`WifiP2pConfig.Builder`, API 29+) while the Receive screen is open; same `SecureServerSocket` |
| Sender side | `SecureSocket.connect(host, port)` | `WifiP2pManager.connect(WifiP2pConfig.Builder().setNetworkName().setPassphrase())` – no system dialog – then `SecureSocket.connect('192.168.49.1', port)` |
| Android version | all | **Android 13+ (API 33)** on both devices (no location permission, see 3.4); older devices show "Wi-Fi Direct not supported, use the same Wi-Fi" |
| Speed | 10–50 MB/s | 5–30 MB/s |

**Link choice** is made by the sender when the user taps a device: if the device was seen via mDNS → LAN,
otherwise → Wi-Fi Direct. No link upgrade/fallback negotiation is needed. If a LAN connection fails
and the device was also seen via Wi-Fi Direct, the sender retries once over Wi-Fi Direct.

`DeviceRegistry` merges results by device `id`: one entry per device, with a small icon for how it was
found (Wi-Fi / Wi-Fi Direct).

The group passphrase is visible to anyone nearby doing P2P discovery. That is acceptable because the
group only provides a link: all data is protected by TLS with pinning, nothing is transferred without
the receiver's explicit accept, and the group is removed when the Receive screen closes.

### 1.2 Payload: reuse the existing backup format

`lib/services/backup_service.dart` already does most of the work:
- `createBackupFile(folderIds: ...)` builds a ZIP (`backup.json` + `audio/<songId>/<file>`) with songs,
  folders incl. sub-folders, NFC connections (`Song.connectedNfcUuid`, `Folder.connectedNfcUuid`,
  `nfcTagModeName`) and mappings.
- `importBackup(zipPath, limits: ...)` merges safely: ID remapping, untrusted-path checks, settings
  whitelist/type checks, snapshot + rollback, `ImportLimits` for free Play users.
- **Tag rule is already implemented** in `_prepareMerge` (`backup_service.dart:457-527`): every tag
  used anywhere on the receiver (folders, songs, mappings) is removed from the imported song/folder and
  counted in `unlinkedTags`. Only the count needs to be shown in the UI.

A share is "**a partial backup sent over a nearby link and imported on accept**".

**Single songs:** songs selected without their whole folder are packaged into one **virtual folder**
in the share ZIP (named after the source folder, or "Shared songs" if they come from several folders;
no tag, default folder settings). This keeps the format unchanged: every share is a list of folders.

**Mergeable share** = exactly one root folder and no sub-folders. Only then does the receiver get the
"Add to existing folder" option.

### 1.3 Security

- **TLS with certificate pinning**: each install generates a self-signed key/cert once
  (Hive box `settings`, keys `share_identity_*`, excluded from backups). The fingerprint is advertised
  in the TXT record; the sender pins it (`SecureSocket.connect(onBadCertificate: fp == expected)`).
- **Verification code** on both screens (4 digits from both fingerprints + session id) to spot MITM.
- Receiver visible **only while the Receive screen is open** (auto-off after 5 min idle); mDNS
  registration, P2P service and P2P group are removed with it.
- Wi-Fi Direct group name/passphrase are random per Receive-screen session.
- One active session; further offers → `busy`. Rate-limit offers.
- Enforce announced size, verify SHA-256, check free disk space before accepting, max share size (e.g. 2 GB).
- ZIP is untrusted → existing `importBackup` validation (covered by `test/backup_service_test.dart`).
  `settings`/`tutorial` keys in a share are ignored even if present.

---

## 2. Protocol (NRSP v1 – "NFC Radio Share Protocol")

One TLS stream per transfer, length-prefixed frames: `u32 length | u8 type | payload`.
JSON payloads for control frames, raw bytes for data frames.

| Frame | Direction | Payload |
|---|---|---|
| `HELLO` | both | `{v, id, alias, app}` – version check, "please update" on mismatch |
| `OFFER` | S→R | `{sessionId, folders:[{name, songCount, subfolderCount, hasTag}], songCount, tagCount, totalBytes, sha256, mergeable}` |
| `ACCEPT` / `DECLINE` | R→S | User decision; offer times out after 60 s |
| `DATA` | S→R | chunk (64 KB) |
| `ACK` | R→S | `{received}` – periodic, drives progress on the sender |
| `DONE` | S→R | `{sha256}` |
| `RESULT` | R→S | `{foldersImported, songsImported, mergedInto?, duplicatesSkipped, tagsDiscarded, cutByLimits:{folders, songs}}` |
| `CANCEL` / `ERROR` | both | `{reason}` |
| `PING` | both | keep-alive every 5 s |

The receiver's merge target stays local; the sender only gets the result counts.
An interrupted transfer is restarted from the beginning (no resume).

States:
- Sender: `idle → scanning → connecting → offering → sending → done | declined | failed | cancelled`
- Receiver: `visible → offerPending → receiving → importing → done | failed | cancelled`

The protocol is transport-agnostic and fully unit-testable with two sockets on `127.0.0.1`.

---

## 3. Code structure

### 3.1 Dart – `lib/share/`

```
lib/share/
  share_models.dart            // NearbyDevice, ShareOffer, ShareResult, ImportTarget, TransferProgress, LinkType, state enums
  share_identity.dart          // device id, alias, cert/key generation + persistence, fingerprint, verification code
  protocol/
    frames.dart                // frame types, encode/decode
    share_session.dart         // sender + receiver state machines over a Socket
  discovery/
    device_registry.dart       // merges mDNS + Wi-Fi Direct results by device id
    mdns_discovery.dart        // bonsoir register/browse
    wifi_direct_discovery.dart // Dart side of native P2P service discovery (event channel)
  links/
    lan_link.dart              // SecureServerSocket / SecureSocket on LAN
    wifi_direct_link.dart      // create/remove group (receiver), connect/disconnect (sender) via method channel
  nearby_share_service.dart    // ChangeNotifier orchestrator (ZIP build via BackupService, sessions, UI state)
  ui/
    share_send_sheet.dart          // folder/song selection tree + live device list
    share_receive_screen.dart      // "Visible as <alias>", rename, auto-hide timer
    incoming_offer_dialog.dart     // summary, verification code, target (new / merge), limit preview, Accept / Decline
    transfer_progress_dialog.dart  // progress, MB/s, link type, cancel, result summary
    share_permissions.dart         // permission rationale + requests (permission_handler)
```

Register `NearbyShareService` in the `MultiProvider` (`lib/main.dart:66-78`).

### 3.2 Kotlin – `android/app/src/main/kotlin/com/trapplab/nfc_radio/nearby/`

```
NearbyPlugin.kt   // MethodChannel "com.trapplab.nfc_radio/nearby" + EventChannel (peers, link state);
                  // MulticastLock while mDNS is active; device model for the default alias
WifiDirect.kt     // WifiP2pManager: createGroup / removeGroup (receiver), addLocalService (DNS-SD TXT),
                  // discoverServices (sender), connect / cancelConnect, BroadcastReceiver for P2P state
```

Registered in `MainActivity.kt` next to the existing `audio_picker` channel.

### 3.3 Changes to existing code

**`lib/services/backup_service.dart`**
- New `createShareFile({folderIds, songIds, onProgress})` (shares the ZIP code with `createBackupFile`):
  - includes folders, songs, NFC tags and folder/song settings per the table above;
  - packages loose `songIds` into one virtual folder (§1.2);
  - **never** includes app settings or tutorial flags;
  - resets playback state (`lastPlayedSongIndex`, `lastPlayedPositionMs`, `savedPositionMs`, `isExpanded`);
  - stores a `sha256` per song in `backup.json` (optional field, ignored by older versions) for duplicate detection.
- Summary for the `OFFER` frame (folder names, counts, total bytes, tag count, `mergeable`).
- `importBackup(..., {ImportTarget target = ImportTarget.newFolders()})` with
  `ImportTarget.mergeInto(folderId)`:
  - `_prepareMerge` appends the songs to the target folder's `songIds` instead of creating a folder;
    the incoming folder record is dropped (target keeps its settings and tag);
  - song tags follow the existing keep-own rule (`usedTags`), which also guarantees one tag per song
    within the folder;
  - songs whose `sha256` matches a song already in the target folder are skipped (`duplicatesSkipped`);
  - on Play free, the song limit is checked against the target folder's current count.
- Limit preview ("what would be cut") without importing, for the offer dialog, for both targets.
- Return `unlinkedTags`, `duplicatesSkipped` and cut-by-limit counts in `BackupImportResult`.
- Exclude `share_identity_*` and `share_device_alias` from the `_settingTypes` whitelist so they are
  never exported/imported.

**`lib/main.dart`**
- Extract the "reload all providers + `syncWithSongs()`" block from `_importBackup` (≈ lines 4627-4707)
  into a reusable function used by backup import and share import.
- Drawer (`endDrawer`, near Backup ≈ line 1106): section **"Nearby share"** → "Send", "Receive".
  No premium badge.
- Folder actions dialog (`_showFolderActionsDialog` ≈ line 3251): "Send to nearby device".
- Song dialog (`_showSongDialog` ≈ line 1714): "Send to nearby device" (pre-selects that song).
- All new UI lives in `lib/share/ui/` (main.dart is already 5 255 lines).

**`lib/config/settings_provider.dart`**: `share_device_alias` (default: device model).

**Premium/limits**: no `isPremiumUnlocked` checks on send/receive. Receiver on Play free passes
`ImportLimits` (as `_importBackup` already does at `main.dart:4663-4668`); the offer dialog shows what
will be cut, e.g. "Only 2 of 5 songs fit into this folder in the free version", plus the existing
Upgrade button.

### 3.4 Android manifest (`android/app/src/main/AndroidManifest.xml`)

```xml
<!-- INTERNET is already in each flavor manifest -->
<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>
<uses-permission android:name="android.permission.ACCESS_WIFI_STATE"/>
<uses-permission android:name="android.permission.CHANGE_WIFI_STATE"/>
<uses-permission android:name="android.permission.CHANGE_WIFI_MULTICAST_STATE"/>
<!-- NEARBY_WIFI_DEVICES (neverForLocation) already declared – Wi-Fi Direct on API 33+ -->
<!-- No location permission: Wi-Fi Direct on API 29-32 would need it -->

<uses-feature android:name="android.hardware.wifi.direct" android:required="false"/>
```

Runtime permissions are requested **only when the user opens Send/Receive**, with a rationale screen.
If they are denied, Wi-Fi Direct is disabled and same-Wi-Fi sharing still works (mDNS needs no runtime
permission). Prompt to enable Wi-Fi when it is off.

Store policy notes:
- Play: the app targets children (Families policy), so it must not declare any location permission –
  not even with `maxSdkVersion="32"`. Wi-Fi Direct is therefore limited to Android 13+ in all flavors.
- F-Droid: no GMS, no tracking → no anti-features expected.

### 3.5 New dependencies (verify license + F-Droid compatibility before adding)

| Package | Purpose |
|---|---|
| `bonsoir` | mDNS register/discovery (Android NsdManager, Linux Avahi) |
| `basic_utils` (or `pointycastle`) | Self-signed X.509 cert + key generation |
| `crypto` | SHA-256 (fingerprint, ZIP and song hashes) |

Wi-Fi Direct is implemented natively (small, no plugin needed). Add packages to all three pubspecs.

---

## 4. UX flow

**Sender**
1. Drawer → "Nearby share" → "Send" (or folder actions / song dialog → "Send to nearby device").
2. Permission rationale (first time) → selection sheet: folder tree with checkboxes on folders and
   songs (sub-folders, NFC tags and folder settings always included), total size.
3. Live device list with alias + icon (Wi-Fi / Wi-Fi Direct). Hint: "The other device must open
   *Receive* in NFC Radio."
4. Tap device → ZIP is built → "Waiting for <alias> to accept…" + verification code + Cancel.
5. Progress with MB/s and link type → result: "Sent ✓ – 1 NFC tag kept by receiver" / "Declined" /
   error + retry.

**Receiver**
1. Drawer → "Nearby share" → "Receive": "Visible as <alias>" (editable), auto-hide timer.
2. Offer dialog: "<alias> wants to send you 2 folders (14 songs, 3 NFC tags, 85 MB)", folder names,
   verification code, note "NFC tags already used on this device keep their current connection".
   - Mergeable shares: **"Import as new folder"** (default) or **"Add to folder: [dropdown]"**
     (all receiver folders incl. sub-folders).
   - Free-limit preview on Play.
   - Accept / Decline.
3. Progress → import → result, e.g. "5 songs added to 'Bedtime', 1 duplicate skipped, 1 NFC tag not
   connected because it is already used on this device" (+ limit cuts on Play free).
4. New folders appear collapsed at the end of the list (existing `_prepareMerge` behaviour).

---

## 5. Implementation phases & tasks

### Phase 0 – Preparation
- [ ] Verify licenses/F-Droid compatibility of new packages.
- [ ] Spike on 2–3 real devices (e.g. Pixel, Samsung, Xiaomi): P2P group with fixed name/passphrase,
      DNS-SD service discovery, connect without system dialog, socket to `192.168.49.1`, receiver
      keeping its normal Wi-Fi connection while the group is up.

### Phase 1 – Foundation, same-Wi-Fi sharing, merge, single songs
1. BackupService extensions (§3.3) + tests: folder/song settings + tags round-trip, playback state
   reset, no app settings/tutorial, virtual folder for single songs, merge into existing folder
   (target keeps settings/tag, order appended, duplicates skipped, receiver keeps own tags), limit
   preview for both targets, `unlinkedTags` reporting.
2. Identity (cert, fingerprint, verification code), excluded from backup. Tests.
3. Protocol frames + `ShareSession` state machines. Tests on loopback: accept, decline, timeout, busy,
   cancel, hash mismatch, size limit, version mismatch.
4. `LanLink` + mDNS discovery + multicast lock (`NearbyPlugin` with only these methods).
5. `NearbyShareService` + `DeviceRegistry`.
6. UI: send sheet (folders + songs), receive screen, offer dialog incl. merge target, progress dialog,
   entry points (drawer, folder actions, song dialog).
7. Free-limit handling for Play receivers.
8. Localization: all strings in `app_en/de/es/fr/it.arb`, `flutter gen-l10n`.

### Phase 2 – Wi-Fi Direct
1. `WifiDirect.kt`: group create/remove, local DNS-SD service, service discovery, connect/disconnect,
   state broadcast receiver.
2. Dart `wifi_direct_discovery.dart` + `wifi_direct_link.dart`, merge into `DeviceRegistry`, link choice
   and one retry from LAN to Wi-Fi Direct.
3. Permission handling (`NEARBY_WIFI_DEVICES` / location ≤ 32), rationale, "enable Wi-Fi" prompt,
   "not supported below Android 10" message.

### Testing
- Unit tests: backup/merge extensions, protocol, sessions, registry merging.
- Manual matrix: Android 9 (LAN only), 10, 12, 13, 14, 15 on at least Pixel, Samsung, Xiaomi;
  each link forced individually (debug option "force link type"), Android ↔ Linux desktop (LAN),
  500 MB+ share, screen off / app backgrounded, cancel on both sides, permissions denied,
  Play free receiver limits (new folder + merge), tag conflicts, duplicate songs on merge.

### Release
- Bump to `1.5.0+10500` in `pubspec.yaml`, `pubspec.fdroid.yaml`, `pubspec.play.yaml`.
- `Changelog.md` `## [1.5.0]` → **Added**: "Nearby share: send folders or songs incl. NFC tags to
  nearby devices via Wi-Fi or Wi-Fi Direct" (≤ 500 chars incl. translations).
- Update Play data-safety form + location disclosure; F-Droid metadata.
- Update the flavor access lists in AGENTS.md with the new Wi-Fi permissions.

### Out of scope
Local hotspot, Bluetooth (BLE discovery, L2CAP), QR connect, resuming interrupted transfers, sending to
multiple receivers at once, trusted devices.

---

## 6. Risks & mitigations

| Risk | Mitigation |
|---|---|
| Wi-Fi Direct vendor quirks (discovery delays, devices that drop normal Wi-Fi while a P2P group is active) | Phase 0 spike, "force link" debug option, LAN preferred whenever available |
| P2P service discovery is slow/unreliable on some devices | Re-trigger discovery periodically while the send sheet is open; show "Searching…" with tips |
| Android < 10 lacks P2P groups with fixed passphrase | Same Wi-Fi works on all versions; clear "Wi-Fi Direct needs Android 10+" message |
| Android kills app / sleeps during transfer | Wakelock + keep screen on during transfer |
| 2× disk space for ZIP | Free-space check before offer/accept; delete temp files in `finally` |
| Version mismatch | `HELLO` version check + `formatVersion` in `backup.json` |
| Permission denials | Wi-Fi Direct disabled, LAN still works; link to app settings |
| Play location-permission review | Only API ≤ 32, `neverForLocation` on newer, prominent disclosure |

---

## 7. Open questions

1. Platforms in scope besides Android? (LAN part also works on Linux desktop; Wi-Fi Direct is Android-only.)
2. Ship phase 1 (same Wi-Fi) as an early release, or only release together with phase 2?
