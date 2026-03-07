import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:remindskuyy/core/routing/app_router.dart';
import 'package:remindskuyy/core/utils/formatters.dart';
import 'package:remindskuyy/core/widgets/platform_rate_badge.dart';
import 'package:remindskuyy/data/models/debt_item.dart';
import 'package:remindskuyy/features/debts/controllers/debt_controller.dart';

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.controller,
    required this.onOpenDebts,
  });

  final DebtController controller;
  final ValueChanged<Map<String, dynamic>?> onOpenDebts;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final textTheme = Theme.of(context).textTheme;
        final colorScheme = Theme.of(context).colorScheme;
        final messenger = ScaffoldMessenger.of(context);
        final debts = controller.debts;
        final totalData = debts.length;
        final paidCount = debts.where((item) => item.isPaid).length;
        final activePlatforms = debts
            .map((item) => item.platform)
            .toSet()
            .length;
        final outstandingAmount = debts
            .where((item) => !item.isPaid)
            .fold<double>(0, (sum, item) => sum + item.monthlyCost);
        final completionRate = totalData == 0 ? 0.0 : paidCount / totalData;
        final platformBreakdown = _buildPlatformBreakdown(debts, controller);
        final monthlyTrend = _buildMonthlyTrend(debts);
        final upcomingItems = debts
            .where((item) => !item.isPaid)
            .take(3)
            .toList();

        Future<bool> confirmDeleteUpcoming(DebtItem item) async {
          final shouldDelete = await showDialog<bool>(
            context: context,
            builder: (dialogContext) {
              return AlertDialog(
                title: const Text('Hapus reminder ini?'),
                content: Text(
                  'Reminder ${item.debtorName} akan dihapus dari agenda dan daftar cicilan.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                    child: const Text('Batal'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                    child: const Text('Hapus'),
                  ),
                ],
              );
            },
          );

          if (shouldDelete == true) {
            await controller.deleteDebt(item.id);
            messenger.showSnackBar(
              SnackBar(content: Text('${item.debtorName} berhasil dihapus.')),
            );
            return true;
          }

          return false;
        }

        Future<void> markUpcomingAsPaid(DebtItem item) async {
          await HapticFeedback.mediumImpact();
          await controller.togglePaid(item.id, true);

          messenger.showSnackBar(
            SnackBar(
              content: Text('${item.debtorName} ditandai lunas.'),
              action: SnackBarAction(
                label: 'Undo',
                onPressed: () {
                  controller.togglePaid(item.id, false);
                },
              ),
            ),
          );
        }

        Future<void> openUpcomingActions(DebtItem item) async {
          final router = GoRouter.of(context);

          await HapticFeedback.selectionClick();
          if (!context.mounted) {
            return;
          }

          final action = await showModalBottomSheet<_UpcomingSheetAction>(
            context: context,
            showDragHandle: true,
            builder: (sheetContext) {
              return _UpcomingQuickActionSheet(
                item: item,
                platformRate: controller.getPlatformRate(item.platform),
              );
            },
          );

          if (!context.mounted || action == null) {
            return;
          }

          switch (action) {
            case _UpcomingSheetAction.edit:
              await HapticFeedback.lightImpact();
              router.go(AppRouter.editDebtLocation(item.id));
            case _UpcomingSheetAction.markPaid:
              await markUpcomingAsPaid(item);
            case _UpcomingSheetAction.delete:
              await HapticFeedback.heavyImpact();
              await confirmDeleteUpcoming(item);
          }
        }

        return Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
              children: [
                _RevealOnBuild(
                  delay: 0,
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(32),
                      gradient: LinearGradient(
                        colors: [
                          colorScheme.primary,
                          Color.alphaBlend(
                            colorScheme.tertiary.withValues(alpha: 0.28),
                            colorScheme.primary,
                          ),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: colorScheme.primary.withValues(alpha: 0.22),
                          blurRadius: 28,
                          offset: const Offset(0, 18),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _HeroChip(
                              icon: Icons.auto_awesome_rounded,
                              label: 'Modern dashboard',
                            ),
                            _HeroChip(
                              icon: Icons.notifications_active_outlined,
                              label: 'Reminder aktif',
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Pantau cicilan lebih tenang, cepat, dan rapi.',
                          style: textTheme.headlineMedium?.copyWith(
                            color: colorScheme.onPrimary,
                            height: 1.12,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Semua insight penting dirangkum dalam satu tampilan supaya jatuh tempo tidak kelewat.',
                          style: textTheme.bodyLarge?.copyWith(
                            color: colorScheme.onPrimary.withValues(
                              alpha: 0.84,
                            ),
                          ),
                        ),
                        const SizedBox(height: 22),
                        Row(
                          children: [
                            Expanded(
                              child: _HeroStat(
                                label: 'Reminder',
                                value: '$totalData',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _HeroStat(
                                label: 'Belum lunas',
                                value: '${controller.unpaidCount}',
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _HeroStat(
                                label: 'Platform',
                                value: '$activePlatforms',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        FilledButton.tonalIcon(
                          onPressed: () => onOpenDebts(null),
                          style: FilledButton.styleFrom(
                            backgroundColor: colorScheme.onPrimary.withValues(
                              alpha: 0.14,
                            ),
                            foregroundColor: colorScheme.onPrimary,
                          ),
                          icon: const Icon(Icons.arrow_forward_rounded),
                          label: const Text('Kelola semua cicilan'),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _RevealOnBuild(
                  delay: 80,
                  child: Text(
                    'Insight hari ini',
                    style: textTheme.titleLarge?.copyWith(
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _RevealOnBuild(
                      delay: 120,
                      child: _InsightCard(
                        title: 'Nominal aktif',
                        value: formatRupiah(outstandingAmount),
                        icon: Icons.account_balance_wallet_outlined,
                        accent: colorScheme.secondary,
                        onTap: () => onOpenDebts(const {
                          'filter': 'active',
                          'sort': 'monthlyCostDesc',
                        }),
                      ),
                    ),
                    _RevealOnBuild(
                      delay: 180,
                      child: _InsightCard(
                        title: 'Jatuh tempo dekat',
                        value: '${controller.dueSoonCount} item',
                        icon: Icons.timer_outlined,
                        accent: colorScheme.tertiary,
                        onTap: () => onOpenDebts(const {
                          'filter': 'dueSoon',
                          'sort': 'dueDateAsc',
                        }),
                      ),
                    ),
                    _RevealOnBuild(
                      delay: 240,
                      child: _InsightCard(
                        title: 'Progress lunas',
                        value: '${(completionRate * 100).toStringAsFixed(0)}%',
                        icon: Icons.trending_up_rounded,
                        accent: colorScheme.primary,
                        onTap: () => onOpenDebts(const {'filter': 'paid'}),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                if (totalData == 0)
                  _RevealOnBuild(
                    delay: 220,
                    child: _GettingStartedCard(onOpenDebts: onOpenDebts),
                  )
                else
                  _RevealOnBuild(
                    delay: 220,
                    child: _MonthlyTrendCard(monthlyTrend: monthlyTrend),
                  ),
                const SizedBox(height: 20),
                _RevealOnBuild(
                  delay: 260,
                  child: _PlatformInsightCard(
                    platformBreakdown: platformBreakdown,
                  ),
                ),
                const SizedBox(height: 20),
                _RevealOnBuild(
                  delay: 280,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Agenda terdekat',
                          style: textTheme.titleLarge?.copyWith(
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      Text(
                        upcomingItems.isEmpty ? 'Semua aman' : 'Prioritas',
                        style: textTheme.labelLarge?.copyWith(
                          color: colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (upcomingItems.isEmpty)
                  _RevealOnBuild(
                    delay: 320,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.verified_rounded,
                              color: colorScheme.primary,
                              size: 28,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Belum ada tagihan aktif.',
                              style: textTheme.titleMedium,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Tampilan beranda akan menampilkan reminder terdekat setelah kamu menambahkan data cicilan baru.',
                              style: textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                else
                  ...upcomingItems.asMap().entries.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _RevealOnBuild(
                        delay: 320 + (entry.key * 60),
                        child: Dismissible(
                          key: ValueKey('upcoming_${entry.value.id}'),
                          direction: DismissDirection.horizontal,
                          confirmDismiss: (direction) async {
                            if (direction == DismissDirection.startToEnd) {
                              context.goEditDebt(entry.value.id);
                              return false;
                            }

                            if (direction == DismissDirection.endToStart) {
                              return confirmDeleteUpcoming(entry.value);
                            }

                            return false;
                          },
                          background: const _DashboardSwipeActionBackground(
                            alignment: Alignment.centerLeft,
                            icon: Icons.edit_rounded,
                            label: 'Edit cepat',
                            color: Color(0xFF5F52F5),
                          ),
                          secondaryBackground:
                              const _DashboardSwipeActionBackground(
                                alignment: Alignment.centerRight,
                                icon: Icons.delete_outline_rounded,
                                label: 'Hapus cepat',
                                color: Color(0xFFE35D6A),
                              ),
                          child: _UpcomingCard(
                            item: entry.value,
                            platformRate: controller.getPlatformRate(
                              entry.value.platform,
                            ),
                            onTap: () => context.goEditDebt(entry.value.id),
                            onLongPress: () => openUpcomingActions(entry.value),
                          ),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                _RevealOnBuild(
                  delay: 420,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: colorScheme.primary.withValues(
                                    alpha: 0.10,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  Icons.lightbulb_outline_rounded,
                                  color: colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Tips UX cepat',
                                  style: textTheme.titleMedium?.copyWith(
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Gunakan nama tagihan yang spesifik seperti “Laptop kantor” atau “Motor bulanan” supaya notifikasi lebih mudah dikenali saat muncul.',
                            style: textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant.withValues(
                                alpha: 0.92,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.onPrimary.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: colorScheme.onPrimary),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: colorScheme.onPrimary),
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.onPrimary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(color: colorScheme.onPrimary),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colorScheme.onPrimary.withValues(alpha: 0.88),
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.accent,
    this.onTap,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final colorScheme = Theme.of(context).colorScheme;
    final actionColor = Color.alphaBlend(
      accent.withValues(alpha: 0.28),
      colorScheme.onSurface,
    );
    final itemWidth = width > 780
        ? (width - 56) / 3
        : width > 520
        ? (width - 44) / 2
        : width - 32;

    return SizedBox(
      width: itemWidth,
      child: Card(
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: accent),
                ),
                const SizedBox(height: 18),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.92),
                  ),
                ),
                if (onTap != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    'Lihat detail',
                    style: Theme.of(
                      context,
                    ).textTheme.labelLarge?.copyWith(color: actionColor),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _UpcomingCard extends StatelessWidget {
  const _UpcomingCard({
    required this.item,
    required this.platformRate,
    this.onTap,
    this.onLongPress,
  });

  final DebtItem item;
  final double platformRate;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isOverdue = item.dueDate.isBefore(DateTime.now());
    final actionColor = isOverdue ? colorScheme.error : colorScheme.primary;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap,
        onLongPress: onLongPress,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: (isOverdue ? colorScheme.error : colorScheme.primary)
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  isOverdue
                      ? Icons.warning_amber_rounded
                      : Icons.calendar_month_rounded,
                  color: isOverdue ? colorScheme.error : colorScheme.primary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.debtorName,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${formatDate(item.dueDate)} • ${formatRupiah(item.monthlyCost)}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.92,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    PlatformRateBadge(
                      rate: platformRate,
                      platform: item.platform,
                      showPlatformName: true,
                    ),
                    if (onTap != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        onLongPress != null
                            ? 'Tap untuk edit • Tahan untuk aksi cepat'
                            : 'Tap untuk edit reminder',
                        style: Theme.of(
                          context,
                        ).textTheme.labelMedium?.copyWith(color: actionColor),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color:
                          (isOverdue
                                  ? colorScheme.error
                                  : colorScheme.secondary)
                              .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      isOverdue ? 'Terlambat' : 'Segera',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: isOverdue
                            ? colorScheme.error
                            : colorScheme.secondary,
                      ),
                    ),
                  ),
                  if (onTap != null) ...[
                    const SizedBox(height: 10),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardSwipeActionBackground extends StatelessWidget {
  const _DashboardSwipeActionBackground({
    required this.alignment,
    required this.icon,
    required this.label,
    required this.color,
  });

  final Alignment alignment;
  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(28),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      alignment: alignment,
      child: Row(
        mainAxisAlignment: alignment == Alignment.centerLeft
            ? MainAxisAlignment.start
            : MainAxisAlignment.end,
        children: [
          if (alignment == Alignment.centerRight) ...[
            Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(color: color),
            ),
            const SizedBox(width: 10),
          ],
          Icon(icon, color: color),
          if (alignment == Alignment.centerLeft) ...[
            const SizedBox(width: 10),
            Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(color: color),
            ),
          ],
        ],
      ),
    );
  }
}

enum _UpcomingSheetAction { edit, markPaid, delete }

class _UpcomingQuickActionSheet extends StatelessWidget {
  const _UpcomingQuickActionSheet({
    required this.item,
    required this.platformRate,
  });

  final DebtItem item;
  final double platformRate;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isOverdue = item.dueDate.isBefore(DateTime.now());
    final accentColor = isOverdue ? colorScheme.error : colorScheme.primary;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  colors: [
                    accentColor.withValues(alpha: 0.16),
                    colorScheme.surfaceContainerLow,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(color: accentColor.withValues(alpha: 0.18)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(
                      isOverdue
                          ? Icons.notifications_active_rounded
                          : Icons.auto_awesome_rounded,
                      color: accentColor,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.debtorName,
                          style: textTheme.titleLarge?.copyWith(
                            color: colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${formatDate(item.dueDate)} • ${formatRupiah(item.monthlyCost)}',
                          style: textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant.withValues(
                              alpha: 0.92,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        PlatformRateBadge(
                          rate: platformRate,
                          platform: item.platform,
                          showPlatformName: true,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      isOverdue ? 'Prioritas' : 'Cepat',
                      style: textTheme.labelMedium?.copyWith(
                        color: accentColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Aksi cepat',
              style: textTheme.titleSmall?.copyWith(
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Pilih tindakan yang ingin dilakukan untuk reminder ini.',
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.92),
              ),
            ),
            const SizedBox(height: 18),
            _UpcomingActionTile(
              icon: Icons.edit_rounded,
              label: 'Edit reminder',
              subtitle: 'Buka form edit untuk memperbarui detail cicilan.',
              color: colorScheme.primary,
              onTap: () => Navigator.of(context).pop(_UpcomingSheetAction.edit),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Divider(
                height: 1,
                color: colorScheme.outlineVariant.withValues(alpha: 0.55),
              ),
            ),
            _UpcomingActionTile(
              icon: Icons.task_alt_rounded,
              label: 'Tandai lunas',
              subtitle: 'Update status cicilan dan tampilkan opsi undo.',
              color: colorScheme.secondary,
              onTap: () =>
                  Navigator.of(context).pop(_UpcomingSheetAction.markPaid),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Divider(
                height: 1,
                color: colorScheme.outlineVariant.withValues(alpha: 0.55),
              ),
            ),
            _UpcomingActionTile(
              icon: isOverdue
                  ? Icons.warning_amber_rounded
                  : Icons.delete_outline_rounded,
              label: 'Hapus reminder',
              subtitle: 'Hapus item ini dari daftar cicilan aktif.',
              color: colorScheme.error,
              onTap: () =>
                  Navigator.of(context).pop(_UpcomingSheetAction.delete),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpcomingActionTile extends StatelessWidget {
  const _UpcomingActionTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: textTheme.titleSmall?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant.withValues(
                          alpha: 0.92,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(Icons.chevron_right_rounded, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlatformInsightCard extends StatelessWidget {
  const _PlatformInsightCard({required this.platformBreakdown});

  final List<_PlatformInsight> platformBreakdown;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: colorScheme.secondary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.bar_chart_rounded,
                    color: colorScheme.secondary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Statistik per platform',
                    style: textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            if (platformBreakdown.isEmpty)
              Text(
                'Belum ada data aktif untuk dianalisis per platform.',
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.92),
                ),
              )
            else ...[
              Text(
                'Lihat platform mana yang paling besar kontribusi tagihan aktifnya.',
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.92),
                ),
              ),
              const SizedBox(height: 16),
              ...platformBreakdown.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _PlatformBar(item: item),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MonthlyTrendCard extends StatelessWidget {
  const _MonthlyTrendCard({required this.monthlyTrend});

  final List<_MonthlyTrendPoint> monthlyTrend;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final maxAmount = monthlyTrend.isEmpty
        ? 0.0
        : monthlyTrend
              .map((item) => item.amount)
              .reduce((a, b) => a > b ? a : b);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: colorScheme.tertiary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.show_chart_rounded,
                    color: colorScheme.tertiary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Proyeksi 6 bulan', style: textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        'Prediksi tagihan aktif berdasarkan jatuh tempo terdekat.',
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant.withValues(
                            alpha: 0.92,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (monthlyTrend.isEmpty)
              Text(
                'Belum ada data jatuh tempo aktif untuk ditampilkan di grafik.',
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.92),
                ),
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final point in monthlyTrend)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: _TrendBar(point: point, maxAmount: maxAmount),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _TrendBar extends StatelessWidget {
  const _TrendBar({required this.point, required this.maxAmount});

  final _MonthlyTrendPoint point;
  final double maxAmount;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final ratio = maxAmount <= 0
        ? 0.0
        : (point.amount / maxAmount).clamp(0.0, 1.0);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          point.amount <= 0 ? '-' : formatRupiah(point.amount),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.92),
          ),
        ),
        const SizedBox(height: 10),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: ratio),
          duration: const Duration(milliseconds: 550),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) {
            return Container(
              height: 120,
              alignment: Alignment.bottomCenter,
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Container(
                height: 20 + (90 * value),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [colorScheme.primary, colorScheme.tertiary],
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 10),
        Text(
          point.label,
          style: Theme.of(
            context,
          ).textTheme.labelMedium?.copyWith(color: colorScheme.onSurface),
        ),
      ],
    );
  }
}

class _GettingStartedCard extends StatelessWidget {
  const _GettingStartedCard({required this.onOpenDebts});

  final ValueChanged<Map<String, dynamic>?> onOpenDebts;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.rocket_launch_rounded,
                    color: colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Mulai dalam 3 langkah',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const _GettingStartedStep(
              number: '1',
              title: 'Tambah pinjaman pertama',
              subtitle:
                  'Masukkan platform, nominal bulanan, dan tenor cicilan.',
            ),
            const SizedBox(height: 12),
            const _GettingStartedStep(
              number: '2',
              title: 'Pantau jatuh tempo',
              subtitle: 'Dashboard akan langsung menampilkan agenda terdekat.',
            ),
            const SizedBox(height: 12),
            const _GettingStartedStep(
              number: '3',
              title: 'Tandai cicilan lunas',
              subtitle: 'Progress dan statistik akan ikut ter-update otomatis.',
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () => onOpenDebts(null),
              icon: const Icon(Icons.add_circle_outline_rounded),
              label: const Text('Tambah data sekarang'),
            ),
          ],
        ),
      ),
    );
  }
}

class _GettingStartedStep extends StatelessWidget {
  const _GettingStartedStep({
    required this.number,
    required this.title,
    required this.subtitle,
  });

  final String number;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colorScheme.secondary.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            number,
            style: Theme.of(
              context,
            ).textTheme.labelLarge?.copyWith(color: colorScheme.secondary),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.92),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PlatformBar extends StatelessWidget {
  const _PlatformBar({required this.item});

  final _PlatformInsight item;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.label,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 6),
                  PlatformRateBadge(rate: item.rate, compact: true),
                ],
              ),
            ),
            Text(
              formatRupiah(item.amount),
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(color: colorScheme.primary),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: item.share,
            minHeight: 10,
            backgroundColor: colorScheme.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation<Color>(colorScheme.secondary),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${(item.share * 100).toStringAsFixed(0)}% dari tagihan aktif',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.92),
          ),
        ),
      ],
    );
  }
}

List<_PlatformInsight> _buildPlatformBreakdown(
  List<DebtItem> debts,
  DebtController controller,
) {
  final activeDebts = debts.where((item) => !item.isPaid).toList();
  if (activeDebts.isEmpty) {
    return const [];
  }

  final grouped = <String, double>{};
  for (final debt in activeDebts) {
    final label = _resolvePlatformLabel(
      debt.platform,
      debt.note,
      debt.debtorName,
    );
    grouped.update(
      label,
      (value) => value + debt.monthlyCost,
      ifAbsent: () => debt.monthlyCost,
    );
  }

  final total = grouped.values.fold<double>(0, (sum, value) => sum + value);
  final list =
      grouped.entries
          .map(
            (entry) => _PlatformInsight(
              label: entry.key,
              amount: entry.value,
              share: total == 0 ? 0 : entry.value / total,
              rate: controller.getPlatformRate(entry.key),
            ),
          )
          .toList()
        ..sort((a, b) => b.amount.compareTo(a.amount));

  return list.take(4).toList();
}

String _resolvePlatformLabel(String platform, String? note, String debtorName) {
  final raw = platform.trim();
  if (raw.isNotEmpty && raw.toLowerCase() != 'lainnya') {
    return raw;
  }

  final text = '$debtorName ${note ?? ''}'.toLowerCase().replaceAll(' ', '');
  if (text.contains('shoppee') || text.contains('shopee')) {
    return text.contains('pinjam') ? 'Shopee Pinjam' : 'Shopee PayLater';
  }
  if (text.contains('gopay') || text.contains('gojek')) {
    return text.contains('pinjam') ? 'GoPay Pinjam' : 'GoPay Later';
  }
  if (text.contains('seabank') || text.contains('sea')) {
    return 'SeaBank';
  }
  if (text.contains('kredivo')) {
    return 'Kredivo';
  }
  if (text.contains('akulaku')) {
    return 'Akulaku';
  }
  return 'Lainnya';
}

class _PlatformInsight {
  const _PlatformInsight({
    required this.label,
    required this.amount,
    required this.share,
    required this.rate,
  });

  final String label;
  final double amount;
  final double share;
  final double rate;
}

List<_MonthlyTrendPoint> _buildMonthlyTrend(List<DebtItem> debts) {
  final now = DateTime.now();
  final points = <_MonthlyTrendPoint>[];

  for (var offset = 0; offset < 6; offset++) {
    final monthDate = DateTime(now.year, now.month + offset, 1);
    final total = debts
        .where((item) {
          return !item.isPaid &&
              item.dueDate.year == monthDate.year &&
              item.dueDate.month == monthDate.month;
        })
        .fold<double>(0, (sum, item) => sum + item.monthlyCost);

    points.add(
      _MonthlyTrendPoint(label: _shortMonth(monthDate), amount: total),
    );
  }

  return points;
}

String _shortMonth(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  return months[date.month - 1];
}

class _MonthlyTrendPoint {
  const _MonthlyTrendPoint({required this.label, required this.amount});

  final String label;
  final double amount;
}

class _RevealOnBuild extends StatelessWidget {
  const _RevealOnBuild({required this.child, required this.delay});

  final Widget child;
  final int delay;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 420 + delay),
      curve: Curves.easeOutCubic,
      builder: (context, value, animatedChild) {
        final eased = Curves.easeOutCubic.transform(value);
        return Opacity(
          opacity: eased,
          child: Transform.translate(
            offset: Offset(0, (1 - eased) * 20),
            child: animatedChild,
          ),
        );
      },
      child: child,
    );
  }
}
