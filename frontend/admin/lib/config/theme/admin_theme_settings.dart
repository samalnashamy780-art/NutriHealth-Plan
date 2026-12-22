import 'package:flutter/material.dart';

import 'admin_color_palette.dart';

enum AdminThemeMode { system, light, dark }

class AdminThemeSettings {
  const AdminThemeSettings({required this.mode, required this.palette});

  static const defaults = AdminThemeSettings(
    mode: AdminThemeMode.system,
    palette: AdminColorPalette.forest,
  );

  final AdminThemeMode mode;
  final AdminColorPalette palette;

  AdminThemeSettings copyWith({
    AdminThemeMode? mode,
    AdminColorPalette? palette,
  }) {
    return AdminThemeSettings(
      mode: mode ?? this.mode,
      palette: palette ?? this.palette,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AdminThemeSettings &&
      other.mode == mode &&
      other.palette == palette;

  @override
  int get hashCode => Object.hash(mode, palette);
}

abstract interface class AdminThemeSettingsStore {
  Future<AdminThemeSettings> load();

  Future<void> save(AdminThemeSettings settings);
}

class AdminThemeSettingsController extends ChangeNotifier {
  AdminThemeSettingsController({
    required AdminThemeSettingsStore store,
    AdminThemeSettings settings = AdminThemeSettings.defaults,
  }) : _store = store,
       _settings = settings;

  final AdminThemeSettingsStore _store;
  AdminThemeSettings _settings;

  AdminThemeMode get mode => _settings.mode;
  AdminColorPalette get palette => _settings.palette;

  static Future<AdminThemeSettingsController> load({
    required AdminThemeSettingsStore store,
  }) async {
    return AdminThemeSettingsController(
      store: store,
      settings: await store.load(),
    );
  }

  Future<void> setMode(AdminThemeMode mode) async {
    await _update(_settings.copyWith(mode: mode));
  }

  Future<void> setPalette(AdminColorPalette palette) async {
    await _update(_settings.copyWith(palette: palette));
  }

  Future<void> _update(AdminThemeSettings settings) async {
    if (settings == _settings) return;

    await _store.save(settings);
    _settings = settings;
    notifyListeners();
  }
}

class AdminThemeSettingsPersistenceException implements Exception {
  const AdminThemeSettingsPersistenceException();

  @override
  String toString() => 'Could not save appearance preferences.';
}
