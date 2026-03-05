import 'package:flutter/material.dart';
import 'package:remindskuyy/core/utils/formatters.dart';
import 'package:remindskuyy/data/models/debt_item.dart';
import 'package:remindskuyy/features/debts/controllers/debt_controller.dart';
import 'package:remindskuyy/features/debts/pages/debt_form_page.dart';

class DebtListPage extends StatelessWidget {
  const DebtListPage({super.key, required this.controller});

  final DebtController controller;

  Future<void> _openForm(BuildContext context, {DebtItem? item}) async {
    final result = await Navigator.of(context).push<DebtItem>(
      MaterialPageRoute(builder: (_) => DebtFormPage(initial: item)),
    );
    if (result == null) {
      return;
    }

    if (item == null) {
      await controller.addDebt(result);
      return;
    }

    await controller.updateDebt(result);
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
      await controller.deleteDebt(item.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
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

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image.asset(
                    'assets/logo/logo.png',
                    width: 28,
                    height: 28,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('RemindSkuyy', overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openForm(context),
            icon: const Icon(Icons.add),
            label: const Text('Tambah Reminder'),
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: contentMaxWidth),
                child: controller.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : Column(
                        children: [
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              horizontalPadding,
                              10,
                              horizontalPadding,
                              0,
                            ),
                            child: _SummaryCard(controller: controller),
                          ),
                          const SizedBox(height: 8),
                          Expanded(
                            child: controller.debts.isEmpty
                                ? const _EmptyState()
                                : ListView.separated(
                                    padding: EdgeInsets.fromLTRB(
                                      horizontalPadding,
                                      0,
                                      horizontalPadding,
                                      96,
                                    ),
                                    itemBuilder: (_, index) {
                                      final item = controller.debts[index];
                                      return _DebtTile(
                                        item: item,
                                        onEdit: () =>
                                            _openForm(context, item: item),
                                        onDelete: () =>
                                            _confirmDelete(context, item),
                                        onTogglePaid: (value) => controller
                                            .togglePaid(item.id, value),
                                      );
                                    },
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(height: 10),
                                    itemCount: controller.debts.length,
                                  ),
                          ),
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

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.controller});

  final DebtController controller;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ringkasan',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 520;
                final itemWidth = isCompact
                    ? constraints.maxWidth
                    : (constraints.maxWidth - 12) / 2;

                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    SizedBox(
                      width: itemWidth,
                      child: _SummaryItem(
                        label: 'Belum Lunas',
                        value: '${controller.unpaidCount}',
                        color: colorScheme.primary,
                      ),
                    ),
                    SizedBox(
                      width: itemWidth,
                      child: _SummaryItem(
                        label: 'Jatuh Tempo ≤ 3 Hari',
                        value: '${controller.dueSoonCount}',
                        color: colorScheme.error,
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: color.withValues(alpha: 0.12),
          ),
          child: Icon(Icons.insights_outlined, size: 16, color: color),
        ),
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
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _DebtTile extends StatelessWidget {
  const _DebtTile({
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
        : Theme.of(context).colorScheme.primary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: Theme.of(context).colorScheme.secondaryContainer,
                  ),
                  child: Text(
                    item.platform,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSecondaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.debtorName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      onEdit();
                    } else if (value == 'delete') {
                      onDelete();
                    }
                  },
                  itemBuilder: (context) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Hapus')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              formatRupiah(item.monthlyCost),
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              'Cicilan ${item.installmentNumber}/${item.tenorMonths} • Pinjam ${formatDate(item.loanDate)}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Jatuh tempo: ${formatDate(item.dueDate)}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if ((item.note ?? '').isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                item.note!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Chip(
                  label: Text(statusText),
                  side: BorderSide.none,
                  backgroundColor: statusColor.withValues(alpha: 0.15),
                  labelStyle: TextStyle(color: statusColor),
                  visualDensity: VisualDensity.compact,
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch.adaptive(
                      value: item.isPaid,
                      onChanged: onTogglePaid,
                    ),
                    const Text('Lunas'),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.event_note_rounded,
              size: 60,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              'Belum ada reminder',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            const Text(
              'Tambah data pertama kamu agar notifikasi jatuh tempo bisa aktif.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
