import 'package:flutter/material.dart';
import 'package:remindskuyy/core/utils/formatters.dart';
import 'package:remindskuyy/data/models/debt_item.dart';
import 'package:remindskuyy/features/debts/controllers/debt_controller.dart';
import 'package:remindskuyy/features/debts/pages/debt_form_page.dart';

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
  late final TextEditingController _searchController;
  _DebtFilter _selectedFilter = _DebtFilter.all;
  String? _selectedPlatform;
  _DebtSort _selectedSort = _DebtSort.dueDateAsc;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController()
      ..addListener(_handleSearchChanged);
  }

  @override
  void dispose() {
    _searchController
      ..removeListener(_handleSearchChanged)
      ..dispose();
    super.dispose();
  }

  void _handleSearchChanged() {
    setState(() {});
  }

  String get _searchQuery => _searchController.text.trim().toLowerCase();

  Future<void> _openForm(BuildContext context, {DebtItem? item}) async {
    final result = await Navigator.of(context).push<DebtItem>(
      MaterialPageRoute(builder: (_) => DebtFormPage(initial: item)),
    );
    if (result == null) {
      return;
    }

    if (item == null) {
      await widget.controller.addDebt(result);
      return;
    }

    await widget.controller.updateDebt(result);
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

  List<_GroupedDebtPlan> _buildPlans(List<DebtItem> items) {
    final grouped = <String, List<DebtItem>>{};
    for (final item in items) {
      final loanDateKey =
          '${item.loanDate.year}-${item.loanDate.month}-${item.loanDate.day}';
      final key =
          '${item.platform}|${item.debtorName}|$loanDateKey|${item.tenorMonths}|${item.monthlyCost}|${item.createdAt.toIso8601String()}';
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

  void _resetAdvancedFilters() {
    setState(() {
      _selectedPlatform = null;
      _selectedSort = _DebtSort.dueDateAsc;
      _selectedFilter = _DebtFilter.all;
    });
    _searchController.clear();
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
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openForm(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Tambah Reminder'),
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: contentMaxWidth),
                child: widget.controller.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          10,
                          horizontalPadding,
                          110,
                        ),
                        children: [
                          _SummaryCard(
                            controller: widget.controller,
                            totalPlans: plans.length,
                          ),
                          const SizedBox(height: 16),
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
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
                                            DropdownButtonFormField<_DebtSort>(
                                              initialValue: _selectedSort,
                                              decoration: const InputDecoration(
                                                labelText: 'Urutkan',
                                              ),
                                              items: _DebtSort.values
                                                  .map(
                                                    (sort) => DropdownMenuItem(
                                                      value: sort,
                                                      child: Text(
                                                        _sortLabel(sort),
                                                      ),
                                                    ),
                                                  )
                                                  .toList(),
                                              onChanged: (value) {
                                                if (value == null) {
                                                  return;
                                                }
                                                setState(() {
                                                  _selectedSort = value;
                                                });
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
                                                setState(() {
                                                  _selectedPlatform = null;
                                                });
                                              },
                                            ),
                                          ),
                                          for (final platform
                                              in platformOptions)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                right: 8,
                                              ),
                                              child: ChoiceChip(
                                                label: Text(platform),
                                                selected:
                                                    _selectedPlatform ==
                                                    platform,
                                                onSelected: (_) {
                                                  setState(() {
                                                    _selectedPlatform =
                                                        platform;
                                                  });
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
                                      for (final filter in _DebtFilter.values)
                                        ChoiceChip(
                                          label: Text(
                                            '${_filterLabel(filter)} (${_countForFilter(plans, filter)})',
                                          ),
                                          selected: _selectedFilter == filter,
                                          onSelected: (_) {
                                            setState(() {
                                              _selectedFilter = filter;
                                            });
                                          },
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (plans.isEmpty)
                            const _EmptyState()
                          else ...[
                            Row(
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
                            const SizedBox(height: 12),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 260),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              child: filteredPlans.isEmpty
                                  ? _FilteredEmptyState(
                                      key: ValueKey(
                                        'empty_${_selectedFilter.name}_${_searchController.text}',
                                      ),
                                      hasSearch: hasSearch,
                                      onClearSearch: _searchController.clear,
                                    )
                                  : Column(
                                      key: ValueKey(
                                        'list_${_selectedFilter.name}_${_searchController.text}_${filteredPlans.length}',
                                      ),
                                      children: [
                                        for (
                                          var index = 0;
                                          index < filteredPlans.length;
                                          index++
                                        )
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: 12,
                                            ),
                                            child: _AnimatedPlanCard(
                                              index: index,
                                              child: _DebtPlanCard(
                                                plan: filteredPlans[index],
                                                onEditInstallment: (item) =>
                                                    _openForm(
                                                      context,
                                                      item: item,
                                                    ),
                                                onDeleteInstallment: (item) =>
                                                    _confirmDelete(
                                                      context,
                                                      item,
                                                    ),
                                                onDeletePlan: () =>
                                                    _confirmDeletePlan(
                                                      context,
                                                      filteredPlans[index],
                                                    ),
                                                onTogglePaid: (id, value) =>
                                                    widget.controller
                                                        .togglePaid(id, value),
                                              ),
                                            ),
                                          ),
                                      ],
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
    required this.plan,
    required this.onEditInstallment,
    required this.onDeleteInstallment,
    required this.onDeletePlan,
    required this.onTogglePaid,
  });

  final _GroupedDebtPlan plan;
  final ValueChanged<DebtItem> onEditInstallment;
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
                    _Pill(text: '${first.tenorMonths} bulan'),
                    _Pill(text: formatRupiah(first.monthlyCost)),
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
                onEdit: () => onEditInstallment(item),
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
    required this.onEdit,
    required this.onDelete,
    required this.onTogglePaid,
  });

  final DebtItem item;
  final VoidCallback onEdit;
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

    return Container(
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
              _Pill(text: 'Jatuh tempo ${formatDate(item.dueDate)}'),
            ],
          ),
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
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Hapus'),
                ),
              ),
            ],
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
          'assets/logo/logo.png',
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
      return 'assets/logo/shoppeepinjam.jpg';
    }
    if (p.contains('paylater') || p.contains('later')) {
      return 'assets/logo/shoppeelater.jpg';
    }
    return 'assets/logo/shoppeelater.jpg';
  }
  if (p.contains('gopay') || p.contains('gojek')) {
    if (p.contains('pinjam')) {
      return 'assets/logo/gopaypinjam.png';
    }
    if (p.contains('later')) {
      return 'assets/logo/gopaylater.png';
    }
    return 'assets/logo/gopaylater.png';
  }
  if (p.contains('sea') || p.contains('seabank')) {
    return 'assets/logo/seabank.jpeg';
  }
  return 'assets/logo/logo.png';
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

  double get monthlyCost => installments.first.monthlyCost;

  double get progress {
    if (installments.isEmpty) {
      return 0;
    }

    final paidCount = installments.where((item) => item.isPaid).length;
    return paidCount / installments.length;
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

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
          ],
        ),
      ),
    );
  }
}
