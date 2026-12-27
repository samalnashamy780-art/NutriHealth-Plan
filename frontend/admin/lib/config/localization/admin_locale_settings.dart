import 'package:flutter/material.dart';

enum AdminLanguageMode { system, ar, en }

abstract interface class AdminLocaleSettingsStore {
  Future<AdminLanguageMode> load();

  Future<void> save(AdminLanguageMode mode);
}

class InMemoryAdminLocaleSettingsStore implements AdminLocaleSettingsStore {
  InMemoryAdminLocaleSettingsStore([this._mode = AdminLanguageMode.system]);

  AdminLanguageMode _mode;

  @override
  Future<AdminLanguageMode> load() async => _mode;

  @override
  Future<void> save(AdminLanguageMode mode) async {
    _mode = mode;
  }
}

class AdminLocaleSettingsController extends ChangeNotifier {
  AdminLocaleSettingsController({
    required AdminLocaleSettingsStore store,
    AdminLanguageMode mode = AdminLanguageMode.system,
  }) : _store = store,
       _mode = mode;

  final AdminLocaleSettingsStore _store;
  AdminLanguageMode _mode;

  AdminLanguageMode get mode => _mode;

  Locale? get flutterLocale => switch (_mode) {
    AdminLanguageMode.system => null,
    AdminLanguageMode.ar => const Locale('ar'),
    AdminLanguageMode.en => const Locale('en'),
  };

  static Future<AdminLocaleSettingsController> load({
    required AdminLocaleSettingsStore store,
  }) async {
    return AdminLocaleSettingsController(
      store: store,
      mode: await store.load(),
    );
  }

  Future<void> setMode(AdminLanguageMode mode) async {
    if (mode == _mode) return;
    await _store.save(mode);
    _mode = mode;
    notifyListeners();
  }
}
