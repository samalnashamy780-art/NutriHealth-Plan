import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../config/localization/admin_locale_settings.dart';
import '../../config/localization/admin_strings.dart';
import '../../config/theme/admin_color_palette.dart';
import '../../config/theme/admin_theme_settings.dart';
import '../../config/theme/admin_tokens.dart';
import '../../core/di/admin_providers.dart';
import '../../features/admin/auth/data/auth_repository.dart';
import '../../features/admin/dashboard/data/dashboard_repository.dart';
import '../../features/admin/dashboard/presentation/dashboard_section.dart';
import '../../shared/widgets/admin/design_system.dart';
import '../../shared/widgets/admin/library_export_button.dart';
import '../../shared/widgets/admin/library_export_path_controller.dart';

class _NavItem {
  const _NavItem({
    required this.key,
    required this.path,
    required this.icon,
    this.allowedRoles,
    this.matchPrefixes = const [],
  });

  final String key;
  final String path;
  final IconData icon;
  final Set<String>? allowedRoles;
  final List<String> matchPrefixes;

  bool isVisibleFor(String? role) {
    if (allowedRoles == null || role == null || role.isEmpty) {
      return true;
    }
    return allowedRoles!.contains(role);
  }

  bool isSelected(String currentPath) {
    if (path == '/') return currentPath == '/';
    if (currentPath.startsWith(path)) return true;
    return matchPrefixes.any(currentPath.startsWith);
  }
}

class _NavGroup {
  const _NavGroup({required this.key, required this.items});

  final String key;
  final List<_NavItem> items;
}

const _navGroups = <_NavGroup>[
  _NavGroup(
    key: 'overview',
    items: [_NavItem(key: 'home', path: '/', icon: Icons.map_outlined)],
  ),
  _NavGroup(
    key: 'foundation',
    items: [
      _NavItem(
        key: 'data_sources',
        path: '/data-sources',
        icon: Icons.source_outlined,
      ),
      _NavItem(
        key: 'measurement_units',
        path: '/measurement-units',
        icon: Icons.straighten_outlined,
      ),
      _NavItem(
        key: 'nutrients',
        path: '/nutrients',
        icon: Icons.science_outlined,
      ),
      _NavItem(
        key: 'food_groups',
        path: '/food-groups',
        icon: Icons.category_outlined,
      ),
    ],
  ),
  _NavGroup(
    key: 'health',
    items: [
      _NavItem(
        key: 'allergens',
        path: '/allergens',
        icon: Icons.coronavirus_outlined,
      ),
      _NavItem(
        key: 'health_conditions',
        path: '/health-conditions',
        icon: Icons.medical_services_outlined,
        matchPrefixes: ['/disease-stages'],
      ),
      _NavItem(
        key: 'health_indicators',
        path: '/health-indicators',
        icon: Icons.monitor_heart_outlined,
      ),
    ],
  ),
  _NavGroup(
    key: 'food',
    items: [
      _NavItem(
        key: 'food_items',
        path: '/food-items',
        icon: Icons.lunch_dining_outlined,
      ),
      _NavItem(key: 'dishes', path: '/dishes', icon: Icons.restaurant_outlined),
      _NavItem(key: 'recipes', path: '/recipes', icon: Icons.menu_book_outlined),
    ],
  ),
  _NavGroup(
    key: 'criteria',
    items: [
      _NavItem(
        key: 'criteria',
        path: '/criteria',
        icon: Icons.rule_folder_outlined,
      ),
      _NavItem(
        key: 'criteria_bench',
        path: '/criteria/test-bench',
        icon: Icons.science_rounded,
      ),
    ],
  ),
  _NavGroup(
    key: 'governance',
    items: [
      _NavItem(
        key: 'review_queue',
        path: '/review-queue',
        icon: Icons.pending_actions_outlined,
      ),
      _NavItem(
        key: 'compare_releases',
        path: '/data-releases/compare',
        icon: Icons.compare_arrows,
      ),
      _NavItem(
        key: 'import_release',
        path: '/data-releases/import',
        icon: Icons.upload_file_outlined,
        allowedRoles: {'data_editor', 'administrator'},
      ),
      _NavItem(
        key: 'data_releases',
        path: '/data-releases',
        icon: Icons.inventory_2_outlined,
      ),
    ],
  ),
  _NavGroup(
    key: 'system',
    items: [
      _NavItem(
        key: 'audit_events',
        path: '/audit-events',
        icon: Icons.history,
        allowedRoles: {'reviewer', 'administrator'},
      ),
      _NavItem(
        key: 'team',
        path: '/team',
        icon: Icons.manage_accounts_outlined,
        allowedRoles: {'administrator'},
      ),
    ],
  ),
];

