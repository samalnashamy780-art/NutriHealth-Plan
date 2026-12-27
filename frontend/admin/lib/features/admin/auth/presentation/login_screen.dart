import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../data/auth_repository.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({required this.repository, super.key});

  final AuthRepository repository;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await widget.repository.login(
        email: _email.text.trim(),
        password: _password.text,
      );
      if (!mounted) return;
      context.go('/');
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode == 'ar'
        ? AdminLocale.ar
        : AdminLocale.en;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(AdminTokens.spacingLg),
            child: AdminSurfaceCard(
              padding: const EdgeInsets.all(AdminTokens.spacingXl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    AdminStrings.navLabel(locale, 'sign_in'),
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: AdminTokens.spacingMd),
                  TextField(
                    controller: _email,
                    decoration: InputDecoration(
                      labelText: AdminStrings.teamEmail(locale),
                      prefixIcon: const Icon(Icons.email_outlined),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    textDirection: TextDirection.ltr,
                  ),
                  const SizedBox(height: AdminTokens.spacingSm),
                  TextField(
                    controller: _password,
                    decoration: InputDecoration(
                      labelText: locale == AdminLocale.ar
                          ? 'كلمة المرور'
                          : 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                    ),
                    obscureText: true,
                    onSubmitted: (_) {
                      if (!_loading) _login();
                    },
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: AdminTokens.spacingSm),
                    Text(
                      _error!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: AdminTokens.spacingLg),
                  FilledButton(
                    onPressed: _loading ? null : _login,
                    child: Text(
                      _loading
                          ? (locale == AdminLocale.ar
                                ? 'جارٍ تسجيل الدخول...'
                                : 'Signing in...')
                          : AdminStrings.navLabel(locale, 'sign_in'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
