import 'package:collection/collection.dart';
import 'package:flutter/material.dart';

import '../../iap/iap_service.dart';
import '../../l10n/app_localizations.dart';
import '../../services/backup_service.dart';
import '../../storage/folder.dart';
import '../nearby_share_service.dart';
import '../protocol/share_session.dart';
import 'share_ui_helpers.dart';

/// Shows [offer] and lets the user accept (optionally into an existing
/// folder) or decline. Returns null if the dialog was closed from outside.
Future<OfferDecision?> showIncomingOfferDialog(
  BuildContext context, {
  required IncomingOffer offer,
  required FolderProvider folderProvider,
  required void Function(BuildContext dialogContext) onOpened,
}) {
  return showDialog<OfferDecision>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      onOpened(dialogContext);
      return _IncomingOfferDialog(offer: offer, folderProvider: folderProvider);
    },
  );
}

class _IncomingOfferDialog extends StatefulWidget {
  final IncomingOffer offer;
  final FolderProvider folderProvider;

  const _IncomingOfferDialog({required this.offer, required this.folderProvider});

  @override
  State<_IncomingOfferDialog> createState() => _IncomingOfferDialogState();
}

class _IncomingOfferDialogState extends State<_IncomingOfferDialog> {
  static const int _shownFolders = 5;

  String? _mergeTargetId;
  bool _merge = false;

  List<Folder> get _mergeTargets {
    final provider = widget.folderProvider;
    return provider.folders.where((f) => !provider.isGroupFolder(f.id)).toList()
      ..sort((a, b) => _folderLabel(a).compareTo(_folderLabel(b)));
  }

  String _folderLabel(Folder folder) {
    final parent = widget.folderProvider.folders.firstWhereOrNull(
      (f) => f.id == folder.parentFolderId,
    );
    return parent == null ? folder.name : '${parent.name} / ${folder.name}';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final summary = widget.offer.summary;
    final roots = summary.rootFolders;
    final targets = summary.mergeable ? _mergeTargets : const <Folder>[];
    final target = targets.firstWhereOrNull((f) => f.id == _mergeTargetId);
    final merging = _merge && target != null;

    final provider = widget.folderProvider;
    final limits = provider.hasFreeLimits
        ? const ImportLimits(
            maxFolders: FreeLimits.folders,
            maxSongsPerFolder: FreeLimits.songsPerFolder,
          )
        : null;
    final preview = NearbyShareService.previewLimits(
      summary,
      limits: limits,
      existingFolderCount: provider.folders.length,
      mergeTargetSongCount: merging ? target.songIds.length : null,
    );

    return AlertDialog(
      icon: const Icon(Icons.move_to_inbox_outlined),
      title: Text(l10n.nearbyOfferTitle(widget.offer.sender.alias)),
      content: SizedBox(
        width: double.maxFinite,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final folder in roots.take(_shownFolders))
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      const Icon(Icons.folder_outlined, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          folder.name,
                          style: theme.textTheme.titleSmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              if (roots.length > _shownFolders)
                Text(l10n.nearbyOfferMore(roots.length - _shownFolders)),
              const SizedBox(height: 8),
              Text(
                l10n.nearbyOfferStats(
                  summary.songCount,
                  summary.tagCount,
                  formatBytes(summary.totalBytes),
                ),
              ),
              const SizedBox(height: 16),
              TrustNotice(
                trusted: widget.offer.trusted,
                identityChanged: widget.offer.identityChanged,
              ),
              if (!widget.offer.trusted)
                _VerificationCode(code: widget.offer.verificationCode),
              if (summary.tagCount > 0) ...[
                const SizedBox(height: 12),
                Text(l10n.nearbyOfferTagNote, style: theme.textTheme.bodySmall),
              ],
              if (targets.isNotEmpty) ...[
                const SizedBox(height: 12),
                _Choice(
                  selected: !_merge,
                  label: l10n.nearbyImportAsNewFolder,
                  onTap: () => setState(() => _merge = false),
                ),
                _Choice(
                  selected: _merge,
                  label: l10n.nearbyAddToFolder,
                  onTap: () => setState(() {
                    _merge = true;
                    _mergeTargetId ??= targets.first.id;
                  }),
                ),
                if (_merge)
                  Padding(
                    padding: const EdgeInsets.only(left: 40),
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: target?.id,
                      onChanged: (id) => setState(() => _mergeTargetId = id),
                      items: [
                        for (final folder in targets)
                          DropdownMenuItem(
                            value: folder.id,
                            child: Text(
                              _folderLabel(folder),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
              if (preview.isCut) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(
                      Icons.workspace_premium_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        preview.atMost
                            ? l10n.nearbyOfferMergeLimitPreview(
                                preview.skippedSongs,
                              )
                            : l10n.nearbyOfferLimitPreview(
                                preview.skippedFolders,
                                preview.skippedSongs,
                              ),
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => IAPService.instance.buyPremium(),
                    child: Text(l10n.upgrade),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.pop(context, const OfferDecision.decline()),
          child: Text(l10n.nearbyDecline),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            OfferDecision.accept(mergeIntoFolderId: merging ? target.id : null),
          ),
          child: Text(l10n.nearbyAccept),
        ),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  final bool selected;
  final String label;
  final VoidCallback onTap;

  const _Choice({required this.selected, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        color: selected ? Theme.of(context).colorScheme.primary : null,
      ),
      title: Text(label),
      onTap: onTap,
    );
  }
}

class _VerificationCode extends StatelessWidget {
  final String code;

  const _VerificationCode({required this.code});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(l10n.nearbyVerificationCode, style: theme.textTheme.labelMedium),
          Text(
            code.length == 6
                ? '${code.substring(0, 3)} ${code.substring(3)}'
                : code,
            style: theme.textTheme.headlineMedium?.copyWith(letterSpacing: 4),
          ),
          Text(
            l10n.nearbyCompareCode,
            style: theme.textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

/// Verification code display for the sender's progress dialog.
class VerificationCodeBox extends StatelessWidget {
  final String code;

  const VerificationCodeBox({super.key, required this.code});

  @override
  Widget build(BuildContext context) => _VerificationCode(code: code);
}
