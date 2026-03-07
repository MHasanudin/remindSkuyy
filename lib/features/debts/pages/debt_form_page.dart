import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:remindskuyy/core/constants/platform_catalog.dart';
import 'package:remindskuyy/core/routing/app_router.dart';
import 'package:remindskuyy/core/widgets/home_shortcut_button.dart';
import 'package:remindskuyy/core/utils/formatters.dart';
import 'package:remindskuyy/core/widgets/platform_rate_badge.dart';
import 'package:remindskuyy/data/models/debt_item.dart';
import 'package:remindskuyy/features/debts/controllers/debt_controller.dart';

class DebtFormPage extends StatefulWidget {
  const DebtFormPage({super.key, required this.controller, this.initial});

  final DebtController controller;

  final DebtItem? initial;

  @override
  State<DebtFormPage> createState() => _DebtFormPageState();
}

class _DebtFormPageState extends State<DebtFormPage> {
  static const List<String> _platformOptions =
      PlatformCatalog.supportedPlatforms;

  final _formKey = GlobalKey<FormState>();
  late String _debtorName;
  late String _monthlyCostInput;
  late String _tenorInput;
  late String _noteInput;
  late String _platformRateInput;

  DateTime? _loanDate;
  String? _platform;
  bool _isSaving = false;

  bool get _isEdit => widget.initial != null;

  TextStyle? _fieldTextStyle(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Theme.of(context).textTheme.bodyLarge?.copyWith(
      color: colorScheme.onSurface,
      fontWeight: FontWeight.w600,
    );
  }

