import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:remindskuyy/core/constants/app_assets.dart';
import 'package:remindskuyy/core/routing/app_router.dart';
import 'package:remindskuyy/core/utils/formatters.dart';
import 'package:remindskuyy/core/widgets/home_shortcut_button.dart';
import 'package:remindskuyy/core/widgets/platform_rate_badge.dart';
import 'package:remindskuyy/data/models/debt_item.dart';
import 'package:remindskuyy/features/debts/controllers/debt_controller.dart';
import 'package:remindskuyy/features/navigation/pages/main_navigation_page.dart';

enum _DebtFilter { all, active, dueSoon, overdue, paid }

enum _DebtSort {
  dueDateAsc,
  dueDateDesc,
  monthlyCostDesc,
  monthlyCostAsc,
  progressDesc,
}

class DebtListPage extends StatefulWidget {
  const DebtListPage({super.key, required this.controller});

  final DebtController controller;

  @override
  State<DebtListPage> createState() => _DebtListPageState();
}

class _DebtListPageState extends State<DebtListPage> {
  static const Duration _searchDebounceDuration = Duration(milliseconds: 360);

  late final TextEditingController _searchController;
  Timer? _searchDebounce;
  _DebtFilter _selectedFilter = _DebtFilter.all;
  String? _selectedPlatform;
  _DebtSort _selectedSort = _DebtSort.dueDateAsc;
  bool _isSyncingFromRoute = false;
  String _lastRouteQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController()
      ..addListener(_handleSearchChanged);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController
      ..removeListener(_handleSearchChanged)
      ..dispose();
    super.dispose();
  }

  void _handleSearchChanged() {
    if (_isSyncingFromRoute) {
      return;
    }

    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(_searchDebounceDuration, _pushFiltersToRoute);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncFiltersFromRoute(GoRouterState.of(context).uri);
  }

  String get _searchQuery => _searchController.text.trim().toLowerCase();

  void _openForm(BuildContext context, {DebtItem? item}) {
    if (item == null) {
      context.goCreateDebt();
      return;
    }

    context.goEditDebt(item.id);
  }

  Future<void> _confirmDelete(BuildContext context, DebtItem item) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Hapus reminder?'),
          content: Text('Data ${item.debtorName} akan dihapus permanen.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );
    if (yes == true) {
      await widget.controller.deleteDebt(item.id);
    }
  }

  Future<void> _confirmDeletePlan(
    BuildContext context,
    _GroupedDebtPlan plan,
  ) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Hapus satu pinjaman?'),
          content: Text(
            'Semua cicilan ${plan.debtorName} (${plan.installments.length} bulan) akan dihapus.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Hapus Semua'),
            ),
          ],
        );
      },
    );
    if (yes == true) {
      await widget.controller.deleteDebtsByIds(
        plan.installments.map((item) => item.id).toList(),
      );
    }
  }

  Future<void> _showQuickAmountEditor(
    BuildContext context,
    DebtItem item,
  ) async {
    final controller = TextEditingController(
      text: _editableInstallmentAmount(item.monthlyCost),
    );

    final amount = await showDialog<double>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Edit nominal bulan ${item.installmentNumber}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.debtorName,
                style: Theme.of(dialogContext).textTheme.titleSmall,
              ),
              const SizedBox(height: 6),
              Text(
                'Masukkan nominal cicilan yang baru untuk bulan ini.',
                style: Theme.of(dialogContext).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Nominal cicilan',
                  hintText: 'Contoh: 120000',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () {
                final parsed = double.tryParse(
                  controller.text.trim().replaceAll(',', '.'),
                );
                if (parsed == null || parsed <= 0) {
                  return;
                }
                Navigator.of(dialogContext).pop(parsed);
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (amount == null) {
      return;
    }

    await widget.controller.updateDebt(item.copyWith(monthlyCost: amount));
    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Nominal cicilan bulan ${item.installmentNumber} diperbarui.',
        ),
      ),
    );
  }

  List<_GroupedDebtPlan> _buildPlans(List<DebtItem> items) {
    final grouped = <String, List<DebtItem>>{};
    for (final item in items) {
      final loanDateKey =
          '${item.loanDate.year}-${item.loanDate.month}-${item.loanDate.day}';
      final key =
          '${item.platform}|${item.debtorName}|$loanDateKey|${item.tenorMonths}|${item.createdAt.toIso8601String()}';
      grouped.putIfAbsent(key, () => []).add(item);
    }

    final plans = grouped.entries
        .map((entry) => _GroupedDebtPlan(entry.key, entry.value))
        .toList();

    for (final plan in plans) {
      plan.installments.sort(
        (a, b) => a.installmentNumber.compareTo(b.installmentNumber),
      );
    }

    plans.sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));
    return plans;
  }

  bool _matchesFilter(_GroupedDebtPlan plan, _DebtFilter filter) {
    final now = DateTime.now();
    final soonLimit = now.add(const Duration(days: 3));

    return switch (filter) {
      _DebtFilter.all => true,
      _DebtFilter.active => plan.installments.any((item) => !item.isPaid),
      _DebtFilter.dueSoon => plan.installments.any(
        (item) =>
            !item.isPaid &&
            item.dueDate.isAfter(now) &&
            item.dueDate.isBefore(soonLimit),
      ),
      _DebtFilter.overdue => plan.installments.any(
        (item) => !item.isPaid && item.dueDate.isBefore(now),
      ),
      _DebtFilter.paid => plan.installments.every((item) => item.isPaid),
    };
  }

  bool _matchesSearch(_GroupedDebtPlan plan) {
    if (_searchQuery.isEmpty) {
      return true;
    }

    final searchableText = [
      plan.debtorName,
      plan.installments.first.platform,
      for (final installment in plan.installments) installment.note ?? '',
    ].join(' ').toLowerCase();

    return searchableText.contains(_searchQuery);
  }

  List<_GroupedDebtPlan> _filterPlans(List<_GroupedDebtPlan> plans) {
    final filtered = plans.where((plan) {
      final matchesPlatform =
          _selectedPlatform == null ||
          _normalizedPlatform(plan.displayPlatform) == _selectedPlatform;

      return _matchesSearch(plan) &&
          _matchesFilter(plan, _selectedFilter) &&
          matchesPlatform;
    }).toList();

    filtered.sort((a, b) => _sortPlans(a, b, _selectedSort));
    return filtered;
  }

  int _countForFilter(List<_GroupedDebtPlan> plans, _DebtFilter filter) {
    return plans.where((plan) => _matchesFilter(plan, filter)).length;
  }

  int _sortPlans(_GroupedDebtPlan a, _GroupedDebtPlan b, _DebtSort sort) {
    return switch (sort) {
      _DebtSort.dueDateAsc => a.nextDueDate.compareTo(b.nextDueDate),
      _DebtSort.dueDateDesc => b.nextDueDate.compareTo(a.nextDueDate),
      _DebtSort.monthlyCostDesc => b.monthlyCost.compareTo(a.monthlyCost),
      _DebtSort.monthlyCostAsc => a.monthlyCost.compareTo(b.monthlyCost),
      _DebtSort.progressDesc => b.progress.compareTo(a.progress),
    };
  }

  List<String> _platformOptions(List<_GroupedDebtPlan> plans) {
    final options =
        plans
            .map((plan) => _normalizedPlatform(plan.displayPlatform))
            .toSet()
            .toList()
          ..sort();
    return options;
  }

  void _syncFiltersFromRoute(Uri uri) {
    _searchDebounce?.cancel();
    final routeQuery = uri.query;
    if (_lastRouteQuery == routeQuery) {
      return;
    }

    _lastRouteQuery = routeQuery;
    final nextSearch = uri.queryParameters['q'] ?? '';
    final nextPlatform = uri.queryParameters['platform'];
    final nextFilter = _filterFromName(uri.queryParameters['filter']);
    final nextSort = _sortFromName(uri.queryParameters['sort']);

    final shouldUpdate =
        _searchController.text != nextSearch ||
        _selectedPlatform != nextPlatform ||
        _selectedFilter != nextFilter ||
        _selectedSort != nextSort;

    if (!shouldUpdate) {
      return;
    }

    _isSyncingFromRoute = true;
    _searchController.value = _searchController.value.copyWith(
      text: nextSearch,
      selection: TextSelection.collapsed(offset: nextSearch.length),
      composing: TextRange.empty,
    );
    setState(() {
      _selectedPlatform = nextPlatform;
      _selectedFilter = nextFilter;
      _selectedSort = nextSort;
    });
    _isSyncingFromRoute = false;
  }

  Map<String, String> _currentQueryParameters() {
    final query = <String, String>{};
    final search = _searchController.text.trim();

    if (search.isNotEmpty) {
      query['q'] = search;
    }
    if (_selectedPlatform != null && _selectedPlatform!.isNotEmpty) {
      query['platform'] = _selectedPlatform!;
    }
    if (_selectedFilter != _DebtFilter.all) {
      query['filter'] = _selectedFilter.name;
    }
    if (_selectedSort != _DebtSort.dueDateAsc) {
      query['sort'] = _selectedSort.name;
    }

    return query;
  }

  void _pushFiltersToRoute() {
    _searchDebounce?.cancel();
    if (_isSyncingFromRoute) {
      return;
    }

    final currentQuery = GoRouterState.of(context).uri.queryParameters;
    final nextQuery = _currentQueryParameters();
    if (_sameQueryParameters(currentQuery, nextQuery)) {
      return;
    }

    _lastRouteQuery = Uri(queryParameters: nextQuery).query;
    context.goDebts(queryParameters: nextQuery.isEmpty ? null : nextQuery);
  }

  bool _sameQueryParameters(
    Map<String, String> current,
    Map<String, String> next,
  ) {
    if (current.length != next.length) {
      return false;
    }

    for (final entry in current.entries) {
      if (next[entry.key] != entry.value) {
        return false;
      }
    }

    return true;
  }

  void _setSort(_DebtSort value) {
    _searchDebounce?.cancel();
    if (_selectedSort == value) {
      return;
    }

    setState(() {
      _selectedSort = value;
    });
    _pushFiltersToRoute();
  }

  void _setPlatform(String? value) {
    _searchDebounce?.cancel();
    if (_selectedPlatform == value) {
      return;
    }

    setState(() {
      _selectedPlatform = value;
    });
    _pushFiltersToRoute();
  }

  void _setFilter(_DebtFilter value) {
    _searchDebounce?.cancel();
    if (_selectedFilter == value) {
      return;
    }

    setState(() {
      _selectedFilter = value;
    });
    _pushFiltersToRoute();
  }

  void _clearSearch() {
    if (_searchController.text.isEmpty) {
      return;
    }

    _searchDebounce?.cancel();
    _searchController.clear();
    _pushFiltersToRoute();
  }

  void _resetAdvancedFilters() {
    _searchDebounce?.cancel();
    _isSyncingFromRoute = true;
    _searchController.clear();
    _isSyncingFromRoute = false;
    setState(() {
      _selectedPlatform = null;
      _selectedSort = _DebtSort.dueDateAsc;
      _selectedFilter = _DebtFilter.all;
    });
    _pushFiltersToRoute();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final colorScheme = Theme.of(context).colorScheme;
        final textTheme = Theme.of(context).textTheme;
        final screenWidth = MediaQuery.sizeOf(context).width;
        final horizontalPadding = screenWidth >= 1100
            ? 24.0
            : screenWidth >= 700
            ? 20.0
            : 12.0;
        final safeBottom = MediaQuery.paddingOf(context).bottom;
        final fabBottomOffset =
            safeBottom +
            MainNavigationPage.navigationBarOuterMargin +
            MainNavigationPage.fabGapAboveNavigationBar;
        final contentBottomPadding =
            safeBottom +
            MainNavigationPage.navigationBarHeight +
            MainNavigationPage.navigationBarOuterMargin +
            86;
        final contentMaxWidth = screenWidth >= 1280
            ? 1000.0
            : screenWidth >= 900
            ? 860.0
            : double.infinity;
        final plans = _buildPlans(widget.controller.debts);
        final platformOptions = _platformOptions(plans);
        final filteredPlans = _filterPlans(plans);
        final hasSearch = _searchController.text.trim().isNotEmpty;
        final hasAdvancedFilters =
            _selectedPlatform != null ||
            _selectedSort != _DebtSort.dueDateAsc ||
            _selectedFilter != _DebtFilter.all ||
            hasSearch;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Cicilan & Reminder'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Center(child: HomeShortcutButton(compact: true)),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.bolt_rounded,
                        size: 16,
                        color: colorScheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${plans.length} pinjaman',
                        style: textTheme.labelMedium?.copyWith(
                          color: colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
          floatingActionButton: Padding(
            padding: EdgeInsets.only(bottom: fabBottomOffset),
            child: FloatingActionButton.extended(
              onPressed: () => _openForm(context),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Tambah Reminder'),
            ),
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: contentMaxWidth),
                child: widget.controller.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : CustomScrollView(
                        slivers: [
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              horizontalPadding,
                              10,
                              horizontalPadding,
                              0,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: _SummaryCard(
                                controller: widget.controller,
                                totalPlans: plans.length,
                              ),
                            ),
                          ),
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(
                              horizontalPadding,
                              16,
                              horizontalPadding,
                              0,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Cari & filter cepat',
                                        style: textTheme.titleMedium,
                                      ),
                                      const SizedBox(height: 12),
                                      TextField(
                                        controller: _searchController,
                                        decoration: InputDecoration(
                                          hintText:
                                              'Cari nama tagihan, platform, atau catatan',
                                          prefixIcon: const Icon(
                                            Icons.search_rounded,
                                          ),
                                          suffixIcon: hasSearch
                                              ? IconButton(
                                                  onPressed:
                                                      _searchController.clear,
                                                  icon: const Icon(
                                                    Icons.close_rounded,
                                                  ),
                                                )
                                              : null,
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      Row(
                                        children: [
                                          Expanded(
                                            child:
                                                DropdownButtonFormField<
                                                  _DebtSort
                                                >(
                                                  initialValue: _selectedSort,
                                                  decoration:
                                                      const InputDecoration(
                                                        labelText: 'Urutkan',
                                                      ),
                                                  items: _DebtSort.values
                                                      .map(
                                                        (sort) =>
                                                            DropdownMenuItem(
                                                              value: sort,
                                                              child: Text(
                                                                _sortLabel(
                                                                  sort,
                                                                ),
                                                              ),
                                                            ),
                                                      )
                                                      .toList(),
                                                  onChanged: (value) {
                                                    if (value == null) {
                                                      return;
                                                    }
                                                    _setSort(value);
                                                  },
                                                ),
                                          ),
                                          if (hasAdvancedFilters) ...[
                                            const SizedBox(width: 12),
                                            IconButton.filledTonal(
                                              onPressed: _resetAdvancedFilters,
                                              icon: const Icon(
                                                Icons.restart_alt_rounded,
                                              ),
                                              tooltip: 'Reset filter',
                                            ),
                                          ],
                                        ],
                                      ),
                                      if (platformOptions.isNotEmpty) ...[
                                        const SizedBox(height: 14),
                                        Text(
                                          'Platform',
                                          style: textTheme.titleSmall,
                                        ),
                                        const SizedBox(height: 10),
                                        SingleChildScrollView(
                                          scrollDirection: Axis.horizontal,
                                          child: Row(
                                            children: [
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  right: 8,
                                                ),
                                                child: ChoiceChip(
                                                  label: const Text(
                                                    'Semua platform',
                                                  ),
                                                  selected:
                                                      _selectedPlatform == null,
                                                  onSelected: (_) {
                                                    _setPlatform(null);
                                                  },
                                                ),
                                              ),
                                              for (final platform
                                                  in platformOptions)
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                        right: 8,
                                                      ),
                                                  child: ChoiceChip(
                                                    label: Text(platform),
                                                    selected:
                                                        _selectedPlatform ==
                                                        platform,
                                                    onSelected: (_) {
                                                      _setPlatform(platform);
                                                    },
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 14),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          for (final filter
                                              in _DebtFilter.values)
                                            ChoiceChip(
                                              label: Text(
                                                '${_filterLabel(filter)} (${_countForFilter(plans, filter)})',
                                              ),
                                              selected:
                                                  _selectedFilter == filter,
                                              onSelected: (_) {
                                                _setFilter(filter);
                                              },
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          SliverPersistentHeader(
                            pinned: true,
                            delegate: _StickyFilterHeaderDelegate(
                              height: 78,
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                  horizontalPadding,
                                  12,
                                  horizontalPadding,
                                  8,
                                ),
                                child: _StickyFilterBar(
                                  controller: widget.controller,
                                  selectedFilter: _selectedFilter,
                                  selectedPlatform: _selectedPlatform,
                                  resultCount: filteredPlans.length,
                                  hasAdvancedFilters: hasAdvancedFilters,
                                  onFilterSelected: (filter) {
                                    _setFilter(filter);
                                  },
                                  onReset: _resetAdvancedFilters,
                                ),
                              ),
                            ),
                          ),
                          if (plans.isEmpty)
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(
                                horizontalPadding,
                                8,
                                horizontalPadding,
                                contentBottomPadding,
                              ),
                              sliver: SliverToBoxAdapter(
                                child: _EmptyState(
                                  onCreate: () => _openForm(context),
                                ),
                              ),
                            )
                          else ...[
                            SliverPadding(
                              padding: EdgeInsets.fromLTRB(
                                horizontalPadding,
                                8,
                                horizontalPadding,
                                0,
                              ),
                              sliver: SliverToBoxAdapter(
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'Daftar pinjaman aktif',
                                        style: textTheme.titleLarge,
                                      ),
                                    ),
                                    Text(
                                      '${filteredPlans.length} hasil',
                                      style: textTheme.labelLarge?.copyWith(
                                        color: colorScheme.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SliverToBoxAdapter(
                              child: SizedBox(height: 12),
                            ),
                            if (filteredPlans.isEmpty)
                              SliverPadding(
                                padding: EdgeInsets.fromLTRB(
                                  horizontalPadding,
                                  0,
                                  horizontalPadding,
                                  contentBottomPadding,
                                ),
                                sliver: SliverToBoxAdapter(
                                  child: _FilteredEmptyState(
                                    key: ValueKey(
                                      'empty_${_selectedFilter.name}_${_searchController.text}',
                                    ),
                                    hasSearch: hasSearch,
                                    onClearSearch: _clearSearch,
                                  ),
                                ),
                              )
                            else
                              SliverPadding(
                                padding: EdgeInsets.fromLTRB(
                                  horizontalPadding,
                                  0,
                                  horizontalPadding,
                                  contentBottomPadding,
                                ),
                                sliver: SliverList.separated(
                                  itemCount: filteredPlans.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(height: 12),
                                  itemBuilder: (context, index) {
                                    final plan = filteredPlans[index];
                                    return _AnimatedPlanCard(
                                      index: index,
                                      child: _DebtPlanCard(
                                        controller: widget.controller,
                                        plan: plan,
                                        onEditInstallment: (item) =>
                                            _openForm(context, item: item),
                                        onQuickEditAmount: (item) =>
                                            _showQuickAmountEditor(
                                              context,
                                              item,
                                            ),
                                        onDeleteInstallment: (item) =>
                                            _confirmDelete(context, item),
                                        onDeletePlan: () =>
                                            _confirmDeletePlan(context, plan),
                                        onTogglePaid: (id, value) => widget
                                            .controller
                                            .togglePaid(id, value),
                                      ),
                                    );
                                  },
                                ),
                              ),
                          ],
                        ],
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}

String _filterLabel(_DebtFilter filter) {
  return switch (filter) {
    _DebtFilter.all => 'Semua',
    _DebtFilter.active => 'Aktif',
    _DebtFilter.dueSoon => 'Jatuh dekat',
    _DebtFilter.overdue => 'Terlambat',
    _DebtFilter.paid => 'Lunas',
  };
}

_DebtFilter _filterFromName(String? value) {
  return _DebtFilter.values.firstWhere(
    (filter) => filter.name == value,
    orElse: () => _DebtFilter.all,
  );
}

_DebtSort _sortFromName(String? value) {
  return _DebtSort.values.firstWhere(
    (sort) => sort.name == value,
    orElse: () => _DebtSort.dueDateAsc,
  );
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.controller, required this.totalPlans});

  final DebtController controller;
  final int totalPlans;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final totalOutstanding = controller.debts
        .where((item) => !item.isPaid)
        .fold<double>(0, (sum, item) => sum + item.monthlyCost);

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: LinearGradient(
          colors: [
            colorScheme.primary,
            Color.alphaBlend(
              colorScheme.secondary.withValues(alpha: 0.18),
              colorScheme.primary,
            ),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: 0.18),
            blurRadius: 26,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Kontrol semua cicilan dalam satu layar',
            style: textTheme.headlineSmall?.copyWith(
              color: colorScheme.onPrimary,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Pantau jumlah pinjaman, tagihan dekat, dan nominal aktif secara real-time.',
            style: textTheme.bodyLarge?.copyWith(
              color: colorScheme.onPrimary.withValues(alpha: 0.82),
            ),
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 520;
              final itemWidth = isCompact
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 24) / 3;

              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: itemWidth,
                    child: _SummaryItem(
                      label: 'Pinjaman',
                      value: '$totalPlans',
                      color: colorScheme.onPrimary,
                      icon: Icons.layers_outlined,
                    ),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: _SummaryItem(
                      label: 'Jatuh tempo ≤ 3 hari',
                      value: '${controller.dueSoonCount}',
                      color: colorScheme.onPrimary,
                      icon: Icons.timer_outlined,
                    ),
                  ),
                  SizedBox(
                    width: itemWidth,
                    child: _SummaryItem(
                      label: 'Nominal aktif',
                      value: formatRupiah(totalOutstanding),
                      color: colorScheme.onPrimary,
                      icon: Icons.payments_outlined,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 10),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: color.withValues(alpha: 0.82),
            ),
          ),
        ],
      ),
    );
  }
}

