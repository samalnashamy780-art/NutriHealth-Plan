import 'package:flutter/material.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../../../../shared/widgets/admin/editor_guards.dart';
import '../data/team_account_repository.dart';
import '../domain/team_account.dart';

class TeamAccountsScreen extends StatefulWidget {
  const TeamAccountsScreen({required this.repository, super.key});

  final TeamAccountRepository repository;

  @override
  State<TeamAccountsScreen> createState() => _TeamAccountsScreenState();
}

class _TeamAccountsScreenState extends State<TeamAccountsScreen> {
  late Future<List<TeamAccount>> _accountsFuture;
  String? _error;

  @override
  void initState() {
    super.initState();
    _accountsFuture = widget.repository.list();
  }

  void _refresh() {
    setState(() {
      _error = null;
      _accountsFuture = widget.repository.list();
    });
  }

  Future<void> _updateStatus(
    TeamAccount account,
    String newStatus,
    AdminLocale locale,
  ) async {
    final confirmed = await confirmSensitiveAction(
      context,
      locale: locale,
      title: AdminStrings.teamStatusLabel(locale, newStatus),
      body: AdminStrings.teamStatusConfirmBody(locale, account.fullName),
      confirmLabel: AdminStrings.confirm(locale),
      destructive: newStatus == 'suspended' || newStatus == 'closed',
    );
    if (!confirmed || !mounted) return;
    try {
      await widget.repository.updateStatus(account.userId, newStatus);
      if (!mounted) return;
      _refresh();
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    }
  }

  Future<void> _openCreateDialog(AdminLocale locale) async {
    final nameController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    String selectedRole = 'data_editor';

    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(AdminStrings.teamCreateTitle(locale)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: AdminStrings.teamFullName(locale),
                  ),
                ),
                const SizedBox(height: AdminTokens.spacingSm),
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: AdminStrings.teamEmail(locale),
                  ),
                ),
                const SizedBox(height: AdminTokens.spacingSm),
                DropdownButtonFormField<String>(
                  initialValue: selectedRole,
                  decoration: InputDecoration(
                    labelText: AdminStrings.teamRole(locale),
                  ),
                  items: [
                    for (final role in const [
                      'data_editor',
                      'reviewer',
                      'administrator',
                    ])
                      DropdownMenuItem(
                        value: role,
                        child: Text(AdminStrings.roleLabel(locale, role)),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setDialogState(() => selectedRole = value);
                    }
                  },
                ),
                const SizedBox(height: AdminTokens.spacingSm),
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: AdminStrings.teamPassword(locale),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(AdminStrings.cancel(locale)),
            ),
            FilledButton(
              onPressed: () async {
                if (nameController.text.trim().isEmpty ||
                    emailController.text.trim().isEmpty ||
                    passwordController.text.length < 8) {
                  return;
                }
                final navigator = Navigator.of(dialogContext);
                try {
                  await widget.repository.create(
                    fullName: nameController.text.trim(),
                    email: emailController.text.trim(),
                    accountRole: selectedRole,
                    password: passwordController.text,
                  );
                  if (mounted) navigator.pop(true);
                } catch (error) {
                  if (mounted) setState(() => _error = error.toString());
                  if (mounted) navigator.pop(false);
                }
              },
              child: Text(AdminStrings.confirm(locale)),
            ),
          ],
        ),
      ),
    );
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    if (created == true && mounted) {
      _refresh();
    }
  }

  AdminStatusTone _statusTone(String status) {
    return switch (status) {
      'active' => AdminStatusTone.success,
      'suspended' => AdminStatusTone.warning,
      'closed' => AdminStatusTone.error,
      _ => AdminStatusTone.neutral,
    };
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode == 'ar'
        ? AdminLocale.ar
        : AdminLocale.en;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(AdminStrings.navLabel(locale, 'team')),
        actions: [
          IconButton(
            tooltip: AdminStrings.refresh(locale),
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: AdminStrings.teamCreateTitle(locale),
            onPressed: () => _openCreateDialog(locale),
            icon: const Icon(Icons.person_add_outlined),
          ),
        ],
      ),
      body: FutureBuilder<List<TeamAccount>>(
        future: _accountsFuture,
        builder: (context, snapshot) {
          return ListView(
            padding: const EdgeInsets.all(AdminTokens.spacingLg),
            children: [
              AdminSurfaceCard(
                padding: const EdgeInsets.all(AdminTokens.spacingMd),
                child: Text(
                  AdminStrings.teamNotice(locale),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: AdminTokens.spacingSm),
                Text(_error!, style: TextStyle(color: colorScheme.error)),
              ],
              const SizedBox(height: AdminTokens.spacingMd),
              if (snapshot.connectionState != ConnectionState.done)
                const Center(child: CircularProgressIndicator())
              else if (snapshot.hasError)
                AdminSurfaceCard(
                  padding: const EdgeInsets.all(AdminTokens.spacingMd),
                  child: Text(
                    snapshot.error.toString(),
                    style: TextStyle(color: colorScheme.error),
                  ),
                )
              else
                for (final account in snapshot.data ?? const <TeamAccount>[]) ...[
                  AdminSurfaceCard(
                    padding: const EdgeInsets.all(AdminTokens.spacingMd),
                    child: Wrap(
                      spacing: AdminTokens.spacingMd,
                      runSpacing: AdminTokens.spacingSm,
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              account.fullName,
                              style: theme.textTheme.titleMedium,
                            ),
                            if (account.email != null)
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  account.email!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            const SizedBox(height: AdminTokens.spacingXs),
                            Wrap(
                              spacing: AdminTokens.spacingXs,
                              children: [
                                AdminStatusBadge(
                                  label: AdminStrings.roleLabel(
                                    locale,
                                    account.accountRole,
                                  ),
                                  icon: Icons.badge_outlined,
                                  tone: AdminStatusTone.info,
                                ),
                                AdminStatusBadge(
                                  label: AdminStrings.teamStatusLabel(
                                    locale,
                                    account.accountStatus,
                                  ),
                                  icon: Icons.circle_outlined,
                                  tone: _statusTone(account.accountStatus),
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (account.accountStatus != 'closed')
                          Wrap(
                            spacing: AdminTokens.spacingXs,
                            children: [
                              if (account.accountStatus == 'active')
                                OutlinedButton(
                                  onPressed: () => _updateStatus(
                                    account,
                                    'suspended',
                                    locale,
                                  ),
                                  child: Text(
                                    AdminStrings.teamSuspend(locale),
                                  ),
                                )
                              else
                                OutlinedButton(
                                  onPressed: () => _updateStatus(
                                    account,
                                    'active',
                                    locale,
                                  ),
                                  child: Text(
                                    AdminStrings.teamReactivate(locale),
                                  ),
                                ),
                              TextButton(
                                onPressed: () =>
                                    _updateStatus(account, 'closed', locale),
                                child: Text(AdminStrings.teamClose(locale)),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AdminTokens.spacingSm),
                ],
            ],
          );
        },
      ),
    );
  }
}