  InputDecoration _fieldDecoration(
    BuildContext context, {
    required String labelText,
    String? hintText,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      filled: true,
      fillColor: colorScheme.surfaceContainerLowest,
      labelStyle: textTheme.bodyMedium?.copyWith(
        color: colorScheme.onSurfaceVariant,
      ),
      floatingLabelStyle: textTheme.bodyMedium?.copyWith(
        color: colorScheme.primary,
        fontWeight: FontWeight.w700,
      ),
      hintStyle: textTheme.bodyMedium?.copyWith(
        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.72),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: colorScheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: colorScheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide(color: colorScheme.error, width: 1.5),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _debtorName = widget.initial?.debtorName ?? '';
    _monthlyCostInput = widget.initial == null
        ? ''
        : _editableAmountLabel(
            _isEdit ? widget.initial!.monthlyCost : widget.initial!.amount,
          );
    _tenorInput = widget.initial == null
        ? '1'
        : '${widget.initial!.tenorMonths}';
    _noteInput = widget.initial?.note ?? '';
    _loanDate = widget.initial?.loanDate;
    _platform = widget.initial?.platform ?? _platformOptions.first;
    _platformRateInput = _editableRateLabel(
      widget.initial?.platformRate ??
          widget.controller.getPlatformRate(_platform!),
    );
  }

  @override
  void dispose() {
    super.dispose();
  }

  double _defaultPlatformRate(String platform) {
    return widget.controller.getPlatformRate(platform);
  }

  double? _currentPlatformRate() {
    final raw = _platformRateInput.trim();
    if (raw.isEmpty) {
      return _platform == null ? null : _defaultPlatformRate(_platform!);
    }

    return double.tryParse(raw.replaceAll(',', '.'));
  }

  void _applyDefaultPlatformRate() {
    final platform = _platform;
    if (platform == null) {
      return;
    }

    setState(() {
      _platformRateInput = _editableRateLabel(_defaultPlatformRate(platform));
    });
  }

  Future<void> _pickLoanDate() async {
    final now = DateTime.now();
    final initialDate = _loanDate ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );
    if (picked == null) {
      return;
    }
    setState(() {
      _loanDate = DateTime(picked.year, picked.month, picked.day, 9);
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (_loanDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih tanggal pinjam dulu ya.')),
      );
      return;
    }

    final enteredAmount = double.tryParse(
      _monthlyCostInput.replaceAll(',', '.'),
    );
    if (enteredAmount == null || enteredAmount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdit
                ? 'Nominal cicilan bulanan tidak valid.'
                : 'Nominal pinjaman tidak valid.',
          ),
        ),
      );
      return;
    }

    final tenor = _isEdit
        ? widget.initial!.tenorMonths
        : int.tryParse(_tenorInput);
    if (tenor == null || tenor <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tenor harus lebih dari 0 bulan.')),
      );
      return;
    }

    final rawPlatformRate = _isEdit
        ? widget.initial!.platformRate
        : _currentPlatformRate();
    if (!_isEdit &&
        (rawPlatformRate == null ||
            rawPlatformRate < 0 ||
            rawPlatformRate > 100)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Persentase biaya harus antara 0 sampai 100.'),
        ),
      );
      return;
    }
    final platformRate = rawPlatformRate!;

    final principalAmount = _isEdit ? widget.initial!.amount : enteredAmount;
    final feeAmount = _isEdit ? null : principalAmount * (platformRate / 100);
    final monthlyCost = _isEdit
        ? enteredAmount
        : (principalAmount + feeAmount!) / tenor;

    final result = DebtItem(
      id: widget.initial?.id ?? '',
      platform: _platform!,
      platformRate: platformRate,
      debtorName: _debtorName.trim(),
      amount: principalAmount,
      loanDate: _loanDate!,
      tenorMonths: tenor,
      installmentNumber: widget.initial?.installmentNumber ?? 1,
      monthlyCost: monthlyCost,
      dueDate: _loanDate!,
      createdAt: widget.initial?.createdAt ?? DateTime.now(),
      note: _noteInput.trim().isEmpty ? null : _noteInput.trim(),
      isPaid: widget.initial?.isPaid ?? false,
    );

    setState(() {
      _isSaving = true;
    });

    try {
      FocusScope.of(context).unfocus();

      if (_isEdit) {
        await widget.controller.updateDebt(result);
      } else {
        await widget.controller.addDebt(result);
      }

      if (!mounted) {
        return;
      }

      context.goDebts();
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal menyimpan reminder.')),
      );
      setState(() {
        _isSaving = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPadding = screenWidth >= 900 ? 28.0 : 16.0;
    final contentMaxWidth = screenWidth >= 1100
        ? 760.0
        : screenWidth >= 700
        ? 620.0
        : double.infinity;
    final colorScheme = Theme.of(context).colorScheme;
    final loanDateText = _loanDate == null
        ? 'Pilih tanggal pinjam'
        : formatDate(_loanDate!);
    final enteredAmount = double.tryParse(
      _monthlyCostInput.replaceAll(',', '.'),
    );
    final tenor = _isEdit
        ? widget.initial?.tenorMonths
        : int.tryParse(_tenorInput);
    final selectedPlatform = _platform ?? _platformOptions.first;
    final defaultPlatformRate = _defaultPlatformRate(selectedPlatform);
    final platformRate = _currentPlatformRate() ?? defaultPlatformRate;
    final principalAmount = _isEdit ? widget.initial?.amount : enteredAmount;
    final feeAmount = _isEdit || principalAmount == null
        ? null
        : principalAmount * (platformRate / 100);
    final totalRepayment =
        _isEdit || principalAmount == null || feeAmount == null
        ? null
        : principalAmount + feeAmount;
    final estimatedMonthlyInstallment = _isEdit
        ? enteredAmount
        : totalRepayment == null || tenor == null || tenor <= 0
        ? null
        : totalRepayment / tenor;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          return;
        }
        context.goHome();
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: contentMaxWidth),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  12,
                  horizontalPadding,
                  24,
                ),
                child: Form(
                  key: _formKey,
                  child: ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Row(
                          children: [
                            IconButton.filledTonal(
                              onPressed: _isSaving ? null : context.goDebts,
                              icon: const Icon(Icons.arrow_back_rounded),
                            ),
                            const SizedBox(width: 12),
                            HomeShortcutButton(enabled: !_isSaving),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _isEdit
                                    ? 'Edit cicilan bulan ${widget.initial!.installmentNumber}'
                                    : 'Tambah data cicilan',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _RevealFormSection(
                        delay: 0,
                        child: Container(
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(30),
                            gradient: LinearGradient(
                              colors: [
                                colorScheme.surface,
                                colorScheme.primary.withValues(alpha: 0.08),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            border: Border.all(
                              color: colorScheme.outlineVariant,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _isEdit
                                    ? 'Edit nominal cicilan'
                                    : 'Tambah Reminder',
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineSmall,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _isEdit
                                    ? 'Perbarui nominal cicilan bulan ini tanpa mengubah cicilan bulan lainnya.'
                                    : 'Isi detail pinjaman baru. Sistem akan membuat daftar cicilan sesuai tenor bulanan.',
                                style: Theme.of(context).textTheme.bodyLarge
                                    ?.copyWith(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                              ),
                              const SizedBox(height: 16),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  Chip(
                                    avatar: const Icon(
                                      Icons.calendar_month_rounded,
                                      size: 18,
                                    ),
                                    label: Text(loanDateText),
                                  ),
                                  Chip(
                                    avatar: const Icon(
                                      Icons.account_balance_wallet_outlined,
                                      size: 18,
                                    ),
                                    label: Text(
                                      _monthlyCostInput.trim().isEmpty
                                          ? _isEdit
                                                ? 'Nominal cicilan bulanan'
                                                : 'Nominal pinjaman'
                                          : formatRupiah(
                                              double.tryParse(
                                                    _monthlyCostInput
                                                        .replaceAll(',', '.'),
                                                  ) ??
                                                  0,
                                            ),
                                    ),
                                  ),
                                  PlatformRateBadge(
                                    rate: platformRate,
                                    platform: _platform,
                                    showPlatformName: true,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _RevealFormSection(
                        delay: 80,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Detail pinjaman',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 14),
                                DropdownButtonFormField<String>(
                                  initialValue: _platform,
                                  dropdownColor: colorScheme.surface,
                                  iconEnabledColor:
                                      colorScheme.onSurfaceVariant,
                                  style: _fieldTextStyle(context),
                                  borderRadius: BorderRadius.circular(20),
                                  decoration: _fieldDecoration(
                                    context,
                                    labelText: 'Platform',
                                  ),
                                  items: _platformOptions
                                      .map(
                                        (platform) => DropdownMenuItem<String>(
                                          value: platform,
                                          child: Text(
                                            platform,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyLarge
                                                ?.copyWith(
                                                  color: colorScheme.onSurface,
                                                ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (value) {
                                    setState(() {
                                      _platform = value;
                                    });
                                    _applyDefaultPlatformRate();
                                  },
                                  validator: (value) {
                                    if (value == null || value.isEmpty) {
                                      return 'Platform wajib dipilih';
                                    }
                                    return null;
                                  },
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  initialValue: _debtorName,
                                  textInputAction: TextInputAction.next,
                                  style: _fieldTextStyle(context),
                                  decoration: _fieldDecoration(
                                    context,
                                    labelText: 'Nama/keterangan tagihan',
                                    hintText: 'Contoh: Cicilan Laptop',
                                  ),
                                  onChanged: (value) {
                                    _debtorName = value;
                                  },
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Keterangan wajib diisi';
                                    }
                                    return null;
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _RevealFormSection(
                        delay: 140,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _isEdit
                                      ? 'Nominal cicilan & jadwal'
                                      : 'Nominal & jadwal',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  initialValue: _monthlyCostInput,
                                  keyboardType: TextInputType.number,
                                  textInputAction: TextInputAction.next,
                                  style: _fieldTextStyle(context),
                                  decoration: _fieldDecoration(
                                    context,
                                    labelText: _isEdit
                                        ? 'Nominal cicilan bulan ini'
                                        : 'Nominal pinjaman',
                                    hintText: _isEdit
                                        ? 'Contoh: 120000'
                                        : 'Contoh: 1000000',
                                  ),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return _isEdit
                                          ? 'Nominal cicilan wajib diisi'
                                          : 'Nominal pinjaman wajib diisi';
                                    }
                                    return null;
                                  },
                                  onChanged: (value) {
                                    setState(() {
                                      _monthlyCostInput = value;
                                    });
                                  },
                                ),
                                if (!_isEdit) ...[
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    initialValue: _tenorInput,
                                    keyboardType: TextInputType.number,
                                    textInputAction: TextInputAction.next,
                                    style: _fieldTextStyle(context),
                                    decoration: _fieldDecoration(
                                      context,
                                      labelText: 'Tenor (bulan)',
                                      hintText: 'Contoh: 6',
                                    ),
                                    validator: (value) {
                                      if (value == null ||
                                          value.trim().isEmpty) {
                                        return 'Tenor wajib diisi';
                                      }
                                      final parsedTenor = int.tryParse(value);
                                      if (parsedTenor == null ||
                                          parsedTenor <= 0) {
                                        return 'Tenor tidak valid';
                                      }
                                      return null;
                                    },
                                    onChanged: (value) {
                                      setState(() {
                                        _tenorInput = value;
                                      });
                                    },
                                  ),
                                  const SizedBox(height: 12),
                                  TextFormField(
                                    key: ValueKey(
                                      'platform-rate-${_platform ?? ''}-${_platformRateInput}',
                                    ),
                                    initialValue: _platformRateInput,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    textInputAction: TextInputAction.next,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(
                                        RegExp(r'[0-9.,]'),
                                      ),
                                    ],
                                    style: _fieldTextStyle(context),
                                    decoration:
                                        _fieldDecoration(
                                          context,
                                          labelText: 'Persentase biaya',
                                          hintText: 'Contoh: 0,123',
                                        ).copyWith(
                                          suffixText: '%',
                                          helperText:
                                              'Default pengaturan untuk $selectedPlatform: ${PlatformCatalog.formatRate(defaultPlatformRate)}',
                                        ),
                                    validator: (value) {
                                      if (value == null ||
                                          value.trim().isEmpty) {
                                        return 'Persentase biaya wajib diisi';
                                      }
                                      final parsed = double.tryParse(
                                        value.replaceAll(',', '.'),
                                      );
                                      if (parsed == null ||
                                          parsed < 0 ||
                                          parsed > 100) {
                                        return 'Masukkan angka 0 sampai 100';
                                      }
                                      return null;
                                    },
                                    onChanged: (value) {
                                      setState(() {
                                        _platformRateInput = value;
                                      });
                                    },
                                  ),
                                  const SizedBox(height: 10),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: TextButton.icon(
                                      onPressed: _applyDefaultPlatformRate,
                                      icon: const Icon(
                                        Icons.restart_alt_rounded,
                                      ),
                                      label: const Text(
                                        'Gunakan persentase default',
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 14),
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: colorScheme.surfaceContainerLow,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _isEdit
                                            ? 'Preview perubahan cicilan'
                                            : 'Simulasi cicilan otomatis',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(
                                              color: colorScheme.onSurface,
                                            ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        _isEdit
                                            ? estimatedMonthlyInstallment ==
                                                      null
                                                  ? 'Masukkan nominal baru untuk cicilan bulan ini.'
                                                  : 'Cicilan bulan ${widget.initial!.installmentNumber}/${widget.initial!.tenorMonths} akan diperbarui menjadi ${formatRupiah(estimatedMonthlyInstallment)}.'
                                            : estimatedMonthlyInstallment ==
                                                  null
                                            ? 'Masukkan nominal pinjaman dan tenor untuk melihat hasil cicilan + persentase platform.'
                                            : 'Nominal ${formatRupiah(principalAmount ?? 0)} + biaya ${PlatformCatalog.formatRate(platformRate)} (${formatRupiah(feeAmount ?? 0)}) = total ${formatRupiah(totalRepayment ?? 0)}. Estimasi cicilan per bulan ${formatRupiah(estimatedMonthlyInstallment)}.',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                OutlinedButton.icon(
                                  onPressed: _pickLoanDate,
                                  icon: const Icon(
                                    Icons.calendar_today_outlined,
                                  ),
                                  label: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(loanDateText),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _RevealFormSection(
                        delay: 200,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Catatan tambahan',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  initialValue: _noteInput,
                                  minLines: 2,
                                  maxLines: 4,
                                  style: _fieldTextStyle(context),
                                  decoration: _fieldDecoration(
                                    context,
                                    labelText: 'Catatan (opsional)',
                                    hintText: 'Contoh: Setiap tanggal 10',
                                  ),
                                  onChanged: (value) {
                                    _noteInput = value;
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      _RevealFormSection(
                        delay: 260,
                        child: SizedBox(
                          height: 54,
                          child: FilledButton.icon(
                            onPressed: _isSaving ? null : _submit,
                            icon: const Icon(Icons.save_outlined),
                            label: Text(
                              _isSaving
                                  ? 'Menyimpan...'
                                  : _isEdit
                                  ? 'Simpan Perubahan'
                                  : 'Simpan & Buat Cicilan',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RevealFormSection extends StatelessWidget {
  const _RevealFormSection({required this.child, required this.delay});

  final Widget child;
  final int delay;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 420 + delay),
      curve: Curves.easeOutCubic,
      builder: (context, value, animatedChild) {
        final opacity = Curves.easeOut.transform(value);
        return Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: Offset(0, (1 - opacity) * 16),
            child: animatedChild,
          ),
        );
      },
      child: child,
    );
  }
}

String _editableRateLabel(double value) {
  return PlatformCatalog.formatRate(value).replaceAll('%', '');
}

String _editableAmountLabel(double value) {
  final normalized = value
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'\.0+$'), '');
  return normalized.replaceFirst(RegExp(r'(\.\d*?)0+$'), r'$1');
}