class _DebtPlanCard extends StatelessWidget {
  const _DebtPlanCard({
    required this.controller,
    required this.plan,
    required this.onEditInstallment,
    required this.onQuickEditAmount,
    required this.onDeleteInstallment,
    required this.onDeletePlan,
    required this.onTogglePaid,
  });

  final DebtController controller;
  final _GroupedDebtPlan plan;
  final ValueChanged<DebtItem> onEditInstallment;
  final ValueChanged<DebtItem> onQuickEditAmount;
  final ValueChanged<DebtItem> onDeleteInstallment;
  final VoidCallback onDeletePlan;
  final void Function(String id, bool paid) onTogglePaid;

  @override
  Widget build(BuildContext context) {
    final first = plan.installments.first;
    final paidCount = plan.installments.where((item) => item.isPaid).length;
    final progress = plan.installments.isEmpty
        ? 0.0
        : paidCount / plan.installments.length;
    final colorScheme = Theme.of(context).colorScheme;
    final displayPlatform = _displayPlatform(
      first.platform,
      '${first.debtorName} ${first.note ?? ''}',
    );
    final platformRate = first.platformRate;
    final allPaid = paidCount == plan.installments.length;
    final isOverdue = !allPaid && plan.nextDueDate.isBefore(DateTime.now());
    final statusColor = allPaid
        ? colorScheme.secondary
        : isOverdue
        ? colorScheme.error
        : colorScheme.primary;
    final statusText = allPaid
        ? 'Lunas'
        : isOverdue
        ? 'Perlu cek'
        : 'Aktif';

    return Card(
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.fromLTRB(16, 16, 10, 16),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          title: Row(
            children: [
              _PlatformLogo(
                platform: first.platform,
                hintText: '${first.debtorName} ${first.note ?? ''}',
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      first.debtorName,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pinjam ${formatDate(first.loanDate)} • ${plan.installments.length} cicilan',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _Pill(text: displayPlatform),
                    PlatformRateBadge(rate: platformRate, compact: true),
                    _Pill(text: '${first.tenorMonths} bulan'),
                    _Pill(text: plan.monthlyCostLabel),
                    if (plan.hasCustomAmounts)
                      _Pill(
                        text: 'Nominal fleksibel',
                        foregroundColor: colorScheme.tertiary,
                        backgroundColor: colorScheme.tertiary.withValues(
                          alpha: 0.12,
                        ),
                      ),
                    _Pill(
                      text: statusText,
                      foregroundColor: statusColor,
                      backgroundColor: statusColor.withValues(alpha: 0.12),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  '$paidCount/${plan.installments.length} cicilan lunas • Berikutnya ${formatDate(plan.nextDueDate)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 9,
                          backgroundColor: colorScheme.surfaceContainerHighest,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            statusColor,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '${(progress * 100).toStringAsFixed(0)}%',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ],
                ),
              ],
            ),
          ),
          trailing: PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'delete_plan') {
                onDeletePlan();
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'delete_plan',
                child: Text('Hapus Seluruh Cicilan'),
              ),
            ],
          ),
          children: [
            for (final item in plan.installments)
              _InstallmentRow(
                item: item,
                defaultMonthlyCost: plan.defaultMonthlyCost,
                isCustomAmount: plan.isCustomAmount(item),
                onEdit: () => onEditInstallment(item),
                onQuickEditAmount: () => onQuickEditAmount(item),
                onDelete: () => onDeleteInstallment(item),
                onTogglePaid: (value) => onTogglePaid(item.id, value),
              ),
          ],
        ),
      ),
    );
  }
}

