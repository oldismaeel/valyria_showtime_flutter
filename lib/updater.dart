import 'package:flutter/material.dart';
import 'package:flutter_ota_update/flutter_ota_update.dart';

final ota =
    FlutterOtaUpdate(owner: 'oldismaeel', repo: 'valyria_showtime_flutter');

Future<void> checkForUpdates(BuildContext context) async {
  try {
    final release = await ota.checkForUpdate();
    if (release == null || !context.mounted) return;

    var busy = false;
    String? error;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: StatefulBuilder(
          builder: (dialogContext, setState) => AlertDialog(
            title: Text('Update ${release.version} required'),
            content: Text(error ?? '${release.notes}'),
            actions: [
              FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        setState(() {
                          busy = true;
                          error = null;
                        });
                        try {
                          await ota.downloadAndInstall(release,
                              onProgress: (received, total) {});
                        } catch (e) {
                          debugPrint('Update failed: $e');
                          error = 'Update failed. Please try again.';
                        }
                        if (dialogContext.mounted) {
                          setState(() => busy = false);
                        }
                      },
                child: Text(busy ? 'Downloading...' : 'Update'),
              ),
            ],
          ),
        ),
      ),
    );
  } catch (e) {
    debugPrint('Update check failed: $e');
  }
}
