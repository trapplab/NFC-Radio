import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../l10n/app_localizations.dart';
import '../nearby_platform.dart';
import '../nearby_share_service.dart';
import '../protocol/frames.dart';
import '../protocol/share_session.dart';

String formatBytes(int bytes) {
  const units = ['B', 'KB', 'MB', 'GB'];
  var value = bytes.toDouble();
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  final digits = unit == 0 || value >= 10 ? 0 : 1;
  return '${value.toStringAsFixed(digits)} ${units[unit]}';
}

String shareErrorText(AppLocalizations l10n, ShareError? error) {
  switch (error) {
    case ShareError.declined:
      return l10n.nearbyErrorDeclined;
    case ShareError.busy:
      return l10n.nearbyErrorBusy;
    case ShareError.timeout:
      return l10n.nearbyErrorTimeout;
    case ShareError.versionMismatch:
      return l10n.nearbyErrorVersion;
    case ShareError.tooLarge:
      return l10n.nearbyErrorTooLarge;
    case ShareError.noSpace:
      return l10n.nearbyErrorNoSpace;
    case ShareError.connectFailed:
      return l10n.nearbyErrorConnect;
    case ShareError.importFailed:
      return l10n.nearbyErrorImport;
    case ShareError.cancelled:
      return l10n.nearbyErrorCancelled;
    case ShareError.closed:
    case ShareError.protocol:
    case ShareError.hashMismatch:
    case null:
      return l10n.nearbyErrorTransfer;
  }
}

/// Lines describing what happened on the receiving device.
List<String> shareOutcomeLines(AppLocalizations l10n, ShareOutcome outcome) => [
  if (outcome.mergedInto != null)
    l10n.nearbyResultMerged(outcome.songs, outcome.mergedInto!)
  else
    l10n.importBackupSuccess(outcome.folders, outcome.songs),
  if (outcome.duplicatesSkipped > 0)
    l10n.nearbyResultDuplicates(outcome.duplicatesSkipped),
  if (outcome.tagsDiscarded > 0)
    l10n.importBackupTagsUnlinked(outcome.tagsDiscarded),
  if (outcome.skippedFolders > 0 || outcome.skippedSongs > 0)
    l10n.importBackupLimitReached(outcome.skippedFolders, outcome.skippedSongs),
];

/// Asks for the permission Wi-Fi Direct needs, explaining why first.
/// Returns whether Wi-Fi Direct may be used.
Future<bool> requestWifiDirectPermission(
  BuildContext context,
  NearbyCapabilities capabilities,
) async {
  if (!capabilities.wifiDirect) return false;
  final permission = capabilities.sdkInt >= 33
      ? Permission.nearbyWifiDevices
      : Permission.location;
  var status = await permission.status;
  if (status.isGranted) return true;
  if (status.isPermanentlyDenied || !context.mounted) return false;

  final l10n = AppLocalizations.of(context)!;
  final proceed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.wifi_tethering),
      title: Text(l10n.nearbyPermissionTitle),
      content: Text(l10n.nearbyPermissionText),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(l10n.nearbyNotNow),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(l10n.nearbyContinue),
        ),
      ],
    ),
  );
  if (proceed != true) return false;
  status = await permission.request();
  return status.isGranted;
}

/// App bar button that opens [showTrustedDevicesDialog].
class TrustedDevicesButton extends StatelessWidget {
  final NearbyShareService service;

  const TrustedDevicesButton({super.key, required this.service});

  @override
  Widget build(BuildContext context) => IconButton(
    icon: const Icon(Icons.verified_user_outlined),
    tooltip: AppLocalizations.of(context)!.nearbyTrustedDevicesTitle,
    onPressed: () => showTrustedDevicesDialog(context, service),
  );
}

