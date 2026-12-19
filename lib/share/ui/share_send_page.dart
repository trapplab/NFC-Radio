import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../audio/music_player.dart';
import '../../l10n/app_localizations.dart';
import '../../storage/folder.dart';
import '../../storage/song.dart';
import '../discovery/device_registry.dart';
import '../nearby_share_service.dart';
import 'incoming_offer_dialog.dart';
import 'share_ui_helpers.dart';

/// Lets the user pick folders and songs and send them to a nearby device.
class ShareSendPage extends StatefulWidget {
  final Set<String> initialFolderIds;
  final String? appVersion;

  const ShareSendPage({
    super.key,
    this.initialFolderIds = const {},
    this.appVersion,
  });

  @override
  State<ShareSendPage> createState() => _ShareSendPageState();
}

class _ShareSendPageState extends State<ShareSendPage> {
  late final NearbyShareService _service;
  late final Set<String> _folders = {...widget.initialFolderIds};
  final List<String> _songs = [];
  bool _choosingDevice = false;

  @override
  void initState() {
    super.initState();
    _service = Provider.of<NearbyShareService>(context, listen: false);
  }

  @override
  void dispose() {
    _service.stopDiscovery();
    super.dispose();
  }

  // ========== SELECTION ==========

  /// Whether [folder] or one of its parents is selected as a whole.
  bool _covered(Folder folder, FolderProvider provider) {
    Folder? current = folder;
    final seen = <String>{};
    while (current != null && seen.add(current.id)) {
      if (_folders.contains(current.id)) return true;
      final parentId = current.parentFolderId;
      current = parentId == null
          ? null
          : provider.folders.firstWhereOrNull((f) => f.id == parentId);
    }
    return false;
  }

  List<Folder> _subtree(Folder folder, FolderProvider provider) => [
    folder,
    for (final child in provider.getChildFolders(folder.id))
      ..._subtree(child, provider),
  ];

  bool _partlySelected(Folder folder, FolderProvider provider) =>
      _subtree(folder, provider).any(
        (f) => _folders.contains(f.id) || f.songIds.any(_songs.contains),
      );

  void _toggleFolder(Folder folder, FolderProvider provider) {
    setState(() {
      if (_folders.contains(folder.id)) {
        _folders.remove(folder.id);
        return;
      }
      for (final f in _subtree(folder, provider)) {
        _folders.remove(f.id);
        _songs.removeWhere(f.songIds.contains);
      }
      _folders.add(folder.id);
    });
  }

  void _toggleSong(String songId) {
    setState(() {
      if (!_songs.remove(songId)) _songs.add(songId);
    });
  }

  ShareSelection get _selection =>
      ShareSelection(folderIds: {..._folders}, songIds: [..._songs]);

  Widget _folderTile(
    Folder folder,
    FolderProvider folderProvider,
    Map<String, Song> songs,
    int depth,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final covered = _covered(folder, folderProvider);
    final parentCovered = covered && !_folders.contains(folder.id);
    final children = folderProvider.getChildFolders(folder.id);
    final folderSongs = [
      for (final id in folder.songIds)
        if (songs[id] != null) songs[id]!,
    ];
    final checkbox = Checkbox(
      tristate: true,
      value: covered
          ? true
          : _partlySelected(folder, folderProvider)
          ? null
          : false,
      onChanged: parentCovered
          ? null
          : (_) => _toggleFolder(folder, folderProvider),
    );
    final subtitle = Text(l10n.nearbyFolderContent(folderSongs.length));
    final trailingTag = folder.connectedNfcUuid != null
        ? const Icon(Icons.nfc, size: 18)
        : null;
    final padding = EdgeInsets.only(left: 16.0 + depth * 24, right: 16);

    if (children.isEmpty && folderSongs.isEmpty) {
      return ListTile(
        contentPadding: padding,
        leading: checkbox,
        title: Text(folder.name),
        subtitle: subtitle,
        trailing: trailingTag,
        onTap: parentCovered
            ? null
            : () => _toggleFolder(folder, folderProvider),
      );
    }
    return ExpansionTile(
      tilePadding: padding,
      leading: checkbox,
      title: Row(
        children: [
          Flexible(child: Text(folder.name, overflow: TextOverflow.ellipsis)),
          if (trailingTag != null) ...[const SizedBox(width: 8), trailingTag],
        ],
      ),
      subtitle: subtitle,
      children: [
        for (final child in children)
          _folderTile(child, folderProvider, songs, depth + 1),
        for (final song in folderSongs)
          ListTile(
            contentPadding: EdgeInsets.only(left: 40.0 + depth * 24, right: 16),
            leading: Checkbox(
              value: covered || _songs.contains(song.id),
              onChanged: covered ? null : (_) => _toggleSong(song.id),
            ),
            title: Text(song.title, overflow: TextOverflow.ellipsis),
            trailing: song.connectedNfcUuid != null
                ? const Icon(Icons.nfc, size: 18)
                : null,
            onTap: covered ? null : () => _toggleSong(song.id),
          ),
      ],
    );
  }

