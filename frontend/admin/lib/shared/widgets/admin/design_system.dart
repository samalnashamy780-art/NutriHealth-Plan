import 'package:flutter/material.dart';

import '../../../config/theme/admin_tokens.dart';

enum AdminStatusTone { neutral, success, warning, error, info }

class AdminPrimaryButton extends StatelessWidget {
  const AdminPrimaryButton({
    required this.label,
    this.icon,
    this.onPressed,
    super.key,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    if (icon == null) {
      return FilledButton(onPressed: onPressed, child: Text(label));
    }
    return FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
  }
}

class AdminSecondaryButton extends StatelessWidget {
  const AdminSecondaryButton({
    required this.label,
    this.icon,
    this.onPressed,
    super.key,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    if (icon == null) {
      return OutlinedButton(onPressed: onPressed, child: Text(label));
    }
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
  }
}

class AdminSurfaceCard extends StatelessWidget {
  const AdminSurfaceCard({
    required this.child,
    this.padding = const EdgeInsets.all(AdminTokens.spacingLg),
    this.onTap,
    this.color,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: color,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(
              onTap: onTap,
              child: Padding(padding: padding, child: child),
            ),
    );
  }
}

class AdminStatusBadge extends StatelessWidget {
  const AdminStatusBadge({
    required this.label,
    required this.icon,
    required this.tone,
    super.key,
  });

  final String label;
  final IconData icon;
  final AdminStatusTone tone;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final foreground = switch (tone) {
      AdminStatusTone.neutral => Theme.of(context).colorScheme.onSurfaceVariant,
      AdminStatusTone.success =>
        isDark ? AdminTokens.successOnDark : AdminTokens.success,
      AdminStatusTone.warning =>
        isDark ? AdminTokens.warningOnDark : AdminTokens.warning,
      AdminStatusTone.error =>
        isDark ? AdminTokens.errorOnDark : AdminTokens.error,
      AdminStatusTone.info =>
        isDark ? AdminTokens.infoOnDark : AdminTokens.info,
    };
    final background = switch (tone) {
      AdminStatusTone.neutral => Theme.of(
        context,
      ).colorScheme.surfaceContainerHighest,
      AdminStatusTone.success =>
        isDark
            ? foreground.withValues(alpha: 0.16)
            : AdminTokens.successSurface,
      AdminStatusTone.warning =>
        isDark
            ? foreground.withValues(alpha: 0.16)
            : AdminTokens.warningSurface,
      AdminStatusTone.error =>
        isDark ? foreground.withValues(alpha: 0.16) : AdminTokens.errorSurface,
      AdminStatusTone.info =>
        isDark ? foreground.withValues(alpha: 0.16) : AdminTokens.infoSurface,
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AdminTokens.spacingSm,
        vertical: AdminTokens.spacingXxs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AdminTokens.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: AdminTokens.spacingXxs),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: foreground),
          ),
        ],
      ),
    );
  }
}

class AdminSectionHeader extends StatelessWidget {
  const AdminSectionHeader({required this.title, this.action, super.key});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        ?action,
      ],
    );
  }
}

class AdminPageHeader extends StatelessWidget {
  const AdminPageHeader({
    required this.title,
    this.subtitle,
    this.actions,
    this.icon,
    super.key,
  });