class AdminNavigationShell extends StatefulWidget {
  const AdminNavigationShell({
    required this.child,
    required this.themeSettings,
    required this.localeSettings,
    required this.providers,
    super.key,
  });

  final Widget child;
  final AdminThemeSettingsController themeSettings;
  final AdminLocaleSettingsController localeSettings;
  final AdminProviders providers;

  @override
  State<AdminNavigationShell> createState() => _AdminNavigationShellState();
}

class _AdminNavigationShellState extends State<AdminNavigationShell> {
  final LibraryExportPathController _exportPathController =
      LibraryExportPathController();
  String? _role;
  bool _hasSession = false;
  String? _lastPath;

  @override
  void initState() {
    super.initState();
    _exportPathController.ensureLoaded();
  }

  @override
  void dispose() {
    _exportPathController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final path = GoRouterState.of(context).uri.path;
    if (path != _lastPath) {
      _lastPath = path;
      _refreshSession();
    }
  }

  Future<void> _refreshSession() async {
    final token = await widget.providers.sessionStore.readToken();
    final role = await widget.providers.sessionStore.readRole();
    if (!mounted) return;
    final hasSession = token != null && token.isNotEmpty;
    if (hasSession != _hasSession || role != _role) {
      setState(() {
        _hasSession = hasSession;
        _role = role;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final languageCode = Localizations.localeOf(context).languageCode;
    final locale = languageCode == 'ar' ? AdminLocale.ar : AdminLocale.en;
    final path = GoRouterState.of(context).uri.path;
    final isLoginRoute = path == '/login';

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 800;
        final content = path == '/'
            ? _LibraryMapHome(
                locale: locale,
                role: _role,
                hasSession: _hasSession,
                dashboardRepository: DashboardRepository(
                  apiConsumer: widget.providers.apiConsumer,
                ),
              )
            : widget.child;

        return LibraryExportScope(
          apiConsumer: widget.providers.apiConsumer,
          pathController: _exportPathController,
          child: Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: !isWide && !isLoginRoute,
            title: Text(AdminStrings.appTitle(locale)),
            actions: [
              if (_hasSession && _role != null && _role!.isNotEmpty)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    end: AdminTokens.spacingXs,
                  ),
                  child: Center(
                    child: Chip(
                      visualDensity: VisualDensity.compact,
                      avatar: const Icon(Icons.verified_user_outlined, size: 16),
                      label: Text(AdminStrings.roleLabel(locale, _role)),
                    ),
                  ),
                ),
              if (_hasSession && !isLoginRoute)
                IconButton(
                  tooltip: AdminStrings.changePassword(locale),
                  onPressed: () => _showChangePasswordDialog(context, locale),
                  icon: const Icon(Icons.password_outlined),
                ),
              _buildLanguageMenu(context, locale),
              IconButton(
                tooltip: AdminStrings.appearanceSettings(locale),
                onPressed: () => _showAppearanceSettings(context, locale),
                icon: const Icon(Icons.palette_outlined),
              ),
            ],
          ),
          drawer: (!isWide && !isLoginRoute)
              ? Drawer(
                  child: SafeArea(
                    child: _buildSidebarContent(
                      context: context,
                      locale: locale,
                      currentPath: path,
                      closeDrawerOnSelect: true,
                    ),
                  ),
                )
              : null,
          body: isLoginRoute
              ? content
              : isWide
              ? Row(
                  children: [
                    SizedBox(
                      width: 248,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          border: BorderDirectional(
                            end: BorderSide(
                              color: Theme.of(
                                context,
                              ).colorScheme.outlineVariant,
                            ),
                          ),
                        ),
                        child: _buildSidebarContent(
                          context: context,
                          locale: locale,
                          currentPath: path,
                          closeDrawerOnSelect: false,
                        ),
                      ),
                    ),
                    Expanded(child: content),
                  ],
                )
              : content,
        ),
        );
      },
    );
  }

  Widget _buildSidebarContent({
    required BuildContext context,
    required AdminLocale locale,
    required String currentPath,
    required bool closeDrawerOnSelect,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(
              horizontal: AdminTokens.spacingSm,
              vertical: AdminTokens.spacingSm,
            ),
            children: [
              for (final group in _navGroups) ...[
                if (group.items.any((item) => item.isVisibleFor(_role))) ...[
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      AdminTokens.spacingSm,
                      AdminTokens.spacingMd,
                      AdminTokens.spacingSm,
                      AdminTokens.spacingXs,
                    ),
                    child: Text(
                      AdminStrings.navGroup(locale, group.key),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  for (final item in group.items)
                    if (item.isVisibleFor(_role))
                      _SidebarTile(
                        icon: item.icon,
                        label: AdminStrings.navLabel(locale, item.key),
                        selected: item.isSelected(currentPath),
                        onTap: () {
                          if (closeDrawerOnSelect) {
                            Navigator.of(context).pop();
                          }
                          context.go(item.path);
                        },
                      ),
                ],
              ],
            ],
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.all(AdminTokens.spacingSm),
          child: _hasSession
              ? _SidebarTile(
                  icon: Icons.logout,
                  label: AdminStrings.navLabel(locale, 'sign_out'),
                  selected: false,
                  onTap: () {
                    if (closeDrawerOnSelect) {
                      Navigator.of(context).pop();
                    }
                    _confirmSignOut(context, locale);
                  },
                )
              : _SidebarTile(
                  icon: Icons.login,
                  label: AdminStrings.navLabel(locale, 'sign_in'),
                  selected: currentPath == '/login',
                  onTap: () {
                    if (closeDrawerOnSelect) {
                      Navigator.of(context).pop();
                    }
                    context.go('/login');
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildLanguageMenu(BuildContext context, AdminLocale locale) {
    return PopupMenuButton<AdminLanguageMode>(
      tooltip: AdminStrings.languageSettings(locale),
      icon: const Icon(Icons.language_outlined),
      initialValue: widget.localeSettings.mode,
      onSelected: (mode) => widget.localeSettings.setMode(mode),
      itemBuilder: (context) => [
        PopupMenuItem(
          value: AdminLanguageMode.system,
          child: _LanguageMenuRow(
            label: AdminStrings.languageSystem(locale),
            selected: widget.localeSettings.mode == AdminLanguageMode.system,
          ),
        ),
        PopupMenuItem(
          value: AdminLanguageMode.ar,
          child: _LanguageMenuRow(
            label: 'العربية',
            selected: widget.localeSettings.mode == AdminLanguageMode.ar,
          ),
        ),
        PopupMenuItem(
          value: AdminLanguageMode.en,
          child: _LanguageMenuRow(
            label: 'English',
            selected: widget.localeSettings.mode == AdminLanguageMode.en,
          ),
        ),
      ],
    );
  }

  Future<void> _showChangePasswordDialog(
    BuildContext context,
    AdminLocale locale,
  ) async {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();
    String? dialogError;
    bool submitting = false;

    final changed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(AdminStrings.changePassword(locale)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: currentController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: AdminStrings.currentPassword(locale),
                  ),
                ),
                const SizedBox(height: AdminTokens.spacingSm),
                TextField(
                  controller: newController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: AdminStrings.newPassword(locale),
                  ),
                ),
                const SizedBox(height: AdminTokens.spacingSm),
                TextField(
                  controller: confirmController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: AdminStrings.confirmNewPassword(locale),
                  ),
                ),
                if (dialogError != null) ...[
                  const SizedBox(height: AdminTokens.spacingSm),
                  Text(
                    dialogError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: submitting
                  ? null
                  : () => Navigator.of(dialogContext).pop(false),
              child: Text(AdminStrings.cancel(locale)),
            ),
            FilledButton(
              onPressed: submitting
                  ? null
                  : () async {
                      final current = currentController.text;
                      final next = newController.text;
                      final confirm = confirmController.text;
                      if (current.isEmpty ||
                          next.length < 8 ||
                          next != confirm) {
                        setDialogState(
                          () => dialogError =
                              AdminStrings.passwordValidationError(locale),
                        );
                        return;
                      }
                      setDialogState(() {
                        submitting = true;
                        dialogError = null;
                      });
                      final navigator = Navigator.of(dialogContext);
                      try {
                        final repo = AuthRepository(
                          apiConsumer: widget.providers.apiConsumer,
                          sessionStore: widget.providers.sessionStore,
                        );
                        await repo.changePassword(
                          currentPassword: current,
                          newPassword: next,
                          confirmPassword: confirm,
                        );
                        if (mounted) navigator.pop(true);
                      } catch (error) {
                        if (dialogContext.mounted) {
                          setDialogState(() {
                            submitting = false;
                            dialogError = error.toString();
                          });
                        }
                      }
                    },
              child: Text(AdminStrings.confirm(locale)),
            ),
          ],
        ),
      ),
    );

    currentController.dispose();
    newController.dispose();
    confirmController.dispose();

    if (changed == true && mounted) {
      setState(() {
        _hasSession = false;
        _role = null;
      });
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AdminStrings.passwordChangedMessage(locale))),
        );
        context.go('/login');
      }
    }
  }

  Future<void> _confirmSignOut(BuildContext context, AdminLocale locale) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(AdminStrings.signOutConfirmTitle(locale)),
        content: Text(AdminStrings.signOutConfirmBody(locale)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(AdminStrings.cancel(locale)),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(AdminStrings.navLabel(locale, 'sign_out')),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final authRepository = AuthRepository(
      apiConsumer: widget.providers.apiConsumer,
      sessionStore: widget.providers.sessionStore,
    );
    try {
      await authRepository.logout();
    } on Exception {
      await widget.providers.sessionStore.clear();
      widget.providers.apiConsumer.setAccessToken('');
    }
    if (!mounted) return;
    setState(() {
      _hasSession = false;
      _role = null;
    });
    if (context.mounted) {
      context.go('/login');
    }
  }

  void _showAppearanceSettings(BuildContext context, AdminLocale locale) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AnimatedBuilder(
        animation: widget.themeSettings,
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
                      selected: widget.themeSettings.mode == mode,
                      onSelected: (selected) {
                        if (!selected) return;
                        _saveAppearance(
                          context,
                          locale,
                          () => widget.themeSettings.setMode(mode),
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
                      selected: widget.themeSettings.palette == palette,
                      onSelected: (selected) {
                        if (!selected) return;
                        _saveAppearance(
                          context,
                          locale,
                          () => widget.themeSettings.setPalette(palette),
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

class _LanguageMenuRow extends StatelessWidget {
  const _LanguageMenuRow({required this.label, required this.selected});

  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          selected ? Icons.check : Icons.circle_outlined,
          size: 16,
          color: selected
              ? Theme.of(context).colorScheme.primary
              : Colors.transparent,
        ),
        const SizedBox(width: AdminTokens.spacingSm),
        Text(label),
      ],
    );
  }
}

class _SidebarTile extends StatelessWidget {
  const _SidebarTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: selected ? colorScheme.primaryContainer : Colors.transparent,
        borderRadius: BorderRadius.circular(AdminTokens.radiusInput),
        child: InkWell(
          borderRadius: BorderRadius.circular(AdminTokens.radiusInput),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AdminTokens.spacingSm,
              vertical: AdminTokens.spacingXs + 4,
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected
                      ? colorScheme.onPrimaryContainer
                      : colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AdminTokens.spacingSm),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: (selected
                            ? theme.textTheme.labelLarge
                            : theme.textTheme.bodyMedium)
                        ?.copyWith(
                          color: selected
                              ? colorScheme.onPrimaryContainer
                              : colorScheme.onSurface,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LibraryMapHome extends StatelessWidget {
  const _LibraryMapHome({
    required this.locale,
    required this.role,
    required this.hasSession,
    required this.dashboardRepository,
  });

  final AdminLocale locale;
  final String? role;
  final bool hasSession;
  final DashboardRepository dashboardRepository;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final steps = [
      for (final group in _navGroups)
        if (group.key != 'overview')
          for (final item in group.items)
            if (item.isVisibleFor(role)) item,
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AdminTokens.spacingLg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DashboardSection(
            repository: dashboardRepository,
            hasSession: hasSession,
          ),
          AdminSurfaceCard(
            padding: const EdgeInsets.all(AdminTokens.spacingLg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AdminStrings.foundation(locale),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(height: AdminTokens.spacingXs),
                Text(
                  AdminStrings.navLabel(locale, 'home'),
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: AdminTokens.spacingXs),
                Text(
                  AdminStrings.libraryMapSubtitle(locale),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AdminTokens.spacingMd),
                const LibraryExportButton(asFilledButton: true),
              ],
            ),
          ),
          const SizedBox(height: AdminTokens.spacingLg),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 960
                  ? 3
                  : constraints.maxWidth >= 560
                  ? 2
                  : 1;
              final spacing = AdminTokens.spacingMd;
              final itemWidth =
                  (constraints.maxWidth - (spacing * (columns - 1))) / columns;

              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (var i = 0; i < steps.length; i++)
                    SizedBox(
                      width: itemWidth,
                      child: _LibraryStepCard(
                        stepNumber: i + 1,
                        item: steps[i],
                        locale: locale,
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _LibraryStepCard extends StatelessWidget {
  const _LibraryStepCard({
    required this.stepNumber,
    required this.item,
    required this.locale,
  });

  final int stepNumber;
  final _NavItem item;
  final AdminLocale locale;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go(item.path),
        child: Padding(
          padding: const EdgeInsets.all(AdminTokens.spacingMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(item.icon, color: colorScheme.primary, size: 22),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AdminTokens.spacingSm,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(
                        AdminTokens.radiusInput,
                      ),
                    ),
                    child: Text(
                      AdminStrings.stepBadge(locale, stepNumber),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AdminTokens.spacingSm),
              Text(
                AdminStrings.navLabel(locale, item.key),
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: AdminTokens.spacingXs),
              Text(
                AdminStrings.libraryStepDescription(locale, item.key),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
