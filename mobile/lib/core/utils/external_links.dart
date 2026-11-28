import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../features/shared/widgets/app_snackbar.dart';
import 'formatters.dart';

/// Opens a company or external website URL in the device browser.
Future<void> openExternalWebsite(
  BuildContext context,
  String rawUrl, {
  Future<bool> Function(Uri uri)? launcher,
}) async {
  final normalized = Formatters.normalizeWebsiteUrl(rawUrl);
  final uri = Uri.tryParse(normalized);
  if (normalized.isEmpty ||
      uri == null ||
      (uri.scheme != 'http' && uri.scheme != 'https') ||
      uri.host.isEmpty) {
    if (context.mounted) {
      showAppSnackBar(context, 'Add a valid company website first.');
    }
    return;
  }

  try {
    if (launcher != null) {
      final ok = await launcher(uri);
      if (!ok && context.mounted) {
        showAppSnackBar(context, 'Could not open ${uri.host}.');
      }
      return;
    }

    var launched = false;
    try {
      launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on PlatformException {
      launched = false;
    }

    if (!launched) {
      launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
    }

    if (!launched && context.mounted) {
      showAppSnackBar(context, 'No browser app available to open ${uri.host}.');
    }
  } on MissingPluginException {
    if (context.mounted) {
      showAppSnackBar(
        context,
        'Rebuild and relaunch the app to enable opening links.',
      );
    }
  } catch (e) {
    debugPrint('Failed to launch $uri: $e');
    if (context.mounted) {
      showAppSnackBar(context, 'Could not open ${uri.host}.');
    }
  }
}
