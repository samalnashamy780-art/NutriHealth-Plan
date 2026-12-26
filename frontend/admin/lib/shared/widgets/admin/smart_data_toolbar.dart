import 'package:flutter/material.dart';

import '../../../config/theme/admin_tokens.dart';

enum SmartDataView { largeCards, compactCards, table }

class SmartDataSortOption {
  const SmartDataSortOption(this.value, this.label);

  final String value;
  final String label;
}

class SmartDataToolbar extends StatefulWidget {
  const SmartDataToolbar({
    required this.searchController,
    required this.onSearch,
    required this.onClear,
    required this.onFilters,
    required this.sort,
    required this.sortOptions,
    required this.onSortChanged,
    required this.descending,
    required this.onDirectionChanged,
    required this.view,
    required this.onViewChanged,
    required this.activeFilterCount,
    super.key,
  });

  final TextEditingController searchController;
  final ValueChanged<String> onSearch;
  final VoidCallback onClear;
  final VoidCallback onFilters;
  final String sort;
  final List<SmartDataSortOption> sortOptions;
  final ValueChanged<String> onSortChanged;
  final bool descending;
  final VoidCallback onDirectionChanged;
  final SmartDataView view;
  final ValueChanged<SmartDataView> onViewChanged;
  final int activeFilterCount;

  @override
  State<SmartDataToolbar> createState() => _SmartDataToolbarState();
}

class _SmartDataToolbarState extends State<SmartDataToolbar> {
  String get _sortLabel => widget.sortOptions
      .firstWhere(
        (option) => option.value == widget.sort,
        orElse: () => widget.sortOptions.first,
      )
      .label;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 760;
        return Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 40,
                child: TextField(
                  controller: widget.searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: widget.onSearch,
                  decoration: const InputDecoration(
                    isDense: true,
                    hintText: 'Search',
                    prefixIcon: Icon(Icons.search, size: 20),
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AdminTokens.spacingSm),
            if (!narrow) ...[
              OutlinedButton.icon(
                onPressed: widget.onFilters,
                icon: const Icon(Icons.tune, size: 18),
                label: Text(
                  widget.activeFilterCount == 0
                      ? 'Filters'
                      : 'Filters (${widget.activeFilterCount})',
                ),
              ),
              const SizedBox(width: AdminTokens.spacingXs),
              PopupMenuButton<String>(
                tooltip: 'Sort',
                onSelected: widget.onSortChanged,
                itemBuilder: (context) => widget.sortOptions
                    .map(
                      (option) => PopupMenuItem(
                        value: option.value,
                        child: Text(option.label),
                      ),
                    )
                    .toList(),
                child: OutlinedButton.icon(
                  onPressed: null,
                  icon: const Icon(Icons.sort, size: 18),
                  label: Text(_sortLabel),
                ),
              ),
              IconButton(
                tooltip: widget.descending ? 'Descending' : 'Ascending',
                onPressed: widget.onDirectionChanged,
                icon: Icon(
                  widget.descending ? Icons.arrow_downward : Icons.arrow_upward,
                ),
              ),
              SegmentedButton<SmartDataView>(
                segments: const [
                  ButtonSegment(
                    value: SmartDataView.largeCards,
                    icon: Icon(Icons.view_day_outlined),
                    tooltip: 'Large cards',
                  ),
                  ButtonSegment(
                    value: SmartDataView.compactCards,
                    icon: Icon(Icons.grid_view),
                    tooltip: 'Compact cards',
                  ),
                  ButtonSegment(
                    value: SmartDataView.table,
                    icon: Icon(Icons.table_rows),
                    tooltip: 'Table',
                  ),
                ],
                selected: {widget.view},
                onSelectionChanged: (values) =>
                    widget.onViewChanged(values.single),
              ),
              const SizedBox(width: AdminTokens.spacingXs),
              IconButton(
                tooltip: 'Clear search and filters',
                onPressed: widget.onClear,
                icon: const Icon(Icons.restart_alt),
              ),
            ] else
              PopupMenuButton<String>(
                tooltip: 'Toolbar actions',
                icon: const Icon(Icons.more_horiz),
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'filters', child: Text('Filters')),
                  const PopupMenuItem(value: 'sort', child: Text('Sort')),
                  const PopupMenuItem(
                    value: 'large',
                    child: Text('Large cards'),
                  ),
                  const PopupMenuItem(
                    value: 'compact',
                    child: Text('Compact cards'),
                  ),
                  const PopupMenuItem(value: 'table', child: Text('Table')),
                  const PopupMenuItem(value: 'clear', child: Text('Clear all')),
                ],
                onSelected: (value) async {
                  switch (value) {
                    case 'filters':
                      widget.onFilters();
                    case 'sort':
                      final selected = await showMenu<String>(
                        context: context,
                        position: const RelativeRect.fromLTRB(1000, 80, 0, 0),
                        items: widget.sortOptions
                            .map(
                              (option) => PopupMenuItem(
                                value: option.value,
                                child: Text(option.label),
                              ),
                            )
                            .toList(),
                      );
                      if (selected != null) widget.onSortChanged(selected);
                    case 'large':
                      widget.onViewChanged(SmartDataView.largeCards);
                    case 'compact':
                      widget.onViewChanged(SmartDataView.compactCards);
                    case 'table':
                      widget.onViewChanged(SmartDataView.table);
                    case 'clear':
                      widget.onClear();
                  }
                },
              ),
          ],
        );
      },
    );
  }
}