  Widget _buildSelection(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final folderProvider = Provider.of<FolderProvider>(context);
    final songs = {
      for (final s in Provider.of<SongProvider>(context).songs) s.id: s,
    };
    final roots = folderProvider.rootFolders;
    return Column(
      children: [
        ListTile(
          title: Text(
            l10n.nearbySelectContent,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          subtitle: Text(l10n.nearbySelectHint),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView(
            children: [
              for (final folder in roots)
                _folderTile(folder, folderProvider, songs, 0),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.nearbySelectionSummary(_folders.length, _songs.length),
                  ),
                ),
                FilledButton.icon(
                  onPressed: _selection.isEmpty ? null : _chooseDevice,
                  icon: const Icon(Icons.arrow_forward),
                  label: Text(l10n.nearbyNext),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ========== DEVICES ==========

  Future<void> _chooseDevice() async {
    setState(() => _choosingDevice = true);
    await _startDiscovery();
  }

  Future<void> _startDiscovery() async {
    await _service.ensureReady();
    if (!mounted) return;
    final wifiDirect = await requestWifiDirectPermission(
      context,
      _service.capabilities,
    );
    await _service.refreshCapabilities();
    if (!mounted) return;
    await _service.startDiscovery(wifiDirectAllowed: wifiDirect);
  }

  Future<void> _retryPermission() async {
    await _service.stopDiscovery();
    await _startDiscovery();
  }

  Future<void> _send(NearbyDevice device) async {
    final l10n = AppLocalizations.of(context)!;
    await Provider.of<MusicPlayer>(context, listen: false).saveCurrentPosition();
    if (!mounted) return;
    final sending = _service.send(
      device,
      _selection,
      looseSongsFolderName: l10n.nearbySharedSongsFolder,
      appVersion: widget.appVersion,
    );
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _SendProgressDialog(),
    );
    await sending;
    final done = _service.sendStatus == SendStatus.done;
    _service.resetSend();
    if (done && mounted) Navigator.pop(context);
  }

  Widget _buildDevices(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Consumer<NearbyShareService>(
      builder: (context, service, _) {
        final devices = service.devices;
        return ListView(
          children: [
            ListTile(
              title: Text(
                l10n.nearbyChooseDevice,
                style: theme.textTheme.titleMedium,
              ),
              subtitle: Text(
                l10n.nearbySelectionSummary(_folders.length, _songs.length),
              ),
            ),
            const Divider(height: 1),
            for (final device in devices)
              ListTile(
                leading: Icon(
                  service.isTrusted(device)
                      ? Icons.verified_user
                      : Icons.smartphone,
                ),
                title: Text(device.alias),
                subtitle: Text(
                  [
                    if (device.lan != null) l10n.nearbyViaWifi,
                    if (device.wifiDirect != null) l10n.nearbyViaWifiDirect,
                  ].join(' · '),
                ),
                trailing: const Icon(Icons.send),
                onTap: () => _send(device),
              ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const SizedBox(
                    width: 32,
                    height: 32,
                    child: CircularProgressIndicator(strokeWidth: 3),
                  ),
                  const SizedBox(height: 12),
                  Text(l10n.nearbySearching, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Text(
                    l10n.nearbySearchHint,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            NearbyConnectivityHints(
              service: service,
              wifiDirectState: service.wifiDirectDiscovery,
              onRetryPermission: _retryPermission,
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return PopScope(
      canPop: !_choosingDevice,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _choosingDevice) {
          _service.stopDiscovery();
          setState(() => _choosingDevice = false);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.nearbySendTitle),
          actions: [TrustedDevicesButton(service: _service)],
        ),
        body: _choosingDevice
            ? _buildDevices(context)
            : _buildSelection(context),
      ),
    );
  }
}

class _SendProgressDialog extends StatelessWidget {
  const _SendProgressDialog();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Consumer<NearbyShareService>(
      builder: (context, service, _) {
        final device = service.sendTarget?.alias ?? '';
        final status = service.sendStatus;
        final finished =
            status == SendStatus.done || status == SendStatus.failed;

        final List<Widget> content;
        switch (status) {
          case SendStatus.idle:
          case SendStatus.preparing:
            content = [
              const LinearProgressIndicator(),
              const SizedBox(height: 12),
              Text(l10n.nearbyPreparing),
            ];
          case SendStatus.connecting:
            content = [
              const LinearProgressIndicator(),
              const SizedBox(height: 12),
              Text(
                service.sendLink == LinkType.wifiDirect
                    ? l10n.nearbyConnectingWifiDirect(device)
                    : l10n.nearbyConnecting(device),
              ),
            ];
          case SendStatus.awaitingAnswer:
            content = [
              Text(l10n.nearbyWaitingForAccept(device)),
              const SizedBox(height: 16),
              TrustNotice(
                trusted: service.sendTrusted,
                identityChanged: service.sendIdentityChanged,
              ),
              if (service.sendCode != null && !service.sendTrusted)
                VerificationCodeBox(code: service.sendCode!),
            ];
          case SendStatus.sending:
            final total = service.sendTotal;
            content = [
              Text(l10n.nearbySending(device)),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: total > 0 ? service.sent / total : null,
              ),
              const SizedBox(height: 8),
              Text(
                l10n.nearbyProgress(
                  formatBytes(service.sent),
                  formatBytes(total),
                ),
              ),
            ];
          case SendStatus.done:
            content = [
              Icon(Icons.check_circle, size: 48, color: theme.colorScheme.primary),
              const SizedBox(height: 8),
              if (service.sendOutcome != null)
                for (final line in shareOutcomeLines(l10n, service.sendOutcome!))
                  Text(line, textAlign: TextAlign.center),
            ];
          case SendStatus.failed:
            content = [
              Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
              const SizedBox(height: 8),
              Text(
                shareErrorText(l10n, service.sendError),
                textAlign: TextAlign.center,
              ),
            ];
        }

        return PopScope(
          canPop: finished,
          child: AlertDialog(
            title: Text(
              status == SendStatus.done
                  ? l10n.nearbySent
                  : status == SendStatus.failed
                  ? l10n.nearbySendFailed
                  : l10n.nearbySendTitle,
            ),
            content: SizedBox(
              width: double.maxFinite,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: content,
              ),
            ),
            actions: [
              if (finished)
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l10n.close),
                )
              else
                TextButton(
                  onPressed: service.cancelSend,
                  child: Text(l10n.cancel),
                ),
            ],
          ),
        );
      },
    );
  }
}
