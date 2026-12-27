import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/localization/admin_strings.dart';
import '../../../../config/theme/admin_tokens.dart';
import '../../../../shared/widgets/admin/design_system.dart';
import '../../../../shared/widgets/admin/library_export_button.dart';
import '../../../../shared/widgets/admin/smart_data_toolbar.dart';
import '../data/allergen_repository.dart';
import '../domain/allergen.dart';

class AllergensScreen extends StatefulWidget {
  const AllergensScreen({required this.repository, super.key});

  final AllergenRepository repository;

  @override
  State<AllergensScreen> createState() => _AllergensScreenState();
}

class _AllergensScreenState extends State<AllergensScreen> {
  final _searchController = TextEditingController();
  late Future<AllergenPage> _page;
  String _query = '';
  bool? _activeFilter;
  String _sort = 'name';
  bool _descending = false;
  SmartDataView _view = SmartDataView.compactCards;

  @override
  void initState() {
    super.initState();
    _page = widget.repository.list();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _reload() {
    setState(() {
      _page = widget.repository.list();
    });
  }

  List<Allergen> _applyFilters(List<Allergen> items) {
    final q = _query.trim().toLowerCase();
    final filtered = items.where((item) {
      if (_activeFilter != null && item.isActive != _activeFilter) {
        return false;
      }
      if (q.isEmpty) return true;
      return item.nameAr.toLowerCase().contains(q) ||
          (item.nameEn?.toLowerCase().contains(q) ?? false) ||
          (item.allergenCode?.toLowerCase().contains(q) ?? false);
    }).toList();
    filtered.sort((a, b) {
      final cmp = switch (_sort) {
        'code' => (a.allergenCode ?? '').compareTo(b.allergenCode ?? ''),
        _ => a.nameAr.compareTo(b.nameAr),
      };
      return _descending ? -cmp : cmp;
    });
    return filtered;
  }

  Future<void> _openFilters(AdminLocale locale) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(AdminStrings.toolbarFilters(locale)),
          content: Wrap(
            spacing: AdminTokens.spacingXs,
            children: [
              ChoiceChip(
                label: Text(AdminStrings.filterAll(locale)),
                selected: _activeFilter == null,
                onSelected: (_) {
                  setState(() => _activeFilter = null);
                  setDialogState(() {});
                },
              ),
              ChoiceChip(
                label: Text(AdminStrings.teamStatusLabel(locale, 'active')),
                selected: _activeFilter == true,
                onSelected: (_) {
                  setState(() => _activeFilter = true);
                  setDialogState(() {});
                },
              ),
              ChoiceChip(
                label: Text(locale == AdminLocale.ar ? 'معطّل' : 'Inactive'),
                selected: _activeFilter == false,
                onSelected: (_) {
                  setState(() => _activeFilter = false);
                  setDialogState(() {});
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                setState(() => _activeFilter = null);
                Navigator.of(dialogContext).pop();
              },
              child: Text(AdminStrings.filterClear(locale)),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(AdminStrings.filterDone(locale)),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openEditor({Allergen? allergen}) async {
    final saved = await context.push<bool>(
      allergen == null ? '/allergens/new' : '/allergens/edit',
      extra: allergen,
    );
    if (saved == true && mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode == 'ar'
        ? AdminLocale.ar
        : AdminLocale.en;

    return Scaffold(
      appBar: AppBar(
        title: Text(AdminStrings.navLabel(locale, 'allergens')),
        actions: [
          IconButton(
            tooltip: AdminStrings.refresh(locale),
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
          const LibraryExportButton(section: 'allergens'),
          IconButton(
            tooltip: locale == AdminLocale.ar
                ? 'إضافة مسبب حساسية'
                : 'Create allergen',
            onPressed: () => _openEditor(),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: FutureBuilder<AllergenPage>(
        future: _page,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString()));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final allergens = _applyFilters(snapshot.data!.allergens);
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
                      setState(() {
                        _query = '';
                        _activeFilter = null;
                      });
                    },
                    onFilters: () => _openFilters(locale),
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
                    ],
                    onSortChanged: (v) => setState(() => _sort = v),
                    descending: _descending,
                    onDirectionChanged: () =>
                        setState(() => _descending = !_descending),
                    view: _view,
                    onViewChanged: (v) => setState(() => _view = v),
                    activeFilterCount: _activeFilter == null ? 0 : 1,
                    resultCountLabel: AdminStrings.dataSourceResultsCount(
                      locale,
                      allergens.length,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: allergens.isEmpty
                    ? Center(
                        child: Text(
                          locale == AdminLocale.ar
                              ? 'لا توجد مسببات حساسية مطابقة.'
                              : 'No matching allergens found.',
                        ),
                      )
                    : _buildResults(context, locale, allergens),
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
    List<Allergen> allergens,
  ) {
    if (_view == SmartDataView.table) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowHeight: 40,
          columns: [
            DataColumn(label: Text(AdminStrings.dataSourceSortName(locale))),
            DataColumn(label: Text(AdminStrings.dataSourceColumnCode(locale))),
            DataColumn(label: Text(locale == AdminLocale.ar ? 'الحالة' : 'Status')),
          ],
          rows: allergens
              .map(
                (a) => DataRow(
                  onSelectChanged: (_) => _openEditor(allergen: a),
                  cells: [
                    DataCell(
                      Text(a.nameEn == null ? a.nameAr : '${a.nameAr} • ${a.nameEn}'),
                    ),
                    DataCell(
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(a.allergenCode ?? ''),
                      ),
                    ),
                    DataCell(
                      AdminStatusBadge(
                        label: a.isActive
                            ? AdminStrings.commonActive(locale)
                            : AdminStrings.commonInactive(locale),
                        icon: a.isActive
                            ? Icons.check_circle_outline
                            : Icons.pause_circle_outline,
                        tone: a.isActive
                            ? AdminStatusTone.success
                            : AdminStatusTone.neutral,
                      ),
                    ),
                  ],
                ),
              )
              .toList(),
        ),
      );
    }

    final large = _view == SmartDataView.largeCards;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = large
            ? (constraints.maxWidth >= 720 ? 2 : 1)
            : (constraints.maxWidth >= 980
                  ? 3
                  : constraints.maxWidth >= 600
                  ? 2
                  : 1);
        return GridView.builder(
          padding: const EdgeInsets.symmetric(
            horizontal: AdminTokens.spacingMd,
            vertical: AdminTokens.spacingXs,
          ),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: AdminTokens.spacingSm,
            mainAxisSpacing: AdminTokens.spacingSm,
            childAspectRatio: large ? 2.1 : 3.0,
          ),
          itemCount: allergens.length,
          itemBuilder: (context, index) {
            final allergen = allergens[index];
            return AdminSurfaceCard(
              onTap: () => _openEditor(allergen: allergen),
              padding: const EdgeInsets.all(AdminTokens.spacingSm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    allergen.nameEn == null
                        ? allergen.nameAr
                        : '${allergen.nameAr} • ${allergen.nameEn}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    allergen.allergenCode ?? '—',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const Spacer(),
                  AdminStatusBadge(
                    label: allergen.isActive
                        ? AdminStrings.commonActive(locale)
                        : AdminStrings.commonInactive(locale),
                    icon: allergen.isActive
                        ? Icons.check_circle_outline
                        : Icons.pause_circle_outline,
                    tone: allergen.isActive
                        ? AdminStatusTone.success
                        : AdminStatusTone.neutral,
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
