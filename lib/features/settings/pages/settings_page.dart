import 'dart:convert';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:remindskuyy/core/constants/platform_catalog.dart';
import 'package:remindskuyy/core/widgets/home_shortcut_button.dart';
import 'package:remindskuyy/core/utils/formatters.dart';
import 'package:remindskuyy/features/debts/controllers/debt_controller.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.controller,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final DebtController controller;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _isBusy = false;
  late final Map<String, TextEditingController> _platformRateControllers;

  @override
  void initState() {
    super.initState();
    _platformRateControllers = {
      for (final platform in PlatformCatalog.supportedPlatforms)
        platform: TextEditingController(
          text: _formatRate(widget.controller.getPlatformRate(platform)),
        ),
    };
  }

  @override
  void dispose() {
    for (final controller in _platformRateControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _exportJson() async {
    setState(() => _isBusy = true);
    try {
      final jsonString = await widget.controller.exportJson();
      final location = await getSaveLocation(
        suggestedName:
            'remindskuyy-backup-${DateTime.now().toIso8601String().split('T').first}.json',
        acceptedTypeGroups: const [
          XTypeGroup(label: 'JSON', extensions: ['json']),
        ],
      );

      if (location == null) {
        return;
      }

      final file = XFile.fromData(
        Uint8List.fromList(utf8.encode(jsonString)),
        mimeType: 'application/json',
        name: location.path.split('/').last,
      );
      await file.saveTo(location.path);
      _showMessage('Backup JSON berhasil disimpan.');
    } catch (_) {
      _showMessage('Gagal mengekspor data.');
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _importJson() async {
    setState(() => _isBusy = true);
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(label: 'JSON', extensions: ['json']),
        ],
      );
      if (file == null) {
        return;
      }

      final content = await file.readAsString();
      await widget.controller.importJson(content);
      _showMessage('Import data berhasil.');
    } on FormatException {
      _showMessage('File JSON tidak valid.');
    } catch (_) {
      _showMessage('Gagal mengimpor data.');
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _restoreBackup() async {
    setState(() => _isBusy = true);
    try {
      final restored = await widget.controller.restoreBackup();
      _showMessage(
        restored
            ? 'Backup lokal berhasil dipulihkan.'
            : 'Belum ada backup lokal.',
      );
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _savePlatformRates() async {
    final nextRates = <String, double>{};
    for (final entry in _platformRateControllers.entries) {
      final raw = entry.value.text.trim().replaceAll(',', '.');
      if (raw.isEmpty) {
        nextRates[entry.key] = 0;
        continue;
      }

      final parsed = double.tryParse(raw);
      if (parsed == null || parsed < 0 || parsed > 100) {
        _showMessage('Persentase ${entry.key} harus antara 0 sampai 100.');
        return;
      }
      nextRates[entry.key] = parsed;
    }

    setState(() => _isBusy = true);
    try {
      await widget.controller.setPlatformRates(nextRates);
      for (final entry in _platformRateControllers.entries) {
        entry.value.text = _formatRate(
          widget.controller.getPlatformRate(entry.key),
        );
      }
      _showMessage('Persentase platform berhasil disimpan.');
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final lastBackupAt = widget.controller.lastBackupAt;

        return Scaffold(
          body: SafeArea(
            child: Stack(
              children: [
                ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: Row(
                        children: [
                          const HomeShortcutButton(),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Kembali cepat ke beranda kapan saja.',
                              style: textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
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
                              color: colorScheme.primary.withValues(
                                alpha: 0.12,
                              ),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Icon(
                              Icons.tune_rounded,
                              color: colorScheme.primary,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'Pengaturan & Info',
                            style: textTheme.headlineSmall,
                          ),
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
                            Text(
                              'Tampilan aplikasi',
                              style: textTheme.titleMedium,
                            ),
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
                              selected: <ThemeMode>{widget.themeMode},
                              onSelectionChanged: (selection) {
                                widget.onThemeModeChanged(selection.first);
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
                                      _themeModeIcon(widget.themeMode),
                                      color: colorScheme.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Mode aktif: ${_themeModeLabel(widget.themeMode)}',
                                          style: textTheme.titleSmall,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          widget.themeMode == ThemeMode.system
                                              ? 'Aplikasi akan mengikuti pengaturan perangkat.'
                                              : 'Tema dipaksa ke mode ${_themeModeLabel(widget.themeMode).toLowerCase()}.',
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
                            Text(
                              'Biaya platform (%)',
                              style: textTheme.titleMedium,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Atur persentase default untuk tiap platform. Saat membuat reminder baru, nilai ini akan otomatis terisi lalu tetap bisa diubah manual per reminder.',
                              style: textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Column(
                                children: [
                                  for (
                                    var i = 0;
                                    i <
                                        PlatformCatalog
                                            .supportedPlatforms
                                            .length;
                                    i++
                                  ) ...[
                                    _PlatformRateField(
                                      platform:
                                          PlatformCatalog.supportedPlatforms[i],
                                      controller:
                                          _platformRateControllers[PlatformCatalog
                                              .supportedPlatforms[i]]!,
                                      enabled: !_isBusy,
                                    ),
                                    if (i !=
                                        PlatformCatalog
                                                .supportedPlatforms
                                                .length -
                                            1)
                                      const SizedBox(height: 12),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              onPressed: _isBusy ? null : _savePlatformRates,
                              icon: const Icon(Icons.percent_rounded),
                              label: const Text('Simpan persentase'),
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
                            Text('Data & backup', style: textTheme.titleMedium),
                            const SizedBox(height: 10),
                            Text(
                              'Ekspor atau impor data cicilan dalam format JSON, lalu pulihkan backup lokal kapan saja.',
                              style: textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                FilledButton.icon(
                                  onPressed: _isBusy ? null : _exportJson,
                                  icon: const Icon(Icons.upload_file_outlined),
                                  label: const Text('Export JSON'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: _isBusy ? null : _importJson,
                                  icon: const Icon(Icons.download_rounded),
                                  label: const Text('Import JSON'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: _isBusy ? null : _restoreBackup,
                                  icon: const Icon(Icons.restore_rounded),
                                  label: const Text('Pulihkan backup'),
                                ),
                              ],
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
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: colorScheme.secondary.withValues(
                                        alpha: 0.14,
                                      ),
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(
                                      Icons.shield_outlined,
                                      color: colorScheme.secondary,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Backup lokal otomatis',
                                          style: textTheme.titleSmall,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          lastBackupAt == null
                                              ? 'Belum ada backup tersimpan.'
                                              : 'Backup terakhir: ${formatDate(lastBackupAt)}',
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
                            Text(
                              'Ringkasan notifikasi',
                              style: textTheme.titleMedium,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Aktifkan pengingat ringkas harian atau mingguan agar kondisi cicilan tetap terpantau.',
                              style: textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 8),
                            SwitchListTile.adaptive(
                              contentPadding: EdgeInsets.zero,
                              value: widget.controller.dailySummaryEnabled,
                              onChanged: _isBusy
                                  ? null
                                  : (value) => widget.controller
                                        .setDailySummaryEnabled(value),
                              title: const Text('Ringkasan harian'),
                              subtitle: const Text(
                                'Dikirim setiap pagi sekitar pukul 07:00.',
                              ),
                            ),
                            const Divider(),
                            SwitchListTile.adaptive(
                              contentPadding: EdgeInsets.zero,
                              value: widget.controller.weeklySummaryEnabled,
                              onChanged: _isBusy
                                  ? null
                                  : (value) => widget.controller
                                        .setWeeklySummaryEnabled(value),
                              title: const Text('Ringkasan mingguan'),
                              subtitle: const Text(
                                'Dikirim setiap Senin sekitar pukul 08:00.',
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
                            Text(
                              'Tentang aplikasi',
                              style: textTheme.titleMedium,
                            ),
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
                if (_isBusy)
                  Positioned.fill(
                    child: ColoredBox(
                      color: Colors.black.withValues(alpha: 0.08),
                      child: const Center(child: CircularProgressIndicator()),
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

class _PlatformRateField extends StatelessWidget {
  const _PlatformRateField({
    required this.platform,
    required this.controller,
    required this.enabled,
  });

  final String platform;
  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: enabled ? colorScheme.surface : colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(platform, style: textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(
                  'Dipakai otomatis saat hitung total cicilan platform ini.',
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          SizedBox(
            width: 136,
            child: TextField(
              controller: controller,
              enabled: enabled,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              textAlign: TextAlign.right,
              style: textTheme.titleSmall?.copyWith(
                color: enabled
                    ? colorScheme.onSurface
                    : colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
              decoration: InputDecoration(
                hintText: '0',
                suffixText: '%',
                isDense: true,
                filled: true,
                fillColor: enabled
                    ? colorScheme.surfaceContainerLowest
                    : colorScheme.surfaceContainerHigh,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                hintStyle: textTheme.bodyLarge?.copyWith(
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.72),
                ),
                suffixStyle: textTheme.titleSmall?.copyWith(
                  color: enabled
                      ? colorScheme.onSurface
                      : colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w800,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(color: colorScheme.outlineVariant),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(
                    color: colorScheme.primary,
                    width: 1.5,
                  ),
                ),
                disabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.8),
                  ),
                ),
              ),
            ),
          ),
        ],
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

String _formatRate(double value) {
  return PlatformCatalog.formatRate(value).replaceAll('%', '');
}
