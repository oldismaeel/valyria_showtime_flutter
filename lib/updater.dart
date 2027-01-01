import 'package:flutter/material.dart';
import 'package:flutter_ota_update/flutter_ota_update.dart';
import 'package:url_launcher/url_launcher.dart';

const _owner = 'oldismaeel';
const _repo = 'valyria_showtime_flutter';

final ota = FlutterOtaUpdate(owner: _owner, repo: _repo);

final _releaseUrl = Uri.https(
  'github.com',
  '/$_owner/$_repo/releases/latest/download/app-release.apk',
);

Future<void> checkForUpdates(BuildContext context) async {
  try {
    final release = await ota.checkForUpdate();
    if (release == null || !context.mounted) return;

    final notes = release.notes.trim();
    String? error;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: StatefulBuilder(
          builder: (dialogContext, setState) {
            final theme = Theme.of(dialogContext);
            final colors = theme.colorScheme;

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              icon: CircleAvatar(
                radius: 32,
                backgroundColor: colors.primaryContainer,
                child: Icon(
                  Icons.system_update_rounded,
                  size: 32,
                  color: colors.onPrimaryContainer,
                ),
              ),
              title: const Text('Update required', textAlign: TextAlign.center),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Chip(label: Text('Version ${release.version}')),
                    const SizedBox(height: 12),
                    Flexible(
                      child: SingleChildScrollView(
                        child: Text(
                          notes.isEmpty
                              ? 'A new version is available. Please update to continue.'
                              : notes,
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ),
                    if (error != null) ...[
                      const SizedBox(height: 12),
                      Text(error!, style: TextStyle(color: colors.error)),
                    ],
                  ],
                ),
              ),
              actions: [
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.primary,
                      foregroundColor: colors.surface,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: const Icon(Icons.open_in_browser),
                    label: const Text('Update now'),
                    onPressed: () async {
                      var opened = false;
                      try {
                        opened = await launchUrl(
                          _releaseUrl,
                          mode: LaunchMode.inAppBrowserView,
                        );
                      } catch (e) {
                        debugPrint('Could not open link: $e');
                      }
                      if (dialogContext.mounted) {
                        setState(() => error =
                            opened ? null : 'Could not open the browser.');
                      }
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  } catch (e) {
    debugPrint('Update check failed: $e');
  }
}
