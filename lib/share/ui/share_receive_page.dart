import 'dart:io';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../services/backup_service.dart';
import '../../services/data_reload.dart';
import '../../storage/folder.dart';
import '../nearby_share_service.dart';
import '../protocol/share_session.dart';
import 'incoming_offer_dialog.dart';
import 'share_ui_helpers.dart';

/// Makes this device visible for nearby senders while it is open.
class ShareReceivePage extends StatefulWidget {
  final String? appVersion;

  const ShareReceivePage({super.key, this.appVersion});

  @override
  State<ShareReceivePage> createState() => _ShareReceivePageState();
}

class _ShareReceivePageState extends State<ShareReceivePage> {
  late final NearbyShareService _service;
  late final FolderProvider _folderProvider;
  late final Future<void> Function() _reloadData;
  IncomingOffer? _shownOffer;
  BuildContext? _offerDialogContext;

  @override
  void initState() {
    super.initState();
    _service = Provider.of<NearbyShareService>(context, listen: false);
    _folderProvider = Provider.of<FolderProvider>(context, listen: false);
    _reloadData = dataReloader(context);
    _service.addListener(_onServiceChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  @override
  void dispose() {
    _service.removeListener(_onServiceChanged);
    _service.stopReceiving();
    super.dispose();
  }

  Future<void> _start() async {
    await _service.ensureReady();
    if (!mounted) return;
    final wifiDirect = await requestWifiDirectPermission(
      context,
      _service.capabilities,
    );
    await _service.refreshCapabilities();
    if (!mounted) return;
    await _service.startReceiving(
      importer: _import,
      wifiDirectAllowed: wifiDirect,
      appVersion: widget.appVersion,
    );
  }

  Future<ShareOutcome> _import(String zipPath, OfferDecision decision) async {
    final mergeId = decision.mergeIntoFolderId;
    final result = await BackupService.instance.importBackup(
      zipPath,
      maxExtractedBytes: await File(zipPath).length(),
      limits: _folderProvider.hasFreeLimits
          ? const ImportLimits(
              maxFolders: FreeLimits.folders,
              maxSongsPerFolder: FreeLimits.songsPerFolder,
            )
          : null,
      target: mergeId == null
          ? const ImportTarget.newFolders()
          : ImportTarget.mergeInto(mergeId),
    );
    await _reloadData();
    return ShareOutcome(
      folders: result.folders,
      songs: result.songs,
      mergedInto: _folderProvider.folders
          .firstWhereOrNull((f) => f.id == result.mergedIntoFolderId)
          ?.name,
      duplicatesSkipped: result.duplicatesSkipped,
      tagsDiscarded: result.unlinkedTags,
      skippedFolders: result.skippedFolders,
      skippedSongs: result.skippedSongs,
    );
  }

  void _onServiceChanged() {
    if (!mounted) return;
    final offer = _service.pendingOffer;
    if (_service.receiveStatus == ReceiveStatus.offerPending &&
        offer != null &&
        !identical(offer, _shownOffer)) {
      _shownOffer = offer;
      _showOffer(offer);
    } else if (offer == null && _offerDialogContext != null) {
      final dialogContext = _offerDialogContext!;
      _offerDialogContext = null;
      if (dialogContext.mounted) Navigator.of(dialogContext).pop();
    }
  }

  Future<void> _showOffer(IncomingOffer offer) async {
    final decision = await showIncomingOfferDialog(
      context,
      offer: offer,
      folderProvider: _folderProvider,
      onOpened: (dialogContext) => _offerDialogContext = dialogContext,
    );
    _offerDialogContext = null;
    if (identical(_service.pendingOffer, offer)) {
      _service.answerOffer(decision ?? const OfferDecision.decline());
    }
  }

  Future<void> _rename() async {
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController(text: _service.alias);
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.nearbyRename),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: PeerInfo.maxAliasLength,
          decoration: InputDecoration(labelText: l10n.nearbyDeviceName),
          onSubmitted: (value) => Navigator.pop(dialogContext, value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: Text(l10n.ok),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name != null && name.trim().isNotEmpty) {
      await _service.setAlias(name);
    }
  }

  Future<void> _retryPermission() async {
    await _service.stopReceiving();
    await _start();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.nearbyReceiveTitle),
        actions: [TrustedDevicesButton(service: _service)],
      ),
      body: Consumer<NearbyShareService>(
        builder: (context, service, _) {
          final theme = Theme.of(context);
          return ListView(
            padding: const EdgeInsets.symmetric(vertical: 16),
            children: [
              Card(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                child: ListTile(
                  leading: Icon(
                    Icons.wifi_tethering,
                    color: service.receiveStatus == ReceiveStatus.off
                        ? null
                        : theme.colorScheme.primary,
                  ),
                  title: Text(l10n.nearbyVisibleAs(service.alias)),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit_outlined),
                    tooltip: l10n.nearbyRename,
                    onPressed: _rename,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              _status(context, service),
              const SizedBox(height: 24),
              if (service.receiveStatus != ReceiveStatus.off) ...[
                ListTile(
                  leading: Icon(
                    service.lanVisible ? Icons.wifi : Icons.wifi_off,
                  ),
                  title: Text(
                    service.lanVisible
                        ? l10n.nearbyLanVisible
                        : l10n.nearbyLanNotVisible,
                  ),
                ),
                if (service.wifiDirectReceive == WifiDirectState.active)
                  ListTile(
                    leading: const Icon(Icons.wifi_tethering),
                    title: Text(l10n.nearbyWifiDirectActive),
                  ),
                NearbyConnectivityHints(
                  service: service,
                  wifiDirectState: service.wifiDirectReceive,
                  onRetryPermission: _retryPermission,
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _status(BuildContext context, NearbyShareService service) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final sender = service.pendingOffer?.sender.alias ?? _shownOffer?.sender.alias ?? '';

    Widget centered(List<Widget> children) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(children: children),
    );

    switch (service.receiveStatus) {
      case ReceiveStatus.off:
        if (!service.visibilityExpired) {
          return const Center(child: CircularProgressIndicator());
        }
        return centered([
          Text(l10n.nearbyVisibilityEnded, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(onPressed: _start, child: Text(l10n.nearbyBeVisibleAgain)),
        ]);
      case ReceiveStatus.starting:
        return const Center(child: CircularProgressIndicator());
      case ReceiveStatus.visible:
      case ReceiveStatus.offerPending:
        return centered([
          const SizedBox(
            width: 48,
            height: 48,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
          const SizedBox(height: 16),
          Text(l10n.nearbyWaitingForSender, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            l10n.nearbyReceiveHint,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
        ]);
      case ReceiveStatus.receiving:
        final total = service.receiveTotal;
        return centered([
          Text(l10n.nearbyReceiving(sender), style: theme.textTheme.titleMedium),
          const SizedBox(height: 16),
          LinearProgressIndicator(
            value: total > 0 ? service.received / total : null,
          ),
          const SizedBox(height: 8),
          Text(
            l10n.nearbyProgress(
              formatBytes(service.received),
              formatBytes(total),
            ),
          ),
        ]);
      case ReceiveStatus.importing:
        return centered([
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(l10n.nearbyImporting, style: theme.textTheme.titleMedium),
        ]);
      case ReceiveStatus.done:
        final outcome = service.receiveOutcome;
        return centered([
          Icon(Icons.check_circle, size: 48, color: theme.colorScheme.primary),
          const SizedBox(height: 8),
          Text(l10n.nearbyReceived, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          if (outcome != null)
            for (final line in shareOutcomeLines(l10n, outcome))
              Text(line, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: service.dismissReceiveResult,
            child: Text(l10n.ok),
          ),
        ]);
      case ReceiveStatus.failed:
        return centered([
          Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
          const SizedBox(height: 8),
          Text(l10n.nearbyReceiveFailed, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            shareErrorText(l10n, service.receiveError),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          if (service.isServing)
            FilledButton(
              onPressed: service.dismissReceiveResult,
              child: Text(l10n.ok),
            )
          else
            FilledButton(onPressed: _retryPermission, child: Text(l10n.retry)),
        ]);
    }
  }
}
