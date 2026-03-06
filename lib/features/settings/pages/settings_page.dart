import 'package:flutter/material.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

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
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tampilan aplikasi', style: textTheme.titleMedium),
                    const SizedBox(height: 10),
                    Text(
                      'Pilih mode tema yang paling nyaman dipakai. Perubahan langsung diterapkan ke seluruh aplikasi.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.system,
                          icon: Icon(Icons.devices_outlined),
                          label: Text('Sistem'),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.light,
                          icon: Icon(Icons.light_mode_outlined),
                          label: Text('Terang'),
                        ),
                        ButtonSegment<ThemeMode>(
                          value: ThemeMode.dark,
                          icon: Icon(Icons.dark_mode_outlined),
                          label: Text('Gelap'),
                        ),
                      ],
                      selected: <ThemeMode>{themeMode},
                      onSelectionChanged: (selection) {
                        onThemeModeChanged(selection.first);
                      },
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: colorScheme.primary.withValues(
                                alpha: 0.14,
                              ),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              _themeModeIcon(themeMode),
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Mode aktif: ${_themeModeLabel(themeMode)}',
                                  style: textTheme.titleSmall,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  themeMode == ThemeMode.system
                                      ? 'Aplikasi akan mengikuti pengaturan perangkat.'
                                      : 'Tema dipaksa ke mode ${_themeModeLabel(themeMode).toLowerCase()}.',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Warna brand', style: textTheme.titleMedium),
                    const SizedBox(height: 10),
                    Text(
                      'Palet RemindSkuyy sekarang lebih khas: ungu untuk fokus utama, teal untuk status aman, dan amber untuk penekanan penting.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _BrandTone(
                          label: 'Primary',
                          color: colorScheme.primary,
                          onColor: colorScheme.onPrimary,
                        ),
                        _BrandTone(
                          label: 'Secondary',
                          color: colorScheme.secondary,
                          onColor: colorScheme.onSecondary,
                        ),
                        _BrandTone(
                          label: 'Accent',
                          color: colorScheme.tertiary,
                          onColor: colorScheme.onTertiary,
                        ),
                      ],
                    ),
                  ],
                ),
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

class _BrandTone extends StatelessWidget {
  const _BrandTone({
    required this.label,
    required this.color,
    required this.onColor,
  });

  final String label;
  final Color color;
  final Color onColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 110,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(color: onColor),
      ),
    );
  }
}

String _themeModeLabel(ThemeMode mode) {
  return switch (mode) {
    ThemeMode.light => 'Terang',
    ThemeMode.dark => 'Gelap',
    ThemeMode.system => 'Sistem',
  };
}

IconData _themeModeIcon(ThemeMode mode) {
  return switch (mode) {
    ThemeMode.light => Icons.light_mode_outlined,
    ThemeMode.dark => Icons.dark_mode_outlined,
    ThemeMode.system => Icons.devices_outlined,
  };
}
