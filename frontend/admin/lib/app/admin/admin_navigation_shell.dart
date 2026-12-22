import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../config/localization/admin_strings.dart';
import '../../config/theme/admin_color_palette.dart';
import '../../config/theme/admin_theme_settings.dart';
import '../../config/theme/admin_tokens.dart';
import '../../shared/widgets/admin/design_system.dart';

class AdminNavigationShell extends StatelessWidget {
  const AdminNavigationShell({
    required this.child,
    required this.themeSettings,
    super.key,
  });

  final Widget child;
  final AdminThemeSettingsController themeSettings;

  @override
  Widget build(BuildContext context) {
    final languageCode = Localizations.localeOf(context).languageCode;
    final locale = languageCode == 'ar' ? AdminLocale.ar : AdminLocale.en;
    final path = GoRouterState.of(context).uri.path;
    final selectedIndex = path.startsWith('/measurement-units')
        ? 1
        : path.startsWith('/food-groups')
        ? 2
        : path.startsWith('/dishes')
        ? 3
        : path.startsWith('/recipes')
        ? 4
        : path.startsWith('/food-items')
        ? 5
        : path.startsWith('/nutrients')
        ? 6
        : path.startsWith('/health-indicators')
        ? 7
        : path.startsWith('/health-conditions') ||
              path.startsWith('/disease-stages')
        ? 8
        : path.startsWith('/allergens')
        ? 9
        : path.startsWith('/data-sources')
        ? 10
        : path.startsWith('/data-releases')
        ? 11
        : path.startsWith('/criteria')
        ? 12
        : path.startsWith('/audit-events')
        ? 13
        : path == '/login'
        ? 14
        : 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(AdminStrings.appTitle(locale)),
        actions: [
          IconButton(
            tooltip: AdminStrings.appearanceSettings(locale),
            onPressed: () => _showAppearanceSettings(context, locale),
            icon: const Icon(Icons.palette_outlined),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final foundation = Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: AdminSurfaceCard(
                padding: const EdgeInsets.all(AdminTokens.spacingXl),
                child: Text(
                  AdminStrings.foundation(locale),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
            ),
          );

          if (constraints.maxWidth < 800) {
            return path == '/' ? foundation : child;
          }

          return Row(
            children: [
              NavigationRail(
                selectedIndex: selectedIndex,
                labelType: NavigationRailLabelType.all,
                scrollable: true,
                onDestinationSelected: (index) {
                  if (index == 1) {
                    context.go('/measurement-units');
                  } else if (index == 2) {
                    context.go('/food-groups');
                  } else if (index == 3) {
                    context.go('/dishes');
                  } else if (index == 4) {
                    context.go('/recipes');
                  } else if (index == 5) {
                    context.go('/food-items');
                  } else if (index == 6) {
                    context.go('/nutrients');
                  } else if (index == 7) {
                    context.go('/health-indicators');
                  } else if (index == 8) {
                    context.go('/health-conditions');
                  } else if (index == 9) {
                    context.go('/allergens');
                  } else if (index == 10) {
                    context.go('/data-sources');
                  } else if (index == 11) {
                    context.go('/data-releases');
                  } else if (index == 12) {
                    context.go('/criteria');
                  } else if (index == 13) {
                    context.go('/audit-events');
                  } else if (index == 14) {
                    context.go('/login');
                  } else {
                    context.go('/');
                  }
                },
                destinations: [
                  NavigationRailDestination(
                    icon: const Icon(Icons.foundation_outlined),
                    label: Text(AdminStrings.foundation(locale)),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.straighten_outlined),
                    label: const Text('Measurement units'),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.category_outlined),
                    label: const Text('Food groups'),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.restaurant_outlined),
                    label: const Text('Dishes'),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.menu_book_outlined),
                    label: const Text('Recipes'),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.lunch_dining_outlined),
                    label: const Text('Food items'),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.science_outlined),
                    label: Text(AdminStrings.nutrients(locale)),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.monitor_heart_outlined),
                    label: const Text('Health indicators'),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.medical_services_outlined),
                    label: const Text('Health conditions'),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.coronavirus_outlined),
                    label: const Text('Allergens'),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.source_outlined),
                    label: Text(AdminStrings.dataSources(locale)),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.inventory_2_outlined),
                    label: Text(AdminStrings.dataReleases(locale)),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.rule_folder_outlined),
                    label: Text(AdminStrings.criteria(locale)),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.history),
                    label: const Text('Audit'),
                  ),
                  NavigationRailDestination(
                    icon: const Icon(Icons.login),
                    label: const Text('Sign in'),
                  ),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(child: path == '/' ? foundation : child),
            ],
          );
        },
      ),
    );
  }

  void _showAppearanceSettings(BuildContext context, AdminLocale locale) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AnimatedBuilder(
        animation: themeSettings,
        builder: (context, _) => AlertDialog(
          title: Text(AdminStrings.appearanceSettings(locale)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  AdminStrings.appearanceMode(locale),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AdminTokens.spacingSm),
                Wrap(
                  spacing: AdminTokens.spacingXs,
                  runSpacing: AdminTokens.spacingXs,
                  children: AdminThemeMode.values.map((mode) {
                    return ChoiceChip(
                      avatar: Icon(_themeModeIcon(mode), size: 18),
                      label: Text(
                        AdminStrings.appearanceModeName(locale, mode),
                      ),
                      selected: themeSettings.mode == mode,
                      onSelected: (selected) {
                        if (!selected) return;
                        _saveAppearance(
                          context,
                          locale,
                          () => themeSettings.setMode(mode),
                        );
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: AdminTokens.spacingLg),
                Text(
                  AdminStrings.appearancePalette(locale),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AdminTokens.spacingSm),
                Wrap(
                  spacing: AdminTokens.spacingXs,
                  runSpacing: AdminTokens.spacingXs,
                  children: AdminColorPalette.values.map((palette) {
                    return ChoiceChip(
                      avatar: CircleAvatar(
                        radius: 8,
                        backgroundColor: palette.seedColor,
                      ),
                      label: Text(AdminStrings.paletteName(locale, palette)),
                      selected: themeSettings.palette == palette,
                      onSelected: (selected) {
                        if (!selected) return;
                        _saveAppearance(
                          context,
                          locale,
                          () => themeSettings.setPalette(palette),
                        );
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(AdminStrings.close(locale)),
            ),
          ],
        ),
      ),
    );
  }

  IconData _themeModeIcon(AdminThemeMode mode) {
    return switch (mode) {
      AdminThemeMode.system => Icons.settings_brightness_outlined,
      AdminThemeMode.light => Icons.light_mode_outlined,
      AdminThemeMode.dark => Icons.dark_mode_outlined,
    };
  }

  Future<void> _saveAppearance(
    BuildContext context,
    AdminLocale locale,
    Future<void> Function() save,
  ) async {
    try {
      await save();
    } on Exception catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${AdminStrings.appearanceSaveError(locale)} $error'),
        ),
      );
    }
  }
}
