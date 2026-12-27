import 'dart:async';

import 'package:flutter/material.dart';

import '../../../config/localization/admin_strings.dart';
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
    this.searchHint,
    this.resultCountLabel,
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
  final String? searchHint;
  final String? resultCountLabel;

  @override
  State<SmartDataToolbar> createState() => _SmartDataToolbarState();
}

class _SmartDataToolbarState extends State<SmartDataToolbar> {
  static const double _controlHeight = 36;
  Timer? _debounce;

  String get _sortLabel => widget.sortOptions
      .firstWhere(
        (option) => option.value == widget.sort,
        orElse: () => widget.sortOptions.first,
      )
      .label;

  @override
  void initState() {
    super.initState();
    widget.searchController.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(covariant SmartDataToolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.searchController != widget.searchController) {
      oldWidget.searchController.removeListener(_onTextChanged);
      widget.searchController.addListener(_onTextChanged);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    widget.searchController.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  void _handleSearchInput(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) widget.onSearch(value);
    });
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode == 'ar'
        ? AdminLocale.ar
        : AdminLocale.en;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasSearch = widget.searchController.text.isNotEmpty;
    final hasActiveFilters = widget.activeFilterCount > 0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 680;
        final searchField = SizedBox(
          height: _controlHeight,
          child: TextField(
            controller: widget.searchController,
            textInputAction: TextInputAction.search,
            onChanged: _handleSearchInput,
            onSubmitted: (value) {
              _debounce?.cancel();
              widget.onSearch(value);
            },
            style: theme.textTheme.bodySmall,
            decoration: InputDecoration(
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AdminTokens.spacingSm,
                vertical: 8,
              ),
              hintText: widget.searchHint ?? AdminStrings.toolbarSearch(locale),
              prefixIcon: const Icon(Icons.search, size: 18),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 34,
                minHeight: _controlHeight,
              ),
              suffixIcon: hasSearch
                  ? IconButton(
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.compact,
                      tooltip: AdminStrings.toolbarClearSearch(locale),
                      onPressed: () {
                        _debounce?.cancel();
                        widget.searchController.clear();
                        widget.onSearch('');
                      },
                      icon: const Icon(Icons.close, size: 16),
                    )
                  : null,
              suffixIconConstraints: const BoxConstraints(
                minWidth: 32,
                minHeight: _controlHeight,
              ),
            ),
          ),
        );

        final filterButton = SizedBox(
          height: _controlHeight,
          child: OutlinedButton.icon(
            onPressed: widget.onFilters,
            style: OutlinedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              minimumSize: const Size(0, _controlHeight),
              padding: const EdgeInsets.symmetric(
                horizontal: AdminTokens.spacingSm,
              ),
              backgroundColor: hasActiveFilters
                  ? colorScheme.primaryContainer
                  : null,
              foregroundColor: hasActiveFilters
                  ? colorScheme.onPrimaryContainer
                  : null,
              side: hasActiveFilters
                  ? BorderSide(color: colorScheme.primary)
                  : null,
            ),
            icon: const Icon(Icons.tune, size: 16),
            label: Text(
              hasActiveFilters
                  ? '${AdminStrings.toolbarFilters(locale)} (${widget.activeFilterCount})'
                  : AdminStrings.toolbarFilters(locale),
              style: theme.textTheme.labelMedium,
            ),
          ),
        );

        final sortButton = PopupMenuButton<String>(
          tooltip: AdminStrings.toolbarSort(locale),
          initialValue: widget.sort,
          onSelected: widget.onSortChanged,
          itemBuilder: (context) => widget.sortOptions
              .map(
                (option) => PopupMenuItem(
                  value: option.value,
                  child: Row(
                    children: [
                      Icon(
                        option.value == widget.sort
                            ? Icons.check
                            : Icons.circle_outlined,
                        size: 16,
                        color: option.value == widget.sort
                            ? colorScheme.primary
                            : Colors.transparent,
                      ),
                      const SizedBox(width: AdminTokens.spacingXs),
                      Text(option.label),
                    ],
                  ),
                ),
              )
              .toList(),
          child: Container(
            height: _controlHeight,
            padding: const EdgeInsets.symmetric(
              horizontal: AdminTokens.spacingSm,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AdminTokens.radiusInput),
              border: Border.all(
                color: colorScheme.primary.withValues(alpha: 0.62),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.sort, size: 16, color: colorScheme.primary),
                const SizedBox(width: 4),
                Text(
                  _sortLabel,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colorScheme.primary,
                  ),
                ),
                Icon(
                  Icons.arrow_drop_down,
                  size: 16,
                  color: colorScheme.primary,
                ),
              ],
            ),
          ),
        );

        final directionButton = SizedBox(
          width: _controlHeight,
          height: _controlHeight,
          child: IconButton.outlined(
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            tooltip: widget.descending
                ? AdminStrings.toolbarDescending(locale)
                : AdminStrings.toolbarAscending(locale),
            onPressed: widget.onDirectionChanged,
            icon: Icon(
              widget.descending ? Icons.arrow_downward : Icons.arrow_upward,
              size: 16,
            ),
          ),
        );

        final viewSwitch = SizedBox(
          height: _controlHeight,
          child: SegmentedButton<SmartDataView>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              visualDensity: VisualDensity.compact,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: const EdgeInsets.symmetric(horizontal: 6),
            ),
            segments: [
              ButtonSegment(
                value: SmartDataView.largeCards,
                icon: const Icon(Icons.view_day_outlined, size: 16),
                tooltip: AdminStrings.toolbarLargeCards(locale),
              ),
              ButtonSegment(
                value: SmartDataView.compactCards,
                icon: const Icon(Icons.grid_view, size: 16),
                tooltip: AdminStrings.toolbarCompactCards(locale),
              ),
              ButtonSegment(
                value: SmartDataView.table,
                icon: const Icon(Icons.table_rows, size: 16),
                tooltip: AdminStrings.toolbarTable(locale),
              ),
            ],
            selected: {widget.view},
            onSelectionChanged: (values) => widget.onViewChanged(values.single),
          ),
        );

        final clearButton = SizedBox(
          width: _controlHeight,
          height: _controlHeight,
          child: IconButton(
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.compact,
            tooltip: AdminStrings.toolbarClearAll(locale),
            onPressed: hasSearch || hasActiveFilters ? widget.onClear : null,
            icon: const Icon(Icons.restart_alt, size: 18),
          ),
        );

        final countBadge = widget.resultCountLabel == null
            ? null
            : Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: AdminTokens.spacingXs,
                ),
                child: Text(
                  widget.resultCountLabel!,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              );

        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: searchField),
                  const SizedBox(width: 4),
                  clearButton,
                ],
              ),
              const SizedBox(height: AdminTokens.spacingXs),
              Wrap(
                spacing: AdminTokens.spacingXs,
                runSpacing: AdminTokens.spacingXs,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  filterButton,
                  sortButton,
                  directionButton,
                  viewSwitch,
                  ?countBadge,
                ],
              ),
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: searchField),
            ?countBadge,
            const SizedBox(width: AdminTokens.spacingXs),
            filterButton,
            const SizedBox(width: AdminTokens.spacingXs),
            sortButton,
            const SizedBox(width: AdminTokens.spacingXs),
            directionButton,
            const SizedBox(width: AdminTokens.spacingXs),
            viewSwitch,
            const SizedBox(width: 4),
            clearButton,
          ],
        );
      },
    );
  }
}
