import 'package:flutter/material.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                gradient: LinearGradient(
                  colors: [
                    colorScheme.surface,
                    colorScheme.primary.withValues(alpha: 0.08),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(Icons.tune_rounded, color: colorScheme.primary),
                  ),
                  const SizedBox(height: 18),
                  Text('Pengaturan & Info', style: textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  Text(
                    'Tampilan baru dibuat lebih bersih, modern, dan nyaman dipakai untuk cek cicilan harian.',
                    style: textTheme.bodyLarge?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: const [
                  ListTile(
                    leading: Icon(Icons.notifications_active_outlined),
                    title: Text('Notifikasi otomatis'),
                    subtitle: Text(
                      'Reminder jatuh tempo akan dijadwalkan dari data cicilan aktif.',
                    ),
                  ),
                  Divider(),
                  ListTile(
                    leading: Icon(Icons.palette_outlined),
                    title: Text('Tema adaptif'),
                    subtitle: Text(
                      'Aplikasi mengikuti mode terang atau gelap perangkat secara otomatis.',
                    ),
                  ),
                  Divider(),
                  ListTile(
                    leading: Icon(Icons.shield_outlined),
                    title: Text('Fokus pada UX'),
                    subtitle: Text(
                      'Layout, kartu, dan navigasi dibuat lebih ringkas agar cepat dipahami.',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tentang aplikasi', style: textTheme.titleMedium),
                    const SizedBox(height: 10),
                    Text(
                      'RemindSkuyy membantu mencatat pinjaman, memantau status cicilan, dan menjaga pengingat jatuh tempo tetap rapi dalam satu tempat.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: colorScheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        'Versi 1.0.0',
                        style: textTheme.labelLarge?.copyWith(
                          color: colorScheme.onSecondaryContainer,
                        ),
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
  }
}
