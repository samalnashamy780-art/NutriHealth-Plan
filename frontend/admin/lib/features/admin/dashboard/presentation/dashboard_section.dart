import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../data/dashboard_repository.dart';
import '../domain/dashboard_metrics.dart';

class DashboardSection extends StatefulWidget {
  const DashboardSection({
    required this.repository,
    required this.hasSession,
    super.key,
  });

  final DashboardRepository repository;
  final bool hasSession;

  @override
  State<DashboardSection> createState() => _DashboardSectionState();
}

class _DashboardSectionState extends State<DashboardSection> {
  Future<DashboardMetrics>? _metricsFuture;

  @override
  void initState() {
    super.initState();
    if (widget.hasSession) {
      _metricsFuture = widget.repository.fetch();
    }
  }

  @override
  void didUpdateWidget(covariant DashboardSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hasSession && !oldWidget.hasSession) {
      setState(() {
        _metricsFuture = widget.repository.fetch();
      });
    } else if (!widget.hasSession && oldWidget.hasSession) {
      setState(() {
        _metricsFuture = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.hasSession || _metricsFuture == null) {
      return const SizedBox.shrink();
    }
    final locale = Localizations.localeOf(context).languageCode == 'ar'
        ? AdminLocale.ar
        : AdminLocale.en;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return FutureBuilder<DashboardMetrics>(
      future: _metricsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.only(bottom: AdminTokens.spacingLg),
            child: LinearProgressIndicator(),
          );
        }
        if (snapshot.hasError || !snapshot.hasData) {
          return const SizedBox.shrink();
        }
        final m = snapshot.data!;
        final kpis = <(String, int, IconData)>[
          (
            AdminStrings.dashboardKpi(locale, 'food_items'),
            m.foodItems,
            Icons.lunch_dining_outlined,
          ),
          (
            AdminStrings.dashboardKpi(locale, 'recipes'),
            m.recipes,
            Icons.menu_book_outlined,
          ),
          (
            AdminStrings.dashboardKpi(locale, 'criteria'),
            m.criteria,
            Icons.rule_folder_outlined,
          ),
          (
            AdminStrings.dashboardKpi(locale, 'data_releases'),
            m.dataReleases,
            Icons.inventory_2_outlined,
          ),
          (
            AdminStrings.dashboardKpi(locale, 'pending_reviews'),
            m.pendingReviews,
            Icons.pending_actions_outlined,
          ),
          (
            AdminStrings.dashboardKpi(locale, 'users'),
            m.users,
            Icons.group_outlined,
          ),
        ];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 960
                    ? 3
                    : constraints.maxWidth >= 520
                    ? 2
                    : 1;
                final spacing = AdminTokens.spacingMd;
                final cardWidth =
                    (constraints.maxWidth - (spacing * (columns - 1))) /
                    columns;
                return Wrap(
                  spacing: spacing,
                  runSpacing: spacing,
                  children: [
                    for (final (label, value, icon) in kpis)
                      SizedBox(
                        width: cardWidth,
                        child: AdminSurfaceCard(
                          padding: const EdgeInsets.all(AdminTokens.spacingMd),
                          child: Row(
                            children: [
                              Icon(icon, color: colorScheme.primary),
                              const SizedBox(width: AdminTokens.spacingSm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      label,
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    Text(
                                      '$value',
                                      style: theme.textTheme.headlineMedium,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: AdminTokens.spacingMd),
            AdminSurfaceCard(
              padding: const EdgeInsets.all(AdminTokens.spacingMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    AdminStrings.dashboardQualityTitle(locale),
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: AdminTokens.spacingSm),
                  _QualityBar(
                    label: AdminStrings.dashboardQualityLabel(
                      locale,
                      'nutrients',
                    ),
                    ratio: m.nutrientsCompletionRatio,
                  ),
                  const SizedBox(height: AdminTokens.spacingSm),
                  _QualityBar(
                    label: AdminStrings.dashboardQualityLabel(
                      locale,
                      'portions',
                    ),
                    ratio: m.portionsCompletionRatio,
                  ),
                  const SizedBox(height: AdminTokens.spacingSm),
                  _QualityBar(
                    label: AdminStrings.dashboardQualityLabel(
                      locale,
                      'allergens',
                    ),
                    ratio: m.allergensCompletionRatio,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AdminTokens.spacingMd),
            AdminSurfaceCard(
              padding: const EdgeInsets.all(AdminTokens.spacingMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    AdminStrings.dashboardNeedsActionTitle(locale),
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: AdminTokens.spacingXs),
                  _ActionRow(
                    label: AdminStrings.dashboardActionLabel(
                      locale,
                      'missing_nutrients',
                    ),
                    count: m.foodItemsMissingNutrients,
                    onTap: () => context.go('/food-items'),
                  ),
                  const Divider(height: 1),
                  _ActionRow(
                    label: AdminStrings.dashboardActionLabel(
                      locale,
                      'missing_allergens',
                    ),
                    count: m.foodItemsMissingAllergens,
                    onTap: () => context.go('/food-items'),
                  ),
                  const Divider(height: 1),
                  _ActionRow(
                    label: AdminStrings.dashboardActionLabel(
                      locale,
                      'pending_reviews',
                    ),
                    count: m.pendingReviews,
                    onTap: () => context.go('/review-queue'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AdminTokens.spacingLg),
          ],
        );
      },
    );
  }
}

class _QualityBar extends StatelessWidget {
  const _QualityBar({required this.label, required this.ratio});

  final String label;
  final double ratio;

  @override
  Widget build(BuildContext context) {
    final percent = (ratio * 100).round();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
            Text('$percent%', style: theme.textTheme.labelLarge),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(AdminTokens.radiusInput),
          child: LinearProgressIndicator(value: ratio, minHeight: 8),
        ),
      ],
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.label,
    required this.count,
    required this.onTap,
  });

  final String label;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AdminTokens.spacingSm),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
            ),
            Text('$count', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(width: AdminTokens.spacingXs),
            const Icon(Icons.chevron_right, size: 18),
          ],
        ),
      ),
    );
  }
}
