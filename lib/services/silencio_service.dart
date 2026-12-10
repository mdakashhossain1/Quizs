import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_strings.dart';

final Uri silencioUrl = Uri.parse('https://ai.silencio.store?ref=AI2IRW');

Future<void> openSilencio(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  var launched = false;
  try {
    launched = await launchUrl(
      silencioUrl,
      mode: LaunchMode.inAppBrowserView,
    );
  } catch (error) {
    debugPrint('Could not open Silencio: $error');
  }
  if (!launched) {
    messenger.showSnackBar(
      SnackBar(content: Text(AppStrings.t('silencio_failed'))),
    );
  }
}
