import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../../reference_data/data/data_release_repository.dart';
import '../../reference_data/domain/data_release.dart';

class ReviewQueueScreen extends StatefulWidget {
  const ReviewQueueScreen({required this.repository, super.key});

  final DataReleaseRepository repository;

  @override
  State<ReviewQueueScreen> createState() => _ReviewQueueScreenState();
}

class _ReviewQueueScreenState extends State<ReviewQueueScreen> {
  late Future<DataReleasePage> _releasesFuture;

  @override
  void initState() {
    super.initState();
    _releasesFuture = _loadQueue();
  }

  Future<DataReleasePage> _loadQueue() {
    return widget.repository.list(releaseStatus: 'in_review', perPage: 50);
  }

  void _refresh() {
    setState(() {
      _releasesFuture = _loadQueue();
    });
  }

  Future<void> _openRelease(DataRelease release) async {
    final changed = await context.push<bool>(
      '/data-releases/edit',
      extra: release,
    );
    if (changed == true && mounted) {
      _refresh();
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
      appBar: AppBar(
        title: Text(AdminStrings.navLabel(locale, 'review_queue')),
        actions: [
          IconButton(
            tooltip: AdminStrings.refresh(locale),
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<DataReleasePage>(
        future: _releasesFuture,
        builder: (context, snapshot) {
          return ListView(
            padding: const EdgeInsets.all(AdminTokens.spacingLg),
            children: [
              AdminSurfaceCard(
                padding: const EdgeInsets.all(AdminTokens.spacingMd),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AdminStrings.navLabel(locale, 'review_queue'),
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: AdminTokens.spacingXs),
                    Text(
                      AdminStrings.reviewQueueSubtitle(locale),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AdminTokens.spacingMd),
              if (snapshot.connectionState != ConnectionState.done)
                const Padding(
                  padding: EdgeInsets.all(AdminTokens.spacingXl),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (snapshot.hasError)
                AdminSurfaceCard(
                  padding: const EdgeInsets.all(AdminTokens.spacingMd),
                  child: Text(
                    '${AdminStrings.reviewQueueLoadError(locale)} ${snapshot.error}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.error,
                    ),
                  ),
                )
              else if (snapshot.data!.releases.isEmpty)
                AdminSurfaceCard(
                  padding: const EdgeInsets.all(AdminTokens.spacingXl),
                  child: Column(
                    children: [
                      Icon(
                        Icons.inbox_outlined,
                        size: 40,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: AdminTokens.spacingSm),
                      Text(
                        AdminStrings.reviewQueueEmpty(locale),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              else
                for (final release in snapshot.data!.releases) ...[
                  AdminSurfaceCard(
                    padding: const EdgeInsets.all(AdminTokens.spacingMd),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: AdminTokens.spacingSm,
                                runSpacing: AdminTokens.spacingXs,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    release.versionLabel,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  AdminStatusBadge(
                                    label: AdminStrings.inReviewStatus(locale),
                                    icon: Icons.pending_actions_outlined,
                                    tone: AdminStatusTone.warning,
                                  ),
                                ],
                              ),
                              const SizedBox(height: AdminTokens.spacingXs),
                              Text(
                                release.sourceName,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              if (release.notes != null &&
                                  release.notes!.trim().isNotEmpty) ...[
                                const SizedBox(height: AdminTokens.spacingXs),
                                Text(
                                  release.notes!,
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: AdminTokens.spacingSm),
                        FilledButton.tonalIcon(
                          onPressed: () => _openRelease(release),
                          icon: const Icon(Icons.rate_review_outlined),
                          label: Text(AdminStrings.openRelease(locale)),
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