  final String title;
  final String? subtitle;
  final List<Widget>? actions;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(
        AdminTokens.isCompact(context)
            ? AdminTokens.spacingSm
            : AdminTokens.spacingLg,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < AdminTokens.breakpointTablet;
          final theme = Theme.of(context);
          final heading = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (icon != null) ...[
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: context.adminSelection,
                    borderRadius: BorderRadius.circular(
                      AdminTokens.radiusInput,
                    ),
                  ),
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(icon, color: context.adminPrimary, size: 24),
                  ),
                ),
                const SizedBox(width: AdminTokens.spacingMd),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: compact
                          ? theme.textTheme.headlineSmall
                          : theme.textTheme.headlineMedium,
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: AdminTokens.spacingXs),
                      Text(
                        subtitle!,
                        style: compact
                            ? theme.textTheme.bodyMedium
                            : theme.textTheme.bodyLarge,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
          final actionBlock = actions == null || actions!.isEmpty
              ? null
              : Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AdminTokens.spacingSm,
                  runSpacing: AdminTokens.spacingXs,
                  children: actions!,
                );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                heading,
                if (actionBlock != null) ...[
                  const SizedBox(height: AdminTokens.spacingMd),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: actionBlock,
                  ),
                ],
              ],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(child: heading),
              if (actionBlock != null) ...[
                const SizedBox(width: AdminTokens.spacingMd),
                Align(
                  alignment: AlignmentDirectional.topEnd,
                  child: actionBlock,
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class AdminDialog extends StatelessWidget {
  const AdminDialog({
    required this.title,
    required this.child,
    this.actions,
    this.icon,
    this.subtitle,
    this.width,
    this.showCloseButton = false,
    super.key,
  });

  final Widget title;
  final Widget child;
  final List<Widget>? actions;
  final IconData? icon;
  final Widget? subtitle;
  final double? width;
  final bool showCloseButton;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final screenWidth = MediaQuery.sizeOf(context).width;
    final compact = screenWidth < AdminTokens.breakpointTablet;
    final inset = compact ? AdminTokens.spacingSm : AdminTokens.spacingLg;
    final maxWidth = screenWidth > inset * 2
        ? screenWidth - inset * 2
        : screenWidth;

    return Dialog(
      clipBehavior: Clip.antiAlias,
      insetPadding: EdgeInsets.symmetric(
        horizontal: inset,
        vertical: compact ? AdminTokens.spacingSm : AdminTokens.spacingLg,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: width == null || width! > maxWidth ? maxWidth : width!,
          maxHeight:
              MediaQuery.sizeOf(context).height -
              (compact ? AdminTokens.spacingLg * 2 : AdminTokens.spacingXl * 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: context.adminBorder)),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: compact
                      ? AdminTokens.spacingSm
                      : AdminTokens.spacingLg,
                  vertical: compact
                      ? AdminTokens.spacingSm
                      : AdminTokens.spacingMd,
                ),
                child: Row(
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 20, color: context.adminPrimary),
                      const SizedBox(width: AdminTokens.spacingSm),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          DefaultTextStyle(
                            style: theme.textTheme.titleMedium!.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                            child: title,
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: AdminTokens.spacingXxs),
                            DefaultTextStyle(
                              style: theme.textTheme.bodySmall!,
                              child: subtitle!,
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (showCloseButton)
                      IconButton(
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).closeButtonTooltip,
                        visualDensity: VisualDensity.compact,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close),
                      ),
                  ],
                ),
              ),
            ),
            Flexible(
              fit: FlexFit.loose,
              child: Padding(
                padding: EdgeInsets.all(
                  compact ? AdminTokens.spacingSm : AdminTokens.spacingLg,
                ),
                child: child,
              ),
            ),
            if (actions != null && actions!.isNotEmpty)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  compact ? AdminTokens.spacingSm : AdminTokens.spacingLg,
                  0,
                  compact ? AdminTokens.spacingSm : AdminTokens.spacingLg,
                  compact ? AdminTokens.spacingSm : AdminTokens.spacingMd,
                ),
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: AdminTokens.spacingSm,
                  runSpacing: AdminTokens.spacingXs,
                  children: actions!,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class AdminPageTable extends StatelessWidget {
  const AdminPageTable({required this.header, required this.child, super.key});

  final Widget header;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.adminSurface,
      padding: const EdgeInsets.all(AdminTokens.spacingXs),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.adminBackground,
          border: Border.all(color: context.adminBorder),
          borderRadius: BorderRadius.circular(AdminTokens.radiusCard),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AdminTokens.radiusCard),
          child: Column(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: context.adminBorder),
                  ),
                ),
                child: header,
              ),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}