String _sortLabel(_DebtSort sort) {
  return switch (sort) {
    _DebtSort.dueDateAsc => 'Tanggal terdekat',
    _DebtSort.dueDateDesc => 'Tanggal terjauh',
    _DebtSort.monthlyCostDesc => 'Nominal terbesar',
    _DebtSort.monthlyCostAsc => 'Nominal terkecil',
    _DebtSort.progressDesc => 'Progress tertinggi',
  };
}

String _normalizedPlatform(String value) {
  return value.trim().isEmpty ? 'Lainnya' : value.trim();
}

class _InstallmentRow extends StatelessWidget {
  const _InstallmentRow({
    required this.item,
    required this.defaultMonthlyCost,
    required this.isCustomAmount,
    required this.onEdit,
    required this.onQuickEditAmount,
    required this.onDelete,
    required this.onTogglePaid,
  });

  final DebtItem item;
  final double defaultMonthlyCost;
  final bool isCustomAmount;
  final VoidCallback onEdit;
  final VoidCallback onQuickEditAmount;
  final VoidCallback onDelete;
  final ValueChanged<bool> onTogglePaid;

  bool get _isOverdue => !item.isPaid && item.dueDate.isBefore(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final statusText = item.isPaid
        ? 'Lunas'
        : _isOverdue
        ? 'Terlambat'
        : 'Belum Lunas';

    final statusColor = item.isPaid
        ? Theme.of(context).colorScheme.primary
        : _isOverdue
        ? Theme.of(context).colorScheme.error
        : Theme.of(context).colorScheme.tertiary;
    final colorScheme = Theme.of(context).colorScheme;

    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.horizontal,
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          onEdit();
          return false;
        }
        if (direction == DismissDirection.endToStart) {
          onDelete();
          return false;
        }
        return false;
      },
      background: _SwipeActionBackground(
        alignment: Alignment.centerLeft,
        color: colorScheme.primary,
        icon: Icons.edit_rounded,
        label: 'Edit cicilan',
      ),
      secondaryBackground: _SwipeActionBackground(
        alignment: Alignment.centerRight,
        color: colorScheme.error,
        icon: Icons.delete_outline_rounded,
        label: 'Hapus cicilan',
      ),
      child: Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Cicilan ${item.installmentNumber}/${item.tenorMonths}',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formatRupiah(item.monthlyCost),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(value: item.isPaid, onChanged: onTogglePaid),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Pill(
                  text: statusText,
                  foregroundColor: statusColor,
                  backgroundColor: statusColor.withValues(alpha: 0.12),
                ),
                if (isCustomAmount)
                  _Pill(
                    text: 'Nominal diubah',
                    foregroundColor: colorScheme.tertiary,
                    backgroundColor: colorScheme.tertiary.withValues(
                      alpha: 0.12,
                    ),
                  ),
                _Pill(text: 'Jatuh tempo ${formatDate(item.dueDate)}'),
                _Pill(
                  text: 'Geser untuk aksi',
                  backgroundColor: colorScheme.primary.withValues(alpha: 0.10),
                  foregroundColor: colorScheme.primary,
                ),
              ],
            ),
            if (isCustomAmount) ...[
              const SizedBox(height: 10),
              Text(
                'Diubah dari ${formatRupiah(defaultMonthlyCost)} menjadi ${formatRupiah(item.monthlyCost)}.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if ((item.note ?? '').isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(
                item.note!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                OutlinedButton.icon(
                  onPressed: onQuickEditAmount,
                  icon: const Icon(Icons.edit_note_rounded, size: 18),
                  label: const Text('Edit nominal'),
                ),
                OutlinedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit detail'),
                ),
                OutlinedButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Hapus'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StickyFilterHeaderDelegate extends SliverPersistentHeaderDelegate {
  _StickyFilterHeaderDelegate({required this.height, required this.child});

  final double height;
  final Widget child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return child;
  }

  @override
  bool shouldRebuild(covariant _StickyFilterHeaderDelegate oldDelegate) {
    return oldDelegate.height != height || oldDelegate.child != child;
  }
}

