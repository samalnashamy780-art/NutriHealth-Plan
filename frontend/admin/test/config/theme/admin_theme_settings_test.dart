import 'package:admin/config/theme/admin_color_palette.dart';
import 'package:admin/config/theme/admin_theme_settings.dart';
import 'package:admin/config/theme/shared_preferences_admin_theme_settings_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryThemeSettingsStore implements AdminThemeSettingsStore {
  _MemoryThemeSettingsStore(this.settings);

  AdminThemeSettings settings;

  @override
  Future<AdminThemeSettings> load() async => settings;

  @override
  Future<void> save(AdminThemeSettings settings) async {
    this.settings = settings;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('uses the existing system theme behavior by default', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final store = SharedPreferencesAdminThemeSettingsStore(preferences);

    expect(await store.load(), AdminThemeSettings.defaults);
    expect(AdminThemeSettings.defaults.mode, AdminThemeMode.system);
    expect(AdminThemeSettings.defaults.palette, AdminColorPalette.forest);
  });

  test('loads and saves theme mode and palette locally', () async {
    SharedPreferences.setMockInitialValues({'admin_appearance': 'dark:violet'});
    final preferences = await SharedPreferences.getInstance();
    final store = SharedPreferencesAdminThemeSettingsStore(preferences);

    expect(
      await store.load(),
      const AdminThemeSettings(
        mode: AdminThemeMode.dark,
        palette: AdminColorPalette.violet,
      ),
    );

    await store.save(
      const AdminThemeSettings(
        mode: AdminThemeMode.light,
        palette: AdminColorPalette.ocean,
      ),
    );
    expect(preferences.getString('admin_appearance'), 'light:ocean');
    expect(
      await store.load(),
      const AdminThemeSettings(
        mode: AdminThemeMode.light,
        palette: AdminColorPalette.ocean,
      ),
    );
  });

  test('reports malformed saved appearance values', () async {
    SharedPreferences.setMockInitialValues({
      'admin_appearance': 'unexpected:palette',
    });
    final preferences = await SharedPreferences.getInstance();
    final store = SharedPreferencesAdminThemeSettingsStore(preferences);

    expect(store.load(), throwsFormatException);
  });

  test('updates selected appearance only after persistence succeeds', () async {
    final store = _MemoryThemeSettingsStore(AdminThemeSettings.defaults);
    final controller = AdminThemeSettingsController(store: store);
    addTearDown(controller.dispose);
    var notifications = 0;
    controller.addListener(() => notifications++);

    await controller.setMode(AdminThemeMode.dark);
    await controller.setPalette(AdminColorPalette.terracotta);

    expect(controller.mode, AdminThemeMode.dark);
    expect(controller.palette, AdminColorPalette.terracotta);
    expect(store.settings.mode, AdminThemeMode.dark);
    expect(store.settings.palette, AdminColorPalette.terracotta);
    expect(notifications, 2);
  });
}
