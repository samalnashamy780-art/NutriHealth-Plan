import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../../../../shared/widgets/admin/library_export_button.dart';
import '../../../../shared/widgets/admin/smart_data_toolbar.dart';
import '../data/recipe_repository.dart';
import '../domain/recipe.dart';

class RecipesScreen extends StatefulWidget {
  const RecipesScreen({required this.repository, super.key});

  final RecipeRepository repository;

  @override
  State<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends State<RecipesScreen> {
  final _searchController = TextEditingController();
  late Future<List<Recipe>> _recipes;
  String _query = '';
  String _sort = 'title';
  bool _descending = false;
  SmartDataView _view = SmartDataView.compactCards;

  @override
  void initState() {
    super.initState();
    _recipes = widget.repository.list();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _recipes = widget.repository.list();
    });
  }

  List<Recipe> _applyFilters(List<Recipe> items) {
    final q = _query.trim().toLowerCase();
    final filtered = items.where((r) {
      if (q.isEmpty) return true;
      return r.recipeTitleAr.toLowerCase().contains(q) ||
          (r.recipeTitleEn?.toLowerCase().contains(q) ?? false);
    }).toList();
    filtered.sort((a, b) {
      final cmp = switch (_sort) {
        'status' => a.approvalStatus.compareTo(b.approvalStatus),
        'version' => a.versionNo.compareTo(b.versionNo),
        _ => a.recipeTitleAr.compareTo(b.recipeTitleAr),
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

    return Scaffold(
      appBar: AppBar(
        title: Text(AdminStrings.navLabel(locale, 'recipes')),
        actions: [
          IconButton(
            tooltip: AdminStrings.refresh(locale),
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
          const LibraryExportButton(section: 'recipes'),
          IconButton(
            tooltip: locale == AdminLocale.ar ? 'إضافة وصفة' : 'Create recipe',
            onPressed: () async {
              final saved = await context.push<bool>('/recipes/new');
              if (saved == true && mounted) _reload();
            },
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: FutureBuilder<List<Recipe>>(
        future: _recipes,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString()));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final recipes = _applyFilters(snapshot.data!);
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
                        'title',
                        AdminStrings.dataSourceSortName(locale),
                      ),
                      SmartDataSortOption(
                        'status',
                        locale == AdminLocale.ar ? 'الحالة' : 'Status',
                      ),
                      SmartDataSortOption(
                        'version',
                        locale == AdminLocale.ar ? 'الإصدار' : 'Version',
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
                      recipes.length,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: recipes.isEmpty
                    ? Center(
                        child: Text(
                          locale == AdminLocale.ar
                              ? 'لا توجد وصفات.'
                              : 'No recipes',
                        ),
                      )
                    : _buildResults(context, locale, recipes),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildResults(
    BuildContext context,
    AdminLocale locale,
    List<Recipe> recipes,
  ) {
    if (_view == SmartDataView.table) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowHeight: 40,
          columns: [
            DataColumn(label: Text(AdminStrings.dataSourceSortName(locale))),
            DataColumn(
              label: Text(locale == AdminLocale.ar ? 'الإصدار' : 'Version'),
            ),
            DataColumn(
              label: Text(locale == AdminLocale.ar ? 'الحالة' : 'Status'),
            ),
          ],
          rows: recipes
              .map(
                (recipe) => DataRow(
                  onSelectChanged: (_) async {
                    final saved = await context.push<bool>(
                      '/recipes/${recipe.recipeId}/edit',
                    );
                    if (saved == true && mounted) _reload();
                  },
                  cells: [
                    DataCell(
                      Text(
                        recipe.recipeTitleEn == null
                            ? recipe.recipeTitleAr
                            : '${recipe.recipeTitleAr} • ${recipe.recipeTitleEn}',
                      ),
                    ),
                    DataCell(Text('v${recipe.versionNo}')),
                    DataCell(Text(recipe.approvalStatus)),
                  ],
                ),
              )
              .toList(),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: AdminTokens.spacingMd),
      itemCount: recipes.length,
      itemBuilder: (context, index) {
        final recipe = recipes[index];
        return Padding(
          padding: const EdgeInsets.only(bottom: AdminTokens.spacingXs),
          child: AdminSurfaceCard(
            onTap: () async {
              final saved = await context.push<bool>(
                '/recipes/${recipe.recipeId}/edit',
              );
              if (saved == true && mounted) _reload();
            },
            padding: const EdgeInsets.symmetric(
              horizontal: AdminTokens.spacingSm,
              vertical: AdminTokens.spacingXs,
            ),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                recipe.recipeTitleEn == null
                    ? recipe.recipeTitleAr
                    : '${recipe.recipeTitleAr} • ${recipe.recipeTitleEn}',
              ),
              subtitle: Text('v${recipe.versionNo} • ${recipe.approvalStatus}'),
            ),
          ),
        );
      },
    );
  }
}