class _StickyFilterBar extends StatelessWidget {
  const _StickyFilterBar({
    required this.controller,
    required this.selectedFilter,
    required this.selectedPlatform,
    required this.resultCount,
    required this.hasAdvancedFilters,
    required this.onFilterSelected,
    required this.onReset,
  });

  final DebtController controller;
  final _DebtFilter selectedFilter;
  final String? selectedPlatform;
  final int resultCount;
  final bool hasAdvancedFilters;
  final ValueChanged<_DebtFilter> onFilterSelected;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: colorScheme.surface.withValues(alpha: 0.96),
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: colorScheme.outlineVariant),
          boxShadow: [
            BoxShadow(
              color: colorScheme.shadow.withValues(alpha: 0.08),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: colorScheme.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$resultCount hasil',
                style: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(color: colorScheme.primary),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final filter in _DebtFilter.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(_filterLabel(filter)),
                        selected: selectedFilter == filter,
                        onSelected: (_) => onFilterSelected(filter),
                      ),
                    ),
                  if (selectedPlatform != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: PlatformRateBadge(
                        rate: controller.getPlatformRate(selectedPlatform!),
                        platform: selectedPlatform,
                        showPlatformName: true,
                      ),
                    ),
                ],
              ),
            ),
            if (hasAdvancedFilters) ...[
              const SizedBox(width: 8),
              IconButton(
                onPressed: onReset,
                tooltip: 'Reset filter',
                icon: const Icon(Icons.restart_alt_rounded),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SwipeActionBackground extends StatelessWidget {
  const _SwipeActionBackground({
    required this.alignment,
    required this.color,
    required this.icon,
    required this.label,
  });

  final Alignment alignment;
  final Color color;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      alignment: alignment,
      child: Row(
        mainAxisAlignment: alignment == Alignment.centerLeft
            ? MainAxisAlignment.start
            : MainAxisAlignment.end,
        children: [
          if (alignment == Alignment.centerRight)
            Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(color: Colors.white),
            ),
          if (alignment == Alignment.centerRight) const SizedBox(width: 8),
          Icon(icon, color: Colors.white),
          if (alignment == Alignment.centerLeft) const SizedBox(width: 8),
          if (alignment == Alignment.centerLeft)
            Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(color: Colors.white),
            ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, this.backgroundColor, this.foregroundColor});

  final String text;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: backgroundColor ?? colorScheme.secondaryContainer,
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: foregroundColor ?? colorScheme.onSecondaryContainer,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _AnimatedPlanCard extends StatelessWidget {
  const _AnimatedPlanCard({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duration = Duration(milliseconds: 220 + (index * 40).clamp(0, 240));

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, value, animatedChild) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 18),
            child: animatedChild,
          ),
        );
      },
      child: child,
    );
  }
}

