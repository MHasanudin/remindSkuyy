import 'package:flutter/material.dart';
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
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final totalData = controller.debts.length;

        return Scaffold(
          appBar: AppBar(title: const Text('Beranda')),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Ringkasan Cepat',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text('Total reminder: $totalData'),
                        Text('Belum lunas: ${controller.unpaidCount}'),
                        Text(
                          'Jatuh tempo ≤ 3 hari: ${controller.dueSoonCount}',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Menu Cepat',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: onOpenDebts,
                          icon: const Icon(Icons.receipt_long),
                          label: const Text('Lihat Daftar Hutang'),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Kelola semua reminder hutang dan status cicilan dari tab Hutang.',
                          style: textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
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
