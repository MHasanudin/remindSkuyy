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
      await controller.deleteDebtsByIds(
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
        final plans = _buildPlans(controller.debts);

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
                            child: plans.isEmpty
                                ? const _EmptyState()
                                : ListView.separated(
                                    padding: EdgeInsets.fromLTRB(
                                      horizontalPadding,
                                      0,
                                      horizontalPadding,
                                      96,
                                    ),
                                    itemBuilder: (_, index) {
                                      final plan = plans[index];
                                      return _DebtPlanCard(
                                        plan: plan,
                                        onEditInstallment: (item) =>
                                            _openForm(context, item: item),
                                        onDeleteInstallment: (item) =>
                                            _confirmDelete(context, item),
                                        onDeletePlan: () =>
                                            _confirmDeletePlan(context, plan),
                                        onTogglePaid: (id, value) =>
                                            controller.togglePaid(id, value),
                                      );
                                    },
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(height: 10),
                                    itemCount: plans.length,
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
    final displayPlatform = _displayPlatform(
      first.platform,
      '${first.debtorName} ${first.note ?? ''}',
    );

    return Card(
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        title: Row(
          children: [
            _PlatformLogo(
              platform: first.platform,
              hintText: '${first.debtorName} ${first.note ?? ''}',
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                first.debtorName,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _Pill(text: displayPlatform),
                _Pill(text: '${first.tenorMonths} bulan'),
                _Pill(text: formatRupiah(first.monthlyCost)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '$paidCount/${plan.installments.length} cicilan lunas • Pinjam ${formatDate(first.loanDate)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: Theme.of(
                        context,
                      ).colorScheme.surfaceContainerHighest,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${(progress * 100).toStringAsFixed(0)}%',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ],
            ),
          ],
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
    );
  }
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

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Cicilan ${item.installmentNumber}/${item.tenorMonths}',
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    onEdit();
                  } else if (value == 'delete') {
                    onDelete();
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit Cicilan')),
                  PopupMenuItem(value: 'delete', child: Text('Hapus Cicilan')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('Jatuh tempo: ${formatDate(item.dueDate)}'),
          if ((item.note ?? '').isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(item.note!),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 10,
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
                  Switch.adaptive(value: item.isPaid, onChanged: onTogglePaid),
                  const Text('Lunas'),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        color: Theme.of(context).colorScheme.secondaryContainer,
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: Theme.of(context).colorScheme.onSecondaryContainer,
          fontWeight: FontWeight.w600,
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
