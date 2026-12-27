import 'package:shared_preferences/shared_preferences.dart';

import 'admin_locale_settings.dart';

class SharedPreferencesAdminLocaleSettingsStore
    implements AdminLocaleSettingsStore {
  SharedPreferencesAdminLocaleSettingsStore(this._preferences);

  static const _key = 'admin_locale';

  final SharedPreferences _preferences;

  @override
  Future<AdminLanguageMode> load() async {
    final stored = _preferences.getString(_key);
    return switch (stored) {
      'ar' => AdminLanguageMode.ar,
      'en' => AdminLanguageMode.en,
      _ => AdminLanguageMode.system,
    };
  }

  @override
  Future<void> save(AdminLanguageMode mode) async {
    await _preferences.setString(_key, mode.name);
  }
}
