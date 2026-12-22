import 'package:shared_preferences/shared_preferences.dart';

import 'admin_color_palette.dart';
import 'admin_theme_settings.dart';

class SharedPreferencesAdminThemeSettingsStore
    implements AdminThemeSettingsStore {
  SharedPreferencesAdminThemeSettingsStore(this._preferences);

  static const _key = 'admin_appearance';

  final SharedPreferences _preferences;

  @override
  Future<AdminThemeSettings> load() async {
    final stored = _preferences.getString(_key);
    if (stored == null) return AdminThemeSettings.defaults;

    final parts = stored.split(':');
    if (parts.length != 2) {
      throw FormatException('Invalid saved appearance preference: $stored');
    }

    final mode = switch (parts[0]) {
      'system' => AdminThemeMode.system,
      'light' => AdminThemeMode.light,
      'dark' => AdminThemeMode.dark,
      _ => throw FormatException('Invalid saved theme mode: ${parts[0]}'),
    };
    final palette = switch (parts[1]) {
      'forest' => AdminColorPalette.forest,
      'ocean' => AdminColorPalette.ocean,
      'violet' => AdminColorPalette.violet,
      'terracotta' => AdminColorPalette.terracotta,
      _ => throw FormatException('Invalid saved color palette: ${parts[1]}'),
    };

    return AdminThemeSettings(mode: mode, palette: palette);
  }

  @override
  Future<void> save(AdminThemeSettings settings) async {
    final saved = await _preferences.setString(
      _key,
      '${settings.mode.name}:${settings.palette.name}',
    );
    if (!saved) throw const AdminThemeSettingsPersistenceException();
  }
}