/// Lists the remembered devices and lets the user forget them.
Future<void> showTrustedDevicesDialog(
  BuildContext context,
  NearbyShareService service,
) async {
  await service.ensureReady();
  if (!context.mounted) return;
  final l10n = AppLocalizations.of(context)!;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => ListenableBuilder(
      listenable: service,
      builder: (dialogContext, _) {
        final devices = service.trustedDevices;
        return AlertDialog(
          title: Text(l10n.nearbyTrustedDevicesTitle),
          content: SizedBox(
            width: double.maxFinite,
            child: devices.isEmpty
                ? Text(l10n.nearbyTrustedDevicesEmpty)
                : ListView(
                    shrinkWrap: true,
                    children: [
                      Text(
                        l10n.nearbyTrustedDevicesHint,
                        style: Theme.of(dialogContext).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      for (final device in devices)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.smartphone),
                          title: Text(device.alias),
                          subtitle: Text(
                            MaterialLocalizations.of(
                              dialogContext,
                            ).formatShortDate(device.lastShared),
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            tooltip: l10n.nearbyForget,
                            onPressed: () =>
                                service.forgetTrusted(device.fingerprint),
                          ),
                        ),
                    ],
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(l10n.close),
            ),
          ],
        );
      },
    ),
  );
}

/// Shown instead of the verification code for a remembered device, or with
/// a warning above it if the device's identity changed.
class TrustNotice extends StatelessWidget {
  final bool trusted;
  final bool identityChanged;

  const TrustNotice({
    super.key,
    required this.trusted,
    required this.identityChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    if (trusted) {
      return Row(
        children: [
          Icon(Icons.verified_user, color: theme.colorScheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${l10n.nearbyTrustedDevice}. ${l10n.nearbyTrustedNoCode}',
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      );
    }
    if (!identityChanged) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(Icons.warning_amber, color: theme.colorScheme.error),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              l10n.nearbyIdentityChanged,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Hints about Wi-Fi, location and Wi-Fi Direct with buttons to fix them.
class NearbyConnectivityHints extends StatelessWidget {
  final NearbyShareService service;
  final WifiDirectState wifiDirectState;
  final VoidCallback onRetryPermission;

  const NearbyConnectivityHints({
    super.key,
    required this.service,
    required this.wifiDirectState,
    required this.onRetryPermission,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final capabilities = service.capabilities;
    final hints = <Widget>[];

    if (!capabilities.wifiEnabled) {
      hints.add(
        _Hint(
          icon: Icons.wifi_off,
          text: l10n.nearbyWifiOff,
          action: l10n.nearbyTurnOnWifi,
          onAction: () async {
            await service.platform.openWifiSettings();
          },
        ),
      );
    }
    switch (wifiDirectState) {
      case WifiDirectState.unsupported:
        hints.add(
          _Hint(icon: Icons.info_outline, text: l10n.nearbyWifiDirectUnsupported),
        );
      case WifiDirectState.noPermission:
        hints.add(
          _Hint(
            icon: Icons.lock_outline,
            text: l10n.nearbyWifiDirectNoPermission,
            action: l10n.nearbyGrantPermission,
            onAction: onRetryPermission,
          ),
        );
      case WifiDirectState.failed:
        hints.add(
          _Hint(icon: Icons.warning_amber, text: l10n.nearbyWifiDirectFailed),
        );
      case WifiDirectState.active:
      case WifiDirectState.off:
        break;
    }
    if (wifiDirectState == WifiDirectState.active &&
        capabilities.needsLocationForWifiDirect &&
        !capabilities.locationEnabled) {
      hints.add(
        _Hint(
          icon: Icons.location_off,
          text: l10n.nearbyLocationOff,
          action: l10n.nearbyTurnOnLocation,
          onAction: () => service.platform.openLocationSettings(),
        ),
      );
    }
    return Column(children: hints);
  }
}

class _Hint extends StatelessWidget {
  final IconData icon;
  final String text;
  final String? action;
  final VoidCallback? onAction;

  const _Hint({required this.icon, required this.text, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: ListTile(
        leading: Icon(icon),
        title: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        trailing: action == null
            ? null
            : TextButton(onPressed: onAction, child: Text(action!)),
      ),
    );
  }
}
