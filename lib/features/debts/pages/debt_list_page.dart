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
        final plans = _buildPlans(controller.debts);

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
                child: controller.isLoading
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
                            controller: controller,
                            totalPlans: plans.length,
                          ),
                          const SizedBox(height: 16),
                          if (plans.isEmpty)
                            const _EmptyState()
                          else ...[
                            Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Text(
                                'Daftar pinjaman aktif',
                                style: textTheme.titleLarge,
                              ),
                            ),
                            ...plans.map(
                              (plan) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _DebtPlanCard(
                                  plan: plan,
                                  onEditInstallment: (item) =>
                                      _openForm(context, item: item),
                                  onDeleteInstallment: (item) =>
                                      _confirmDelete(context, item),
                                  onDeletePlan: () =>
                                      _confirmDeletePlan(context, plan),
                                  onTogglePaid: (id, value) =>
                                      controller.togglePaid(id, value),
                                ),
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