class _FilteredEmptyState extends StatelessWidget {
  const _FilteredEmptyState({
    super.key,
    required this.hasSearch,
    required this.onClearSearch,
  });

  final bool hasSearch;
  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: colorScheme.secondary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Icon(
                hasSearch
                    ? Icons.search_off_rounded
                    : Icons.filter_alt_off_rounded,
                color: colorScheme.secondary,
                size: 30,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              hasSearch
                  ? 'Tidak ada hasil yang cocok'
                  : 'Belum ada pinjaman di filter ini',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(
              hasSearch
                  ? 'Coba kata kunci lain atau hapus pencarian untuk melihat semua data.'
                  : 'Pilih filter lain untuk melihat kelompok cicilan yang tersedia.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (hasSearch) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onClearSearch,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Reset pencarian'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PlatformLogo extends StatelessWidget {
  const _PlatformLogo({required this.platform, this.hintText});

  final String platform;
  final String? hintText;

  @override
  Widget build(BuildContext context) {
    final resolvedPlatform = _displayPlatform(platform, hintText ?? '');
    final logoAsset = _platformLogoAsset(resolvedPlatform);
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(10),
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        logoAsset,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Image.asset(
          AppAssets.appLogo,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Icon(
            _platformFallbackIcon(platform),
            size: 18,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

String _displayPlatform(String rawPlatform, String hintText) {
  final raw = rawPlatform.trim();
  if (raw.isNotEmpty && raw.toLowerCase() != 'lainnya') {
    return raw;
  }

  final guessed = _guessPlatformFromText(hintText);
  return guessed ?? 'Lainnya';
}

String? _guessPlatformFromText(String text) {
  final normalized = text.toLowerCase().replaceAll(' ', '');
  if (normalized.contains('shoppee') || normalized.contains('shopee')) {
    if (normalized.contains('pinjam')) {
      return 'Shopee Pinjam';
    }
    return 'Shopee PayLater';
  }
  if (normalized.contains('gopay') || normalized.contains('gojek')) {
    if (normalized.contains('pinjam')) {
      return 'GoPay Pinjam';
    }
    return 'GoPay Later';
  }
  if (normalized.contains('seabank') || normalized.contains('sea')) {
    return 'SeaBank';
  }
  if (normalized.contains('kredivo')) {
    return 'Kredivo';
  }
  if (normalized.contains('akulaku')) {
    return 'Akulaku';
  }
  return null;
}

String _platformLogoAsset(String platform) {
  final p = platform.toLowerCase().replaceAll(' ', '');
  if (p.contains('shoppee') || p.contains('shopee')) {
    if (p.contains('pinjam')) {
      return AppAssets.shopeePinjam;
    }
    if (p.contains('paylater') || p.contains('later')) {
      return AppAssets.shopeePayLater;
    }
    return AppAssets.shopeePayLater;
  }
  if (p.contains('gopay') || p.contains('gojek')) {
    if (p.contains('pinjam')) {
      return AppAssets.gopayPinjam;
    }
    if (p.contains('later')) {
      return AppAssets.gopayLater;
    }
    return AppAssets.gopayLater;
  }
  if (p.contains('sea') || p.contains('seabank')) {
    return AppAssets.seaBank;
  }
  return AppAssets.appLogo;
}

IconData _platformFallbackIcon(String platform) {
  final p = platform.toLowerCase();
  if (p.contains('shopee')) {
    return Icons.shopping_bag_outlined;
  }
  if (p.contains('gopay') || p.contains('gojek')) {
    return Icons.account_balance_wallet_outlined;
  }
  if (p.contains('kredivo') || p.contains('akulaku')) {
    return Icons.credit_card_outlined;
  }
  return Icons.apps_outlined;
}

class _GroupedDebtPlan {
  _GroupedDebtPlan(this.key, this.installments);

  final String key;
  final List<DebtItem> installments;

  DateTime get nextDueDate {
    final unpaid = installments.where((item) => !item.isPaid).toList();
    if (unpaid.isNotEmpty) {
      unpaid.sort((a, b) => a.dueDate.compareTo(b.dueDate));
      return unpaid.first.dueDate;
    }

    final sorted = [...installments]
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return sorted.first.dueDate;
  }

  String get debtorName => installments.first.debtorName;

  String get displayPlatform => _displayPlatform(
    installments.first.platform,
    '${installments.first.debtorName} ${installments.first.note ?? ''}',
  );

  double get defaultMonthlyCost {
    if (installments.isEmpty) {
      return 0;
    }

    final counts = <String, int>{};
    for (final item in installments) {
      final key = item.monthlyCost.toStringAsFixed(2);
      counts.update(key, (value) => value + 1, ifAbsent: () => 1);
    }

    final sorted = counts.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        if (byCount != 0) {
          return byCount;
        }
        return double.parse(a.key).compareTo(double.parse(b.key));
      });

    return double.parse(sorted.first.key);
  }

  double get monthlyCost => installments.fold<double>(
    0,
    (maxValue, item) =>
        item.monthlyCost > maxValue ? item.monthlyCost : maxValue,
  );

  bool get hasCustomAmounts {
    return installments.any((item) => isCustomAmount(item));
  }

  bool isCustomAmount(DebtItem item) {
    return (item.monthlyCost - defaultMonthlyCost).abs() > 0.009;
  }

  String get monthlyCostLabel {
    if (installments.isEmpty) {
      return formatRupiah(0);
    }

    final minValue = installments.fold<double>(
      installments.first.monthlyCost,
      (minCost, item) =>
          item.monthlyCost < minCost ? item.monthlyCost : minCost,
    );
    final maxValue = monthlyCost;
    if (minValue == maxValue) {
      return formatRupiah(maxValue);
    }

    return '${formatRupiah(minValue)} - ${formatRupiah(maxValue)}';
  }

  double get progress {
    if (installments.isEmpty) {
      return 0;
    }

    final paidCount = installments.where((item) => item.isPaid).length;
    return paidCount / installments.length;
  }
}

String _editableInstallmentAmount(double value) {
  final normalized = value
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'\.0+$'), '');
  return normalized.replaceFirst(RegExp(r'(\.\d*?)0+$'), r'$1');
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: colorScheme.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(
                Icons.event_note_rounded,
                size: 34,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Belum ada reminder',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Tambah data pertama kamu agar notifikasi jatuh tempo bisa aktif dan dashboard langsung terisi.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Checklist awal',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 10),
                  const _ChecklistItem(
                    icon: Icons.storefront_outlined,
                    text: 'Pilih platform pinjaman yang sesuai',
                  ),
                  const SizedBox(height: 8),
                  const _ChecklistItem(
                    icon: Icons.payments_outlined,
                    text: 'Masukkan nominal cicilan per bulan',
                  ),
                  const SizedBox(height: 8),
                  const _ChecklistItem(
                    icon: Icons.event_available_outlined,
                    text: 'Atur tanggal pinjam dan tenor',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add_circle_outline_rounded),
              label: const Text('Tambah reminder pertama'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChecklistItem extends StatelessWidget {
  const _ChecklistItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Icon(icon, size: 18, color: colorScheme.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
