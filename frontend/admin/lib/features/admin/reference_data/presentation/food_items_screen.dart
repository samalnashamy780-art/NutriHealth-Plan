import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../../../../shared/widgets/admin/library_export_button.dart';
import '../../../../shared/widgets/admin/smart_data_toolbar.dart';
import '../data/food_item_repository.dart';
import '../domain/food_item.dart';
import 'food_items_cubit.dart';

class FoodItemsScreen extends StatefulWidget {
  const FoodItemsScreen({required this.repository, super.key});

  final FoodItemRepository repository;

  @override
  State<FoodItemsScreen> createState() => _FoodItemsScreenState();
}

class _FoodItemsScreenState extends State<FoodItemsScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  String _sort = 'name';
  bool _descending = false;
  SmartDataView _view = SmartDataView.compactCards;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openEditor(BuildContext context, {FoodItem? item}) async {
    final saved = await context.push<bool>(
      item == null ? '/food-items/new' : '/food-items/edit',
      extra: item,
    );
    if (saved == true && context.mounted) {
      await context.read<FoodItemsCubit>().load();
    }
  }

  List<FoodItem> _applyFilters(List<FoodItem> items) {
    final q = _query.trim().toLowerCase();
    final filtered = items.where((item) {
      if (q.isEmpty) return true;
      return item.nameAr.toLowerCase().contains(q) ||
          (item.nameEn?.toLowerCase().contains(q) ?? false) ||
          (item.foodCode?.toLowerCase().contains(q) ?? false);
    }).toList();
    filtered.sort((a, b) {
      final cmp = switch (_sort) {
        'code' => (a.foodCode ?? '').compareTo(b.foodCode ?? ''),
        'status' => a.releaseStatus.compareTo(b.releaseStatus),
        _ => a.nameAr.compareTo(b.nameAr),
      };
      return _descending ? -cmp : cmp;
    });
    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode == 'ar'
        ? AdminLocale.ar
        : AdminLocale.en;

    return BlocProvider(
      create: (_) => FoodItemsCubit(repository: widget.repository)..load(),
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(AdminStrings.navLabel(locale, 'food_items')),
            actions: [
              IconButton(
                tooltip: AdminStrings.refresh(locale),
                onPressed: () => context.read<FoodItemsCubit>().load(),
                icon: const Icon(Icons.refresh),
              ),
              const LibraryExportButton(section: 'food_items'),
              IconButton(
                tooltip: locale == AdminLocale.ar ? 'إضافة صنف' : 'Create',
                onPressed: () => _openEditor(context),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          body: BlocBuilder<FoodItemsCubit, FoodItemsState>(
            builder: (context, state) {
              if (state.loading) {
                return const Center(child: CircularProgressIndicator());
              }
              if (state.error != null) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AdminTokens.spacingMd),
                    child: AdminSurfaceCard(child: Text(state.error!)),
                  ),
                );
              }
              final items = _applyFilters(state.items);
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AdminTokens.spacingMd,
                      AdminTokens.spacingSm,
                      AdminTokens.spacingMd,
                      AdminTokens.spacingXs,
                    ),
                    child: AdminSurfaceCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AdminTokens.spacingSm,
                        vertical: 6,
                      ),
                      child: SmartDataToolbar(
                        searchController: _searchController,
                        onSearch: (v) => setState(() => _query = v),
                        onClear: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        onFilters: () {},
                        sort: _sort,
                        sortOptions: [
                          SmartDataSortOption(
                            'name',
                            AdminStrings.dataSourceSortName(locale),
                          ),
                          SmartDataSortOption(
                            'code',
                            AdminStrings.dataSourceColumnCode(locale),
                          ),
                          SmartDataSortOption(
                            'status',
                            locale == AdminLocale.ar ? 'الحالة' : 'Status',
                          ),
                        ],
                        onSortChanged: (v) => setState(() => _sort = v),
                        descending: _descending,
                        onDirectionChanged: () =>
                            setState(() => _descending = !_descending),
                        view: _view,
                        onViewChanged: (v) => setState(() => _view = v),
                        activeFilterCount: 0,
                        resultCountLabel: AdminStrings.dataSourceResultsCount(
                          locale,
                          items.length,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: items.isEmpty
                        ? Center(
                            child: Text(
                              locale == AdminLocale.ar
                                  ? 'لا توجد أصناف غذائية.'
                                  : 'No food items',
                            ),
                          )
                        : _buildResults(context, locale, items),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildResults(
    BuildContext context,
    AdminLocale locale,
    List<FoodItem> items,
  ) {
    if (_view == SmartDataView.table) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowHeight: 40,
          columns: [
            DataColumn(label: Text(AdminStrings.dataSourceSortName(locale))),
            DataColumn(label: Text(AdminStrings.dataSourceColumnCode(locale))),
            DataColumn(label: Text(locale == AdminLocale.ar ? 'الإصدار' : 'Release')),
            DataColumn(label: Text(locale == AdminLocale.ar ? 'الحالة' : 'Status')),
          ],
          rows: items
              .map(
                (item) => DataRow(
                  onSelectChanged: (_) => _openEditor(context, item: item),
                  cells: [
                    DataCell(Text(item.nameAr)),
                    DataCell(
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(item.foodCode ?? '-'),
                      ),
                    ),
                    DataCell(Text(item.dataReleaseVersion)),
                    DataCell(Text(item.releaseStatus)),
                  ],
                ),
              )
              .toList(),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: AdminTokens.spacingMd),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final releaseTone = switch (item.releaseStatus.toLowerCase()) {
          'draft' => AdminStatusTone.warning,
          'published' => AdminStatusTone.success,
          'archived' => AdminStatusTone.neutral,
          'rejected' => AdminStatusTone.error,
          _ => AdminStatusTone.info,
        };
        return Padding(
          padding: const EdgeInsets.only(bottom: AdminTokens.spacingXs),
          child: AdminSurfaceCard(
            onTap: () => _openEditor(context, item: item),
            padding: const EdgeInsets.all(AdminTokens.spacingSm),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.nameAr,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item.foodCode ?? '-'} • ${item.dataReleaseVersion}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Wrap(
                  spacing: AdminTokens.spacingXs,
                  runSpacing: AdminTokens.spacingXs,
                  children: [
                    AdminStatusBadge(
                      label: '${item.dataReleaseVersion} · ${item.releaseStatus}',
                      icon: Icons.inventory_2_outlined,
                      tone: releaseTone,
                    ),
                    AdminStatusBadge(
                      label: item.isActive ? 'Active' : 'Inactive',
                      icon: item.isActive
                          ? Icons.check_circle_outline
                          : Icons.pause_circle_outline,
                      tone: item.isActive
                          ? AdminStatusTone.success
                          : AdminStatusTone.neutral,
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
