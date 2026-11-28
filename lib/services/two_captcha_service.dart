import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/app_strings.dart';

final Uri twoCaptchaUrl = Uri.parse(
  'https://2captcha.com/auth/register/?from=28638387',
);

Future<void> openTwoCaptcha(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  var launched = false;
  try {
    launched = await launchUrl(
      twoCaptchaUrl,
      mode: LaunchMode.inAppBrowserView,
    );
  } catch (error) {
    debugPrint('Could not open 2Captcha: $error');
  }
  if (!launched) {
    messenger.showSnackBar(
      SnackBar(content: Text(AppStrings.t('two_captcha_failed'))),
    );
  }
}
