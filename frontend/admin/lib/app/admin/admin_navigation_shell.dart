import 'package:flutter/material.dart';

import '../../config/localization/admin_strings.dart';

class AdminNavigationShell extends StatelessWidget {
  const AdminNavigationShell({super.key});

  @override
  Widget build(BuildContext context) {
    final languageCode = Localizations.localeOf(context).languageCode;
    final locale = languageCode == 'ar' ? AdminLocale.ar : AdminLocale.en;

    return Scaffold(
      appBar: AppBar(title: Text(AdminStrings.appTitle(locale))),
      body: Center(
        child: Text(
          AdminStrings.foundation(locale),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
