import 'package:flutter/material.dart';
import 'package:remindskuyy/core/utils/formatters.dart';
import 'package:remindskuyy/data/models/debt_item.dart';
import 'package:remindskuyy/features/debts/controllers/debt_controller.dart';

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.controller,
    required this.onOpenDebts,
  });

  final DebtController controller;
  final VoidCallback onOpenDebts;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final textTheme = Theme.of(context).textTheme;
        final colorScheme = Theme.of(context).colorScheme;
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
        final upcomingItems = debts
            .where((item) => !item.isPaid)
            .take(3)
            .toList();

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
                          onPressed: onOpenDebts,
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
                  child: Text('Insight hari ini', style: textTheme.titleLarge),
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
                      ),
                    ),
                    _RevealOnBuild(
                      delay: 180,
                      child: _InsightCard(
                        title: 'Jatuh tempo dekat',
                        value: '${controller.dueSoonCount} item',
                        icon: Icons.timer_outlined,
                        accent: colorScheme.tertiary,
                      ),
                    ),
                    _RevealOnBuild(
                      delay: 240,
                      child: _InsightCard(
                        title: 'Progress lunas',
                        value: '${(completionRate * 100).toStringAsFixed(0)}%',
                        icon: Icons.trending_up_rounded,
                        accent: colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _RevealOnBuild(
                  delay: 280,
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Agenda terdekat',
                          style: textTheme.titleLarge,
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
                        child: _UpcomingCard(item: entry.value),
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
                                  style: textTheme.titleMedium,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'Gunakan nama tagihan yang spesifik seperti “Laptop kantor” atau “Motor bulanan” supaya notifikasi lebih mudah dikenali saat muncul.',
                            style: textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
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
              color: colorScheme.onPrimary.withValues(alpha: 0.78),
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
  });

  final String title;
  final String value;
  final IconData icon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final itemWidth = width > 780
        ? (width - 56) / 3
        : width > 520
        ? (width - 44) / 2
        : width - 32;

    return SizedBox(
      width: itemWidth,
      child: Card(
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
              Text(value, style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(
                title,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpcomingCard extends StatelessWidget {
  const _UpcomingCard({required this.item});

  final DebtItem item;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isOverdue = item.dueDate.isBefore(DateTime.now());

    return Card(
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
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${formatDate(item.dueDate)} • ${formatRupiah(item.monthlyCost)}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: (isOverdue ? colorScheme.error : colorScheme.secondary)
                    .withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                isOverdue ? 'Terlambat' : 'Segera',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: isOverdue ? colorScheme.error : colorScheme.secondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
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
